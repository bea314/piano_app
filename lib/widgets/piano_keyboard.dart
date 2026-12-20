import 'package:flutter/material.dart';

import '../models/piano_keyboard_spec.dart';
import '../theme/piano_theme.dart';
import 'piano_key.dart';
import 'piano_keyboard_layout.dart';
import 'piano_mini_map.dart';

/// One navigable piano row: mini-map strip + realistic keys for a viewport.
class PianoKeyboard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final navH = showMiniMap ? PianoKeyboardLayout.navStripHeight : 0.0;
    final keyAreaHeight = (maxHeight - navH).clamp(0.0, double.infinity);
    final visibleCount = PianoKeyboardLayout.visibleWhiteKeyCount(maxWidth);
    final maxStart = PianoKeyboardSpec.maxStartWhiteIndex(visibleCount);
    final start = startWhiteIndex.clamp(0, maxStart);
    final whites = PianoKeyboardSpec.whiteMidis
        .skip(start)
        .take(visibleCount)
        .toList(growable: false);

    final whiteKeyWidth =
        PianoKeyboardLayout.whiteKeyWidth(maxWidth, whites.length);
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

    // Fill the full allocated height (nav + keys) so large screens don't
    // leave an empty void above a short keyboard.
    final totalHeight = (navH + whiteKeyHeight).clamp(0.0, maxHeight);

    return SizedBox(
      width: maxWidth,
      height: totalHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showMiniMap)
            PianoMiniMap(
              startWhiteIndex: start,
              visibleWhiteCount: whites.length,
              onStartWhiteIndexChanged: onStartWhiteIndexChanged,
            ),
          Expanded(
            child: ColoredBox(
              color: PianoTheme.background,
              child: Center(
                child: SizedBox(
                  width: keyboardWidth,
                  height: double.infinity,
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
                                isBlack: false,
                                active: activeMidis.contains(midi),
                                label: showLabels
                                    ? PianoKeyboardSpec.whiteKeyLabel(midi)
                                    : null,
                                badgeColor:
                                    PianoKeyboardSpec.octaveBadgeColor(midi),
                                onDown: () => onKeyDown(midi),
                                onUp: () => onKeyUp(midi),
                              ),
                            ),
                        ],
                      ),
                      for (final midi in blacks)
                        Builder(
                          builder: (context) {
                            final pos = whites.indexWhere((w) => w > midi);
                            if (pos <= 0) {
                              return const SizedBox.shrink();
                            }
                            return Positioned(
                              left: PianoKeyboardLayout.blackKeyLeft(
                                whiteIndexToRight: pos,
                                whiteKeyWidth: whiteKeyWidth,
                                blackKeyWidth: blackKeyWidth,
                              ),
                              top: 0,
                              width: blackKeyWidth,
                              height: blackKeyHeight,
                              child: PianoKey(
                                isBlack: true,
                                active: activeMidis.contains(midi),
                                label: null,
                                onDown: () => onKeyDown(midi),
                                onUp: () => onKeyUp(midi),
                              ),
                            );
                          },
                        ),
                    ],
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
