import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/services/game_registry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _ids = ['territory', 'sumgrid', 'collapse', 'wordsearch'];

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester t, String id, Map<String, dynamic> over,
      {Size size = const Size(412, 915), double scale = 1}) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final game = GameRegistry.games.firstWhere((g) => g.id == id);
    final cfg = game.resolveConfig(over);
    await t.pumpWidget(MaterialApp(
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: child!),
      home: Builder(builder: (c) => game.gameBuilder(c, cfg)),
    ));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.byTooltip('Rules'));
    await t.pumpAndSettle();
  }

  for (final id in _ids) {
    testWidgets('$id sheet lists every setup option', (t) async {
      await open(t, id, {});
      for (final o in GameRegistry.games.firstWhere((g) => g.id == id).configOptions) {
        expect(find.textContaining('${o.label}: '), findsOneWidget, reason: o.key);
      }
      expect(find.text('Active rules'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('territory hides rules that are off', (t) async {
    await open(t, 'territory', {'traps': 'off', 'rival': false});
    expect(find.textContaining('hidden traps'), findsNothing);
    expect(find.textContaining('rival claims'), findsNothing);
    expect(find.textContaining('going over busts you'), findsOneWidget);
  });

  testWidgets('territory shows traps and rival when on', (t) async {
    await open(t, 'territory', {'traps': 'high', 'rival': true});
    expect(find.textContaining('hidden traps'), findsOneWidget);
    expect(find.textContaining('rival claims'), findsOneWidget);
    expect(find.text('Hidden Traps: High (~10%)'), findsOneWidget);
  });

  testWidgets('text scale 1.5 on a 360x640 phone does not overflow', (t) async {
    await open(t, 'territory', {'traps': 'high', 'rival': true},
        size: const Size(360, 640), scale: 1.5);
    expect(t.takeException(), isNull);
    expect(find.textContaining('rival claims'), findsOneWidget);
  });

  testWidgets('1080x1920 does not overflow', (t) async {
    await open(t, 'wordsearch', {}, size: const Size(1080, 1920));
    expect(t.takeException(), isNull);
    expect(find.textContaining('hidden words'), findsOneWidget);
  });

  testWidgets('chip has a button semantics label', (t) async {
    final h = t.ensureSemantics();
    await open(t, 'sumgrid', {});
    expect(find.bySemanticsLabel(RegExp(r'\d+ active rules')), findsOneWidget);
    expect(find.bySemanticsLabel('Active rules'), findsOneWidget);
    h.dispose();
  });
}
