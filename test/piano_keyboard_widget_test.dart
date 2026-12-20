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
    // Black keys must not show sharp labels.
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
    const Size(1024, 768), // tablet
    const Size(1440, 900), // desktop
  ]) {
    testWidgets('PianoScreen lays out cleanly at ${size.width}x${size.height}',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: PianoScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(PianoKeyboard), findsWidgets);
      expect(find.byType(PianoKey), findsWidgets);

      // White keys should remain within comfort width.
      final whiteKey = tester
          .widgetList<PianoKey>(find.byType(PianoKey))
          .firstWhere((k) => !k.isBlack);
      final whiteSize = tester.getSize(find.byWidget(whiteKey));
      expect(whiteSize.width,
          greaterThanOrEqualTo(PianoKeyboardLayout.minWhiteKeyWidth - 0.5));
      expect(
        whiteSize.width,
        lessThanOrEqualTo(PianoKeyboardLayout.maxWhiteKeyWidth + 0.5),
      );
    });
  }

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
                  startWhiteIndex: state.lowerStartWhiteIndex,
                  onStartWhiteIndexChanged: controller.setLowerStartWhiteIndex,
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

    // Tap the white PianoKey that owns the C4 badge (not the badge text —
    // Listener is on the key, and pcm audio may not be initialized in tests).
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
