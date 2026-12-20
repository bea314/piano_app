import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/theme/piano_theme.dart';
import 'package:piano_app/widgets/piano_screen.dart';

/// Captures PNG screenshots of [PianoScreen] at multiple viewports.
///
/// `flutter test test/piano_visual_screenshots_test.dart`
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Prefer agent artifacts dir when present; otherwise write beside the test.
  final outDir = Directory(
    Directory('/opt/cursor/artifacts').existsSync()
        ? '/opt/cursor/artifacts/piano-keys'
        : '${Directory.systemTemp.path}/piano-keys-screenshots',
  );

  setUpAll(() {
    outDir.createSync(recursive: true);
  });

  for (final entry in <(String, Size)>[
    ('mobile-portrait-390x844', const Size(390, 844)),
    ('mobile-landscape-844x390', const Size(844, 390)),
    ('tablet-1024x768', const Size(1024, 768)),
    ('desktop-1440x900', const Size(1440, 900)),
  ]) {
    testWidgets('screenshot ${entry.$1}', (tester) async {
      final view = tester.view;
      const dpr = 2.0;
      view.physicalSize = Size(entry.$2.width * dpr, entry.$2.height * dpr);
      view.devicePixelRatio = dpr;
      addTearDown(view.resetPhysicalSize);
      addTearDown(view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: PianoTheme.dark,
            home: const RepaintBoundary(
              key: ValueKey('screenshot-root'),
              child: PianoScreen(),
            ),
          ),
        ),
      );
      // Avoid pumpAndSettle — focus / icon themes can keep the scheduler busy.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final boundary = tester.renderObject(
        find.byKey(const ValueKey('screenshot-root')),
      ) as RenderRepaintBoundary;

      final file = File('${outDir.path}/${entry.$1}.png');
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: dpr);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        expect(bytes, isNotNull);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
      });
      expect(file.existsSync(), isTrue);
      expect(file.lengthSync(), greaterThan(2000));
    });
  }
}
