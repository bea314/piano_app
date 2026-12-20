import 'package:flutter/material.dart';

import '../models/piano_keyboard_spec.dart';
import '../theme/piano_theme.dart';
import 'piano_key.dart';
import 'piano_keyboard_layout.dart';
import 'piano_mini_map.dart';

/// One navigable piano row: mini-map strip + realistic keys for a viewport.
///
/// Pointer tracking is by [PointerEvent.pointer] so true multi-touch works:
/// several fingers can hold different keys; releasing one finger only lifts
/// that finger's key; sliding transitions notes without disturbing others;
/// two fingers on the same key keep it down until the last finger lifts.
class PianoKeyboard extends StatefulWidget {
  final Set<int> activeMidis;
  final void Function(int) onKeyDown;
  final void Function(int) onKeyUp;
  final double maxWidth;
  final double maxHeight;
  final int startWhiteIndex;
  final ValueChanged<int> onStartWhiteIndexChanged;
  final bool showLabels;
  final bool showMiniMap;

  const PianoKeyboard({
    super.key,
    required this.activeMidis,
    required this.onKeyDown,
    required this.onKeyUp,
    required this.maxWidth,
    required this.maxHeight,
    required this.startWhiteIndex,
    required this.onStartWhiteIndexChanged,
    this.showLabels = true,
    this.showMiniMap = true,
  });

  @override
  State<PianoKeyboard> createState() => _PianoKeyboardState();
}

class _PianoKeyboardState extends State<PianoKeyboard> {
  /// pointerId → currently held MIDI.
  final Map<int, int> _pointerMidi = {};

  /// MIDI → number of active pointers holding it (multi-finger safe).
  final Map<int, int> _midiPointerCount = {};

  final GlobalKey _keysAreaKey = GlobalKey();

  @override
  void dispose() {
    for (final midi in _midiPointerCount.keys.toList()) {
      widget.onKeyUp(midi);
    }
    _pointerMidi.clear();
    _midiPointerCount.clear();
    super.dispose();
  }

  void _pressMidi(int midi) {
    final next = (_midiPointerCount[midi] ?? 0) + 1;
    _midiPointerCount[midi] = next;
    if (next == 1) {
      widget.onKeyDown(midi);
    }
  }

  void _releaseMidi(int midi) {
    final current = _midiPointerCount[midi] ?? 0;
    if (current <= 1) {
      _midiPointerCount.remove(midi);
      widget.onKeyUp(midi);
    } else {
      _midiPointerCount[midi] = current - 1;
    }
  }

  void _bindPointer(int pointer, int? midi) {
    final previous = _pointerMidi[pointer];
    if (previous == midi) return;
    if (previous != null) {
      _releaseMidi(previous);
      _pointerMidi.remove(pointer);
    }
    if (midi != null) {
      _pointerMidi[pointer] = midi;
      _pressMidi(midi);
    }
  }

  void _clearPointer(int pointer) {
    final midi = _pointerMidi.remove(pointer);
    if (midi != null) {
      _releaseMidi(midi);
    }
  }

