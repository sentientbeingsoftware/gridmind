import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/screens/walkthrough_dialog.dart';
import 'package:gridmind/services/game_registry.dart';
import 'package:gridmind/services/walkthroughs.dart';

void main() {
  test('every game has 3+ non-empty steps of at most 160 chars', () {
    for (final g in GameRegistry.games) {
      final steps = g.walkthroughSteps;
      expect(steps.length, greaterThanOrEqualTo(3), reason: g.id);
      for (final s in steps) {
        expect(s.trim(), isNotEmpty, reason: g.id);
        // The keyboard step carries its own longer hint text.
        if (!s.startsWith('Keyboard: ')) {
          expect(s.length, lessThanOrEqualTo(160), reason: '${g.id}: $s');
        }
      }
    }
  });

  test('keyboard step stays last and map has no unknown ids', () {
    final ids = GameRegistry.games.map((g) => g.id).toSet();
    expect(ids.containsAll(kWalkthroughs.keys), isTrue);
    for (final g in GameRegistry.games.where((g) => g.keyboardHint != null)) {
      final steps = g.walkthroughSteps;
      expect(steps.last, startsWith('Keyboard: '), reason: g.id);
      expect(steps.where((s) => s.startsWith('Keyboard: ')).length, 1);
    }
  });

  for (final id in ['pathweaver', 'grid_painter', 'territory']) {
    testWidgets('$id dialog pages through at 360x640, text x1.5', (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final game = GameRegistry.games.firstWhere((g) => g.id == id);
      await t.pumpWidget(MaterialApp(
        builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: w!),
        home: Builder(
            builder: (c) => TextButton(
                onPressed: () => showWalkthroughDialog(c, game),
                child: const Text('go'))),
      ));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      for (var i = 0; i < game.walkthroughSteps.length; i++) {
        expect(find.byKey(const Key('walkthrough_dialog')), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.tap(find.byKey(const Key('walkthrough_next')));
        await t.pumpAndSettle();
      }
      expect(find.byKey(const Key('walkthrough_dialog')), findsNothing);
    });
  }
}
