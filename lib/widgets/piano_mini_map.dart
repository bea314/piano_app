import 'package:flutter/material.dart';

import '../models/piano_keyboard_spec.dart';
import '../theme/piano_theme.dart';
import 'piano_keyboard_layout.dart';

/// Dark navigator strip: step arrows + mini 88-key overview of the viewport.
class PianoMiniMap extends StatelessWidget {
  final int startWhiteIndex;
  final int visibleWhiteCount;
  final ValueChanged<int> onStartWhiteIndexChanged;

  const PianoMiniMap({
    super.key,
    required this.startWhiteIndex,
    required this.visibleWhiteCount,
    required this.onStartWhiteIndexChanged,
  });

  int get _maxStart =>
      PianoKeyboardSpec.maxStartWhiteIndex(visibleWhiteCount);

  void _nudge(int delta) {
    final next = (startWhiteIndex + delta).clamp(0, _maxStart);
    if (next != startWhiteIndex) onStartWhiteIndexChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final canLeft = startWhiteIndex > 0;
    final canRight = startWhiteIndex < _maxStart;

    return SizedBox(
      height: PianoKeyboardLayout.navStripHeight,
      child: ColoredBox(
        color: PianoTheme.chrome,
        child: Row(
          children: [
            _NavButton(
              icon: Icons.keyboard_double_arrow_left,
              enabled: canLeft,
              onPressed: () => _nudge(-7),
              tooltip: 'Octave left',
            ),
            _NavButton(
              icon: Icons.chevron_left,
              enabled: canLeft,
              onPressed: () => _nudge(-1),
              tooltip: 'Step left',
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: _MiniKeyboardStrip(
                  startWhiteIndex: startWhiteIndex,
                  visibleWhiteCount: visibleWhiteCount,
                  onSeek: (fraction) {
                    final target =
                        (fraction * PianoKeyboardSpec.whiteKeyCount).round() -
                            (visibleWhiteCount ~/ 2);
                    onStartWhiteIndexChanged(target.clamp(0, _maxStart));
                  },
                ),
              ),
            ),
            _NavButton(
              icon: Icons.chevron_right,
              enabled: canRight,
              onPressed: () => _nudge(1),
              tooltip: 'Step right',
            ),
            _NavButton(
              icon: Icons.keyboard_double_arrow_right,
              enabled: canRight,
              onPressed: () => _nudge(7),
              tooltip: 'Octave right',
            ),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onPressed;
  final String tooltip;

  const _NavButton({
    required this.icon,
    required this.enabled,
    required this.onPressed,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      onPressed: enabled ? onPressed : null,
      icon: Icon(
        icon,
        size: 22,
        color: enabled
            ? const Color(0xFFD1D5DB)
            : const Color(0xFF4B5563),
      ),
    );
  }
}

class _MiniKeyboardStrip extends StatelessWidget {
  final int startWhiteIndex;
  final int visibleWhiteCount;
  final ValueChanged<double> onSeek;

  const _MiniKeyboardStrip({
    required this.startWhiteIndex,
    required this.visibleWhiteCount,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final whiteW = width / PianoKeyboardSpec.whiteKeyCount;
        final blackW = whiteW * 0.55;
        final blackH = height * 0.62;
        final end = startWhiteIndex + visibleWhiteCount;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) => onSeek(details.localPosition.dx / width),
          onHorizontalDragUpdate: (details) =>
              onSeek(details.localPosition.dx / width),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // White keys
              Row(
                children: List.generate(PianoKeyboardSpec.whiteKeyCount, (i) {
                  final active = i >= startWhiteIndex && i < end;
                  return Container(
                    width: whiteW,
                    height: height,
                    decoration: BoxDecoration(
                      color: active
                          ? PianoTheme.miniKeyActive
                          : PianoTheme.miniKeyDim,
                      border: Border.all(
                        color: PianoTheme.chrome,
                        width: 0.4,
                      ),
                    ),
                  );
                }),
              ),
              // Black keys
              ...PianoKeyboardSpec.blackMidis.map((midi) {
                final rightWhite = PianoKeyboardSpec.whiteMidis
                    .indexWhere((w) => w > midi);
                if (rightWhite <= 0) return const SizedBox.shrink();
                final active =
                    rightWhite > startWhiteIndex && rightWhite <= end;
                return Positioned(
                  left: rightWhite * whiteW - blackW / 2,
                  top: 0,
                  width: blackW,
                  height: blackH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: active
                          ? PianoTheme.miniBlackActive
                          : PianoTheme.miniBlackDim,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(1),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
