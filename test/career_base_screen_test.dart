import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gridmind/screens/base_game_screen.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(bool won, {bool over = false}) => MaterialApp(
      home: BaseGameScreen(
        title: 'T',
        gameId: 'simon',
        gameConfig: const {'difficulty': 'hard'},
        isGameWon: won,
        isGameOver: over,
        onUndo: () {},
        child: const SizedBox(),
      ),
    );

// Fire-and-forget career writes hop between the fake-async and real zones; alternate to drain both.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    await t.pump();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CareerService.instance.resetQueue();
  });

  testWidgets('BaseGameScreen records start, win (toast) and unlocks once', (t) async {
    await t.pumpWidget(_app(false));
    await _settle(t);
    await t.pumpWidget(_app(true));
    await _settle(t);
    expect(find.textContaining('Achievement unlocked'), findsWidgets);
    final p = (await t.runAsync(() => CareerService.instance.load()))!;
    expect(p.games['simon'], containsPair('started', 1));
    expect(p.games['simon'], containsPair('won', 1));
    expect(p.hardWin, isTrue);
    expect(p.noUndoWin, isTrue);
  });

  testWidgets('leaving an unfinished game counts as started, not completed', (t) async {
    await t.pumpWidget(_app(false));
    await _settle(t);
    await t.pumpWidget(const MaterialApp(home: SizedBox()));
    await _settle(t);
    final p = (await t.runAsync(() => CareerService.instance.load()))!;
    expect(p.games['simon'], containsPair('started', 1));
    expect(p.games['simon'], containsPair('completed', 0));
  });
}
