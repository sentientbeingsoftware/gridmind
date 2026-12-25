import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/screens/base_setup_screen.dart';
import 'package:gridmind/screens/career_screen.dart';
import 'package:gridmind/screens/feedback_screen.dart';
import 'package:gridmind/services/game_registry.dart';

import 'layout_tap_target_audit_test.dart' show audited, contrastExceptions;
import 'package:shared_preferences/shared_preferences.dart';

// Same audit as layout_tap_target_audit_test.dart (4 sizes x 2 text scales:
// no overflow, 48dp targets, labeled targets, text contrast) for the setup screen of every
// game, Career and Feedback. Tap targets allow no exceptions; contrast exceptions live in
// [contrastExceptions] of the main audit.
void main() {
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final loader = FontLoader('Roboto');
    for (final f in ['Regular', 'Medium', 'Bold']) {
      final file = File('$root/bin/cache/artifacts/material_fonts/Roboto-$f.ttf');
      if (root != null && file.existsSync()) {
        loader.addFont(
            Future.value(ByteData.sublistView(file.readAsBytesSync())));
      }
    }
    await loader.load();
  });

  setUp(() => SharedPreferences.setMockInitialValues(
      {'telemetry_consent_answered': true}));

  final screens = <String, Widget Function(BuildContext)>{
    'career': (_) => const CareerScreen(),
    'feedback': (_) => const FeedbackScreen(diagnostics: {}),
    for (final g in GameRegistry.games)
      'setup_${g.id}': (_) => BaseSetupScreen(game: g),
  };

  const sizes = [Size(360, 640), Size(412, 915), Size(1080, 1920), Size(1920, 1080)];
  const scales = [1.0, 1.5];

  for (final entry in screens.entries) {
    for (final size in sizes) {
      for (final scale in scales) {
        final caseKey = '${size.width.toInt()}x${size.height.toInt()}@$scale';
        final tag = '${entry.key} ${size.width.toInt()}x${size.height.toInt()} @${scale}x';
        testWidgets(tag, (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1.0;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final handle = t.ensureSemantics();
          await t.pumpWidget(MaterialApp(
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(builder: entry.value),
          ));
          await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await t.pump(const Duration(milliseconds: 500));
          final ex = t.takeException();
          expect(ex, isNull, reason: ex?.toString().split('\n').first);
          await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          if (audited(contrastExceptions, entry.key, caseKey)) {
            await expectLater(t, meetsGuideline(textContrastGuideline));
          }
          handle.dispose();
          await t.pumpWidget(const SizedBox());
          await t.pump(const Duration(seconds: 5));
        });
      }
    }
  }
}