  int? _hitTestMidi(Offset globalPosition, _KeyGeometry geo) {
    final box =
        _keysAreaKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    final local = box.globalToLocal(globalPosition);
    if (local.dx < 0 ||
        local.dy < 0 ||
        local.dx > box.size.width ||
        local.dy > box.size.height) {
      return null;
    }

    // Black keys sit on top — prefer them when the point is inside.
    for (final black in geo.blacks) {
      if (black.rect.contains(local)) return black.midi;
    }
    // White keys fill the full key-area height (Expanded).
    final keyH = box.size.height;
    for (final white in geo.whites) {
      final rect = Rect.fromLTWH(white.rect.left, 0, white.rect.width, keyH);
      if (rect.contains(local)) return white.midi;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final navH = widget.showMiniMap ? PianoKeyboardLayout.navStripHeight : 0.0;
    final keyAreaHeight =
        (widget.maxHeight - navH).clamp(0.0, double.infinity);
    final visibleCount =
        PianoKeyboardLayout.visibleWhiteKeyCount(widget.maxWidth);
    final maxStart = PianoKeyboardSpec.maxStartWhiteIndex(visibleCount);
    final start = widget.startWhiteIndex.clamp(0, maxStart);
    final whites = PianoKeyboardSpec.whiteMidis
        .skip(start)
        .take(visibleCount)
        .toList(growable: false);

    final whiteKeyWidth =
        PianoKeyboardLayout.whiteKeyWidth(widget.maxWidth, whites.length);
    final whiteKeyHeight =
        PianoKeyboardLayout.whiteKeyHeight(keyAreaHeight);
    final blackKeyWidth =
        PianoKeyboardLayout.blackKeyWidth(whiteKeyWidth);
    final blackKeyHeight =
        PianoKeyboardLayout.blackKeyHeight(whiteKeyHeight);
    final keyboardWidth = whiteKeyWidth * whites.length;

    final firstMidi = whites.first;
    final lastMidi = whites.last;
    final blacks = PianoKeyboardSpec.blackMidis
        .where((m) => m > firstMidi && m < lastMidi)
        .toList(growable: false);

    final totalHeight =
        (navH + whiteKeyHeight).clamp(0.0, widget.maxHeight);

    final whiteHits = <_KeyHit>[
      for (var i = 0; i < whites.length; i++)
        _KeyHit(
          midi: whites[i],
          rect: Rect.fromLTWH(
            i * whiteKeyWidth,
            0,
            whiteKeyWidth,
            whiteKeyHeight,
          ),
        ),
    ];
    final blackHits = <_KeyHit>[];
    for (final midi in blacks) {
      final pos = whites.indexWhere((w) => w > midi);
      if (pos <= 0) continue;
      final left = PianoKeyboardLayout.blackKeyLeft(
        whiteIndexToRight: pos,
        whiteKeyWidth: whiteKeyWidth,
        blackKeyWidth: blackKeyWidth,
      );
      blackHits.add(
        _KeyHit(
          midi: midi,
          rect: Rect.fromLTWH(left, 0, blackKeyWidth, blackKeyHeight),
        ),
      );
    }
    final geo = _KeyGeometry(whites: whiteHits, blacks: blackHits);

    return SizedBox(
      width: widget.maxWidth,
      height: totalHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showMiniMap)
            PianoMiniMap(
              startWhiteIndex: start,
              visibleWhiteCount: whites.length,
              onStartWhiteIndexChanged: widget.onStartWhiteIndexChanged,
            ),
          Expanded(
            child: ColoredBox(
              color: PianoTheme.background,
              child: Center(
                child: SizedBox(
                  key: _keysAreaKey,
                  width: keyboardWidth,
                  height: double.infinity,
                  child: Listener(
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) {
                      _bindPointer(e.pointer, _hitTestMidi(e.position, geo));
                    },
                    onPointerMove: (e) {
                      if (!_pointerMidi.containsKey(e.pointer)) return;
                      _bindPointer(e.pointer, _hitTestMidi(e.position, geo));
                    },
                    onPointerUp: (e) => _clearPointer(e.pointer),
                    onPointerCancel: (e) => _clearPointer(e.pointer),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final midi in whites)
                              SizedBox(
                                width: whiteKeyWidth,
                                child: PianoKey(
                                  key: ValueKey<int>(midi),
                                  midi: midi,
                                  isBlack: false,
                                  active: widget.activeMidis.contains(midi),
                                  label: widget.showLabels
                                      ? PianoKeyboardSpec.whiteKeyLabel(midi)
                                      : null,
                                  badgeColor:
                                      PianoKeyboardSpec.octaveBadgeColor(midi),
                                ),
                              ),
                          ],
                        ),
                        for (final hit in blackHits)
                          Positioned(
                            left: hit.rect.left,
                            top: 0,
                            width: hit.rect.width,
                            height: hit.rect.height,
                            child: PianoKey(
                              key: ValueKey<int>(hit.midi),
                              midi: hit.midi,
                              isBlack: true,
                              active: widget.activeMidis.contains(hit.midi),
                              label: null,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyHit {
  final int midi;
  final Rect rect;
  const _KeyHit({required this.midi, required this.rect});
}

class _KeyGeometry {
  final List<_KeyHit> whites;
  final List<_KeyHit> blacks;
  const _KeyGeometry({required this.whites, required this.blacks});
}
