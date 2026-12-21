import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/models/game_metadata.dart';
import 'package:gridmind/screens/base_game_screen.dart';
import 'package:gridmind/services/app_persistence_service.dart';
import 'package:gridmind/services/game_registry.dart';
import 'package:shared_preferences/shared_preferences.dart';

GameMetadata _g(String id) => GameRegistry.games.firstWhere((g) => g.id == id);

Widget _won(String id, Map<String, dynamic> cfg, {VoidCallback? onReset}) => MaterialApp(
      home: BaseGameScreen(
        title: 'T',
        isGameWon: true,
        gameId: id,
        gameConfig: cfg,
        onReset: onReset ?? () {},
        child: const SizedBox(height: 50),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('harderConfig raises one setting per game config shape, null at max', () {
    // Sum Grid: slider only.
    expect(_g('sumgrid').harderConfig({'gridSize': 4})!['gridSize'], 5.0);
    expect(_g('sumgrid').harderConfig({'gridSize': 8}), isNull);
    // Chain Reaction: slider first, then the difficulty dropdown.
    expect(_g('chain_reaction').harderConfig({'gridSize': 6, 'difficulty': 'easy'})!['gridSize'], 7.0);
    final d = _g('chain_reaction').harderConfig({'gridSize': 8, 'difficulty': 'easy'})!;
    expect([d['gridSize'], d['difficulty']], [8.0, 'medium']);
    expect(_g('chain_reaction').harderConfig({'gridSize': 8, 'difficulty': 'hard'}), isNull);
    // Pulse: speed dropdown.
    expect(_g('pulse').harderConfig({'gridSize': 6, 'speed': 'slow'})!['speed'], 'normal');
  });

  for (final size in const [Size(360, 640), Size(1080, 1920)]) {
    testWidgets('win shows Next row, no overflow at ${size.width.toInt()}x${size.height.toInt()}', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1.0;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(_won('sumgrid', {'gridSize': 4}));
      expect(t.takeException(), isNull);
      expect(find.text('Try a harder setting'), findsOneWidget);
      expect(find.text('Play again'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Try a harder setting')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Play again')), findsOneWidget);
    });
  }

  testWidgets('harder option hidden at the maximum; Play again restarts', (t) async {
    var resets = 0;
    await t.pumpWidget(_won('sumgrid', {'gridSize': 8}, onReset: () => resets++));
    expect(find.text('Try a harder setting'), findsNothing);
    await t.tap(find.text('Play again'));
    expect(resets, 1);
  });

  testWidgets('a second game with a different config shape also gets the row', (t) async {
    await t.pumpWidget(_won('pulse', {'gridSize': 6, 'speed': 'slow'}));
    expect(find.text('Try a harder setting'), findsOneWidget);
    await t.tap(find.text('Try a harder setting'));
    await t.pumpAndSettle();
    expect(find.text('Pulse'), findsWidgets); // replaced by the harder Pulse game
  });

  test('corrupt saved config: notice once, only that key reset, scores untouched', () async {
    SharedPreferences.setMockInitialValues({
      'last_config_simon': '{not json',
      'last_config_pulse': '{"gridSize":4.0}',
    });
    final p = AppPersistenceService();
    final cfg = {'gridSize': 4.0};
    await p.updateConfigHighScore('pulse', cfg, 9);
    expect(await p.getLastConfig('simon'), isNull);
    expect(AppPersistenceService.takeResetNotice(), isTrue);
    expect(AppPersistenceService.takeResetNotice(), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('last_config_simon'), isFalse);
    expect(prefs.getString('last_config_pulse'), isNotNull);
    expect(await p.getConfigHighScore('pulse', cfg), 9);
    // Second read: key gone, so no second notice.
    await p.getLastConfig('simon');
    expect(AppPersistenceService.takeResetNotice(), isFalse);
  });

  test('bad custom palette hex resets only the palette key', () async {
    SharedPreferences.setMockInitialValues({'custom_palette_colors': 'ff0000ff,zzz', 'favorite_games': ['pulse']});
    final p = AppPersistenceService();
    expect(await p.getCustomPalette(), isEmpty);
    expect(AppPersistenceService.takeResetNotice(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('custom_palette_colors'), isFalse);
    expect(prefs.getStringList('favorite_games'), ['pulse']);
  });
}
