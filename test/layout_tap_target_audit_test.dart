import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/screens/menu_screen.dart';
import 'package:gridmind/screens/settings_screen.dart';
import 'package:gridmind/services/game_registry.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Pumps the hub, Settings and one screen of every registered game at four
// window sizes and two text scales: no layout overflow, and the Android
// tap-target (48dp) and labeled-tap-target guidelines hold.
//
// Anything that cannot meet 48dp is listed in [tapTargetExceptions] with the
// reason. An exception skips ONLY that one guideline; overflow is always asserted.

/// game id -> why its tap targets may fall below 48dp. BaseGameScreen scales
/// the whole play area down to fit (FittedBox, ~0.84x at 360x640), so a
/// 48dp control measures ~40dp there; fixing it means changing the layout.
const tapTargetExceptions = <String, String>{
  'sumgrid': '48dp cells scaled to fit at 360x640 @1.5x text',
  'grid_painter': '48dp-high mode chips scaled to fit at 360x640',
  'grid_runner': '48dp D-pad buttons scaled to fit at 360x640',
  'rotate_matrix': 'tiles are 52dp, scaled to ~44dp to fit at 360x640',
  'color_flood': '48dp palette buttons scaled to fit at 360x640',
  'pathweaver': 'dense drag board; cells scaled to fit at 360x640',
  'cluster': 'dense board; tiles scaled to fit at 360x640 @1.5x text',
  'chain_reaction': 'dense board; cells are ~44dp at every size (fit to window)',
  'wordsearch': 'dense letter grid (12x12+); cells are 22-31dp by design',
};

/// game id -> why a tappable node has no semantic label.
const labelExceptions = <String, String>{
  'pathweaver': 'the board is one drag-gesture surface; cells are not separate controls',
};

void main() {
  // Ahem is ~2x wider than Roboto and invents overflows; use the real font.
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    final dir = '$root/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final f in ['Regular', 'Medium', 'Bold']) {
      final file = File('$dir/Roboto-$f.ttf');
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
    'hub': (_) => const MenuScreen(),
    'settings': (_) => const SettingsScreen(),
    for (final g in GameRegistry.games)
      g.id: (c) =>
          g.gameBuilder(c, {for (final o in g.configOptions) o.key: o.defaultValue}),
  };

  const sizes = [Size(360, 640), Size(412, 915), Size(1080, 1920), Size(1920, 1080)];
  const scales = [1.0, 1.5];

  for (final entry in screens.entries) {
    for (final size in sizes) {
      for (final scale in scales) {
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

          if (!labelExceptions.containsKey(entry.key)) {
            await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          }
          if (!tapTargetExceptions.containsKey(entry.key)) {
            await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          }
          handle.dispose();
          await t.pumpWidget(const SizedBox()); // cancel game timers
          await t.pump(const Duration(seconds: 5));
        });
      }
    }
  }
}
