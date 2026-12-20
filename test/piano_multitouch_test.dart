import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/models/piano_keyboard_spec.dart';
import 'package:piano_app/theme/piano_theme.dart';
import 'package:piano_app/widgets/piano_key.dart';
import 'package:piano_app/widgets/piano_keyboard.dart';

void main() {
  testWidgets(
    'four simultaneous pointers trigger four noteOns; lifting one only noteOffs that key',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 420));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final noteOns = <int>[];
      final noteOffs = <int>[];
      final active = <int>{};

      final start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60);

      await tester.pumpWidget(
        MaterialApp(
          theme: PianoTheme.dark,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return PianoKeyboard(
                  maxWidth: 900,
                  maxHeight: 300,
                  startWhiteIndex: start,
                  onStartWhiteIndexChanged: (_) {},
                  activeMidis: active,
                  onKeyDown: (midi) {
                    noteOns.add(midi);
                    setState(() => active.add(midi));
                  },
                  onKeyUp: (midi) {
                    noteOffs.add(midi);
                    setState(() => active.remove(midi));
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Four distinct white keys around C4.
      const midis = [60, 62, 64, 65]; // C4 D4 E4 F4
      final centers = <Offset>[];
      for (final midi in midis) {
        final key = find.byKey(ValueKey<int>(midi));
        expect(key, findsOneWidget, reason: 'missing key $midi');
        centers.add(tester.getCenter(key));
      }

      final g0 = await tester.startGesture(centers[0], pointer: 10);
      final g1 = await tester.startGesture(centers[1], pointer: 11);
      final g2 = await tester.startGesture(centers[2], pointer: 12);
      final g3 = await tester.startGesture(centers[3], pointer: 13);
      await tester.pump();

      expect(noteOns.toSet(), midis.toSet());
      expect(active, midis.toSet());
      expect(noteOffs, isEmpty);

      // Lift only the second finger (D4).
      await g1.up();
      await tester.pump();

      expect(noteOffs, [62]);
      expect(active, {60, 64, 65});

      await g0.up();
      await g2.up();
      await g3.up();
      await tester.pump();

      expect(active, isEmpty);
      expect(noteOffs.toSet(), midis.toSet());
    },
  );

  testWidgets('two pointers on the same key stay down until both lift',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final noteOns = <int>[];
    final noteOffs = <int>[];
    final active = <int>{};
    final start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60);

    await tester.pumpWidget(
      MaterialApp(
        theme: PianoTheme.dark,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return PianoKeyboard(
                maxWidth: 800,
                maxHeight: 280,
                startWhiteIndex: start,
                onStartWhiteIndexChanged: (_) {},
                showMiniMap: false,
                activeMidis: active,
                onKeyDown: (midi) {
                  noteOns.add(midi);
                  setState(() => active.add(midi));
                },
                onKeyUp: (midi) {
                  noteOffs.add(midi);
                  setState(() => active.remove(midi));
                },
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final key = find.byKey(const ValueKey<int>(60));
    final box = tester.getRect(key);
    final p1 = box.center.translate(-4, 0);
    final p2 = box.center.translate(4, 0);

    final g1 = await tester.startGesture(p1, pointer: 21);
    final g2 = await tester.startGesture(p2, pointer: 22);
    await tester.pump();

    expect(noteOns, [60]);
    expect(active, {60});

    await g1.up();
    await tester.pump();
    expect(noteOffs, isEmpty);
    expect(active, {60});

    await g2.up();
    await tester.pump();
    expect(noteOffs, [60]);
    expect(active, isEmpty);
  });

  testWidgets('sliding one finger transitions notes without breaking others',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final active = <int>{};
    final start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60);

    await tester.pumpWidget(
      MaterialApp(
        theme: PianoTheme.dark,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return PianoKeyboard(
                maxWidth: 900,
                maxHeight: 300,
                startWhiteIndex: start,
                onStartWhiteIndexChanged: (_) {},
                activeMidis: active,
                onKeyDown: (midi) => setState(() => active.add(midi)),
                onKeyUp: (midi) => setState(() => active.remove(midi)),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final c4 = tester.getCenter(find.byKey(const ValueKey<int>(60)));
    final d4 = tester.getCenter(find.byKey(const ValueKey<int>(62)));
    final e4 = tester.getCenter(find.byKey(const ValueKey<int>(64)));

    // Hold E4 with pointer A.
    final hold = await tester.startGesture(e4, pointer: 30);
    await tester.pump();
    expect(active.contains(64), isTrue);

    // Slide pointer B from C4 → D4.
    final slide = await tester.startGesture(c4, pointer: 31);
    await tester.pump();
    expect(active.contains(60), isTrue);
    expect(active.contains(64), isTrue);

    await slide.moveTo(d4);
    await tester.pump();
    expect(active.contains(60), isFalse);
    expect(active.contains(62), isTrue);
    expect(active.contains(64), isTrue,
        reason: 'held E4 must remain while other finger slides');

    await slide.up();
    await hold.up();
    await tester.pump();
    expect(active, isEmpty);
  });

  testWidgets('PianoKey remains visual-only (no per-key Listener)',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 40,
            height: 120,
            child: PianoKey(
              midi: 60,
              isBlack: false,
              active: false,
              label: 'C4',
            ),
          ),
        ),
      ),
    );
    // Touch handling lives on PianoKeyboard; PianoKey itself has no Listener.
    expect(
      find.descendant(
        of: find.byType(PianoKey),
        matching: find.byType(Listener),
      ),
      findsNothing,
    );
  });
}
