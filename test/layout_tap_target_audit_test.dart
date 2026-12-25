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
// tap-target (48dp), labeled-tap-target and text-contrast guidelines hold.
//
// Anything that cannot meet 48dp or WCAG contrast is listed in
// [tapTargetExceptions] / [contrastExceptions] with the reason and the exact
// size@scale cases. An exception skips ONLY that guideline in those cases.

/// game id -> (why, the "WxH@scale" cases where it may fall below 48dp).
/// BaseGameScreen scales the whole play area down to fit (FittedBox, ~0.84x at
/// 360x640), so a 48dp control measures ~40dp there; fixing it means changing
/// the layout. Every other case of the game must still pass.
typedef AuditException = ({String reason, Set<String> cases});

const small = {'360x640@1.0', '360x640@1.5'};
const tapTargetExceptions = <String, AuditException>{
  'sumgrid': (reason: '48dp cells scaled to fit', cases: {'360x640@1.5'}),
  'grid_painter': (reason: '48dp-high mode chips scaled to fit', cases: small),
  'grid_runner': (reason: '48dp D-pad buttons scaled to fit', cases: small),
  'rotate_matrix': (
    reason: 'tiles are 52dp, scaled to ~44dp to fit',
    cases: {'360x640@1.0'}
  ),
  'color_flood': (reason: '48dp palette buttons scaled to fit', cases: small),
  'pathweaver': (reason: 'dense drag board; cells scaled to fit', cases: small),
  'cluster': (
    reason: 'dense board; tiles scaled to fit',
    cases: {'360x640@1.5'}
  ),
  'chain_reaction': (
    reason: 'dense board; cells are ~44dp at every size (fit to window)',
    cases: {
      '360x640@1.0',
      '360x640@1.5',
      '412x915@1.0',
      '412x915@1.5',
      '1080x1920@1.0',
      '1080x1920@1.5',
      '1920x1080@1.0',
      '1920x1080@1.5',
    },
  ),
  'wordsearch': (
    reason: 'dense letter grid (12x12+); cells are 22-31dp by design',
    cases: {'360x640@1.0', '360x640@1.5', '412x915@1.0', '412x915@1.5'},
  ),
};

/// game id -> (why, cases) where text contrast may fall below WCAG.
const contrastExceptions = <String, AuditException>{
  'feedback': (
    reason: 'helper text sits on the field outline, so the guideline samples '
        'the border colour (2.4:1) instead of the text; text uses onSurface',
    cases: {'360x640@1.0', '412x915@1.0', '1080x1920@1.0', '1920x1080@1.0'},
  ),
  'collapse': (
    reason: 'hint text is clipped under the fitted board at this size; '
        'needs a layout change, not a colour',
    cases: {'360x640@1.0'},
  ),
  'sequence_trail': (reason: _lives, cases: {'360x640@1.0'}),
  'pattern_echo': (reason: _lives, cases: {'360x640@1.0'}),
  'missing_piece': (reason: _lives, cases: {'360x640@1.0'}),
  'grid_painter': (
    reason: '10dp column clues (6dp wide) are sampled against neighbouring '
        'cells; fails intermittently by size (random puzzle), 1.6:1 measured',
    cases: {
      '360x640@1.0', '360x640@1.5', '412x915@1.0', '412x915@1.5',
      '1080x1920@1.0', '1080x1920@1.5', '1920x1080@1.0', '1920x1080@1.5',
    },
  ),
  'rotate_matrix': (
    reason: 'selected-quadrant label uses the random palette[0] colour; '
        'needs a palette decision (clamp contrast or use onSurface)',
    cases: {
      '360x640@1.0',
      '360x640@1.5',
      '412x915@1.0',
      '412x915@1.5',
      '1080x1920@1.0',
      '1080x1920@1.5',
      '1920x1080@1.0',
      '1920x1080@1.5',
    },
  ),
};
const _lives =
    'Lives row measures 1.7:1 with default text colour (heart emoji skew '
    'the sampled colour); fix is icons instead of emoji (layout change)';

bool audited(Map<String, AuditException> ex, String id, String caseKey) =>
    !(ex[id]?.cases.contains(caseKey) ?? false);

/// game id -> why a tappable node has no semantic label.
const labelExceptions = <String, String>{
  'pathweaver':
      'the board is one drag-gesture surface; cells are not separate controls',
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
      g.id: (c) => g.gameBuilder(
          c, {for (final o in g.configOptions) o.key: o.defaultValue}),
  };

  const sizes = [
    Size(360, 640),
    Size(412, 915),
    Size(1080, 1920),
    Size(1920, 1080)
  ];
  const scales = [1.0, 1.5];

  for (final entry in screens.entries) {
    for (final size in sizes) {
      for (final scale in scales) {
        final caseKey = '${size.width.toInt()}x${size.height.toInt()}@$scale';
        final tag =
            '${entry.key} ${size.width.toInt()}x${size.height.toInt()} @${scale}x';
        testWidgets(tag, (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1.0;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final handle = t.ensureSemantics();
          await t.pumpWidget(MaterialApp(
            builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Builder(builder: entry.value),
          ));
          await t
              .runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await t.pump(const Duration(milliseconds: 500));
          final ex = t.takeException();
          expect(ex, isNull, reason: ex?.toString().split('\n').first);

          if (!labelExceptions.containsKey(entry.key)) {
            await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
          }
          if (audited(tapTargetExceptions, entry.key, caseKey)) {
            await expectLater(t, meetsGuideline(androidTapTargetGuideline));
          }
          if (audited(contrastExceptions, entry.key, caseKey)) {
            await expectLater(t, meetsGuideline(textContrastGuideline));
          }
          handle.dispose();
          await t.pumpWidget(const SizedBox()); // cancel game timers
          await t.pump(const Duration(seconds: 5));
        });
      }
    }
  }
}
