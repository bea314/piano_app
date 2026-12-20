import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/models/piano_controller.dart';
import 'package:piano_app/models/piano_keyboard_spec.dart';
import 'package:piano_app/theme/piano_theme.dart';
import 'package:piano_app/widgets/piano_key.dart';
import 'package:piano_app/widgets/piano_keyboard.dart';
import 'package:piano_app/widgets/piano_keyboard_layout.dart';
import 'package:piano_app/widgets/piano_mini_map.dart';
import 'package:piano_app/widgets/piano_screen.dart';

void main() {
  Widget wrap(Widget child) {
    return ProviderScope(
      child: MaterialApp(
        theme: PianoTheme.dark,
        home: Scaffold(body: child),
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    required Size size,
    bool? portraitRotationEnabled,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (portraitRotationEnabled != null)
            pianoControllerProvider.overrideWith(
              (ref) => PianoController(
                portraitRotationEnabled: portraitRotationEnabled,
              ),
            ),
        ],
        child: MaterialApp(
          theme: PianoTheme.dark,
          home: const PianoScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('PianoKeyboard renders white keys with octave badges',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60);
    await tester.pumpWidget(
      wrap(
        PianoKeyboard(
          maxWidth: 800,
          maxHeight: 280,
          startWhiteIndex: start,
          onStartWhiteIndexChanged: (_) {},
          activeMidis: const {},
          onKeyDown: (_) {},
          onKeyUp: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PianoMiniMap), findsOneWidget);
    expect(find.byType(PianoKey), findsWidgets);
    expect(find.text('C4'), findsOneWidget);
    expect(find.textContaining('#'), findsNothing);
  });

  testWidgets('black keys are shorter than white keys', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60);
    await tester.pumpWidget(
      wrap(
        PianoKeyboard(
          maxWidth: 900,
          maxHeight: 300,
          startWhiteIndex: start,
          onStartWhiteIndexChanged: (_) {},
          activeMidis: const {},
          onKeyDown: (_) {},
          onKeyUp: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final keys = tester.widgetList<PianoKey>(find.byType(PianoKey)).toList();
    final white = keys.firstWhere((k) => !k.isBlack);
    final black = keys.firstWhere((k) => k.isBlack);

    final whiteBox = tester.getSize(find.byWidget(white));
    final blackBox = tester.getSize(find.byWidget(black));

    expect(blackBox.height / whiteBox.height,
        closeTo(PianoKeyboardLayout.blackKeyHeightRatio, 0.05));
    expect(blackBox.width, lessThan(whiteBox.width));
  });

  testWidgets('mini-map step buttons shift the viewport', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    var start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60);
    await tester.pumpWidget(
      wrap(
        StatefulBuilder(
          builder: (context, setState) {
            return PianoKeyboard(
              maxWidth: 800,
              maxHeight: 280,
              startWhiteIndex: start,
              onStartWhiteIndexChanged: (v) => setState(() => start = v),
              activeMidis: const {},
              onKeyDown: (_) {},
              onKeyUp: (_) {},
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final before = start;
    await tester.tap(find.byTooltip('Step right'));
    await tester.pumpAndSettle();
    expect(start, before + 1);

    await tester.tap(find.byTooltip('Octave left'));
    await tester.pumpAndSettle();
    expect(start, before + 1 - 7);
  });

  for (final size in [
    const Size(390, 844), // mobile portrait
    const Size(844, 390), // mobile landscape
    const Size(1024, 768), // tablet landscape
    const Size(768, 1024), // tablet portrait
    const Size(1440, 900), // desktop
  ]) {
    testWidgets(
        'PianoScreen shows exactly one keyboard at ${size.width}x${size.height}',
        (tester) async {
      await pumpScreen(
        tester,
        size: size,
        portraitRotationEnabled: false,
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(PianoKeyboard), findsOneWidget);
      expect(find.byType(PianoMiniMap), findsOneWidget);
      expect(find.byType(RotatedBox), findsNothing);
      expect(find.byType(PianoKey), findsWidgets);

      final whiteKeys = tester
          .widgetList<PianoKey>(find.byType(PianoKey))
          .where((k) => !k.isBlack)
          .toList();
      expect(
        whiteKeys.length,
        greaterThanOrEqualTo(PianoKeyboardLayout.minVisibleWhiteKeys),
      );

      final whiteSize = tester.getSize(find.byWidget(whiteKeys.first));
      expect(
        whiteSize.width,
        greaterThanOrEqualTo(
          PianoKeyboardLayout.absoluteMinWhiteKeyWidth - 0.5,
        ),
      );
      expect(
        whiteSize.width,
        lessThanOrEqualTo(PianoKeyboardLayout.maxWhiteKeyWidth + 0.5),
      );
    });
  }

  testWidgets('iPad landscape fills height with chunky wide keys',
      (tester) async {
    await pumpScreen(
      tester,
      size: const Size(1024, 768),
      portraitRotationEnabled: false,
    );

    final whiteKeys = tester
        .widgetList<PianoKey>(find.byType(PianoKey))
        .where((k) => !k.isBlack)
        .toList();
    expect(whiteKeys.length, inInclusiveRange(10, 14));

    final whiteFinder = find.byWidget(whiteKeys.first);
    final whiteSize = tester.getSize(whiteFinder);
    expect(whiteSize.width, greaterThanOrEqualTo(70));
    // Keyboard should consume most of the body (not leave a huge void).
    expect(whiteSize.height, greaterThan(400));

    // Compact bottom badge: wide enough to read, short vs key height.
    final badge = find.descendant(of: whiteFinder, matching: find.text('C4'));
    expect(badge, findsOneWidget);
    final badgeSize = tester.getSize(badge);
    final whiteTop = tester.getTopLeft(whiteFinder).dy;
    final whiteBottom = tester.getBottomLeft(whiteFinder).dy;
    final badgeCenterY = tester.getCenter(badge).dy;
    expect(badgeSize.height, lessThanOrEqualTo(44));
    expect(
      badgeSize.height / whiteSize.height,
      lessThanOrEqualTo(PianoKeyboardLayout.badgeMaxHeightFraction + 0.02),
    );
    // Badge anchored in the lower portion of the white key.
    expect(badgeCenterY, greaterThan(whiteTop + whiteSize.height * 0.7));
    expect(badgeCenterY, lessThan(whiteBottom));
  });

  testWidgets('note badge stays a compact pill at bottom of white key',
      (tester) async {
    await pumpScreen(
      tester,
      size: const Size(1440, 900),
      portraitRotationEnabled: false,
    );

    final whiteKey = tester
        .widgetList<PianoKey>(find.byType(PianoKey))
        .firstWhere((k) => !k.isBlack);
    final whiteFinder = find.byWidget(whiteKey);
    final whiteSize = tester.getSize(whiteFinder);
    final badge = find.descendant(of: whiteFinder, matching: find.text('C4'));
    expect(badge, findsOneWidget);

    final badgeSize = tester.getSize(badge);
    expect(badgeSize.height, inInclusiveRange(20, 44));
    expect(
      badgeSize.height,
      lessThan(whiteSize.height * PianoKeyboardLayout.badgeMaxHeightFraction),
    );
    // Must not look like a full-key pastel fill.
    expect(badgeSize.height, lessThan(whiteSize.height * 0.25));
  });

  testWidgets('desktop keyboard fills most vertical space', (tester) async {
    await pumpScreen(
      tester,
      size: const Size(1440, 900),
      portraitRotationEnabled: false,
    );

    final whiteKey = tester
        .widgetList<PianoKey>(find.byType(PianoKey))
        .firstWhere((k) => !k.isBlack);
    final whiteSize = tester.getSize(find.byWidget(whiteKey));
    expect(whiteSize.height, greaterThan(500));
  });

  testWidgets('portrait with rotation ON wraps keyboard in RotatedBox',
      (tester) async {
    await pumpScreen(
      tester,
      size: const Size(390, 844),
      portraitRotationEnabled: true,
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(PianoKeyboard), findsOneWidget);
    expect(find.byType(PianoMiniMap), findsOneWidget);
    expect(find.byType(RotatedBox), findsOneWidget);

    final rotated = tester.widget<RotatedBox>(find.byType(RotatedBox));
    expect(rotated.quarterTurns, 1);
  });

  testWidgets('portrait with rotation OFF keeps upright single keyboard',
      (tester) async {
    await pumpScreen(
      tester,
      size: const Size(390, 844),
      portraitRotationEnabled: false,
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(PianoKeyboard), findsOneWidget);
    expect(find.byType(RotatedBox), findsNothing);
  });

  testWidgets('landscape never rotates even when rotation toggle is on',
      (tester) async {
    await pumpScreen(
      tester,
      size: const Size(844, 390),
      portraitRotationEnabled: true,
    );

    expect(find.byType(PianoKeyboard), findsOneWidget);
    expect(find.byType(RotatedBox), findsNothing);
  });

  testWidgets('rotation toggle in chrome flips portrait rotation state',
      (tester) async {
    await pumpScreen(
      tester,
      size: const Size(390, 844),
      portraitRotationEnabled: true,
    );

    expect(find.byType(RotatedBox), findsOneWidget);
    await tester.tap(find.byTooltip('Portrait rotation on'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(RotatedBox), findsNothing);
    expect(find.byTooltip('Portrait rotation off'), findsOneWidget);
  });

  testWidgets('pressing a key updates active state via controller',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    late PianoController controller;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: PianoTheme.dark,
          home: Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(pianoControllerProvider);
              controller = ref.read(pianoControllerProvider.notifier);
              return Scaffold(
                body: PianoKeyboard(
                  maxWidth: 800,
                  maxHeight: 280,
                  startWhiteIndex: state.startWhiteIndex,
                  onStartWhiteIndexChanged: controller.setStartWhiteIndex,
                  showLabels: true,
                  activeMidis: state.pressedKeys,
                  onKeyDown: controller.noteOn,
                  onKeyUp: controller.noteOff,
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final c4Badge = find.text('C4');
    expect(c4Badge, findsOneWidget);
    final keyFinder = find.ancestor(
      of: c4Badge,
      matching: find.byType(PianoKey),
    );
    expect(keyFinder, findsOneWidget);

    final gesture = await tester.startGesture(tester.getCenter(keyFinder));
    await tester.pump();
    expect(controller.state.pressedKeys.contains(60), isTrue);
    await gesture.up();
    await tester.pump();
    expect(controller.state.pressedKeys.contains(60), isFalse);
  });
}
