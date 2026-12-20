import 'package:flutter/material.dart';

import '../theme/piano_theme.dart';

/// Realistic 3D-shaded piano key matching the product reference.
class PianoKey extends StatelessWidget {
  final bool isBlack;
  final bool active;
  final String? label;
  final Color? badgeColor;
  final VoidCallback onDown;
  final VoidCallback onUp;

  const PianoKey({
    super.key,
    required this.isBlack,
    required this.active,
    required this.label,
    this.badgeColor,
    required this.onDown,
    required this.onUp,
  });

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => onDown(),
      onPointerUp: (_) => onUp(),
      onPointerCancel: (_) => onUp(),
      child: isBlack ? _BlackKey(active: active) : _WhiteKey(
        active: active,
        label: label,
        badgeColor: badgeColor ?? PianoTheme.octaveBadgeColor(4),
      ),
    );
  }
}

class _WhiteKey extends StatelessWidget {
  final bool active;
  final String? label;
  final Color badgeColor;

  const _WhiteKey({
    required this.active,
    required this.label,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    // Non-uniform borders cannot combine with borderRadius in BoxDecoration,
    // so separators / top bevel are layered separately.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 40),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(4),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: active ? 0.18 : 0.28),
            blurRadius: active ? 1.5 : 3,
            offset: Offset(0, active ? 0.5 : 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(4),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: active
                      ? [
                          PianoTheme.ivoryPressed,
                          Color.lerp(
                                PianoTheme.ivoryPressed,
                                PianoTheme.ivoryBottom,
                                0.55,
                              ) ??
                              PianoTheme.ivoryBottom,
                        ]
                      : const [
                          PianoTheme.ivoryTop,
                          PianoTheme.ivoryBottom,
                        ],
                  stops: const [0.0, 0.22],
                ),
              ),
            ),
            // Crisp dark separators between white keys.
            Align(
              alignment: Alignment.centerLeft,
              child: Container(width: 0.8, color: PianoTheme.keySeparator),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Container(width: 0.8, color: PianoTheme.keySeparator),
            ),
            // Top inset shadow / bevel under the frame.
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: active ? 3.5 : 2.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: active ? 0.28 : 0.18),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Soft bottom edge.
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: 1.2,
                color: active
                    ? const Color(0xFF9AA4AE)
                    : const Color(0xFFB8B8B8),
              ),
            ),
            if (label != null)
              LayoutBuilder(
                builder: (context, constraints) {
                  final hide = constraints.maxWidth < 22 ||
                      constraints.maxHeight < 70;
                  if (hide) return const SizedBox.shrink();
                  final badgeW = (constraints.maxWidth * 0.78)
                      .clamp(24.0, constraints.maxWidth - 4);
                  final fontSize = (constraints.maxWidth * 0.32)
                      .clamp(13.0, 22.0);
                  // Compact pill: height wraps letters only — never stretch.
                  final badgeH = (fontSize * 1.55)
                      .clamp(28.0, 44.0)
                      .clamp(0.0, constraints.maxHeight * 0.18);
                  final bottom = (constraints.maxHeight * 0.035)
                      .clamp(8.0, 16.0);
                  return Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: bottom),
                      child: SizedBox(
                        width: badgeW,
                        height: badgeH,
                        child: _NoteBadge(
                          label: label!,
                          color: badgeColor,
                          fontSize: fontSize,
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _BlackKey extends StatelessWidget {
  final bool active;

  const _BlackKey({required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 40),
      curve: Curves.easeOut,
      margin: const EdgeInsets.symmetric(horizontal: 0.5),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(3.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.75),
            blurRadius: active ? 2 : 5,
            offset: Offset(1, active ? 1.5 : 3.5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(3.5),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Face gradient with vertical gloss highlight.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: active
                      ? [
                          PianoTheme.blackPressed,
                          const Color(0xFF1A2430),
                          const Color(0xFF0E141A),
                        ]
                      : const [
                          Color(0xFF3A3A3A),
                          PianoTheme.blackFace,
                          Color(0xFF151515),
                          PianoTheme.blackSide,
                        ],
                  stops: active
                      ? const [0.0, 0.45, 1.0]
                      : const [0.0, 0.18, 0.7, 1.0],
                ),
              ),
            ),
            // Left-edge vertical highlight (gloss).
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.22,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [
                        Colors.white.withValues(alpha: active ? 0.18 : 0.28),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Top bevel.
            Align(
              alignment: Alignment.topCenter,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            // Right / bottom edge shadow for 3D depth.
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 2.5,
                color: Colors.black.withValues(alpha: 0.55),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.7),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteBadge extends StatelessWidget {
  final String label;
  final Color color;
  final double fontSize;

  const _NoteBadge({
    required this.label,
    required this.color,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    // Do NOT use Container(alignment:) here — with bounded max height from
    // the Stack it expands and paints the pastel over the whole white key.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(fontSize * 0.4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.clip,
          style: TextStyle(
            color: PianoTheme.badgeText,
            fontWeight: FontWeight.w800,
            fontSize: fontSize,
            height: 1.0,
            letterSpacing: 0.15,
          ),
        ),
      ),
    );
  }
}
