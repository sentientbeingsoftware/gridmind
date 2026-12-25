import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/screens/base_game_screen.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app({VoidCallback? onUndo}) => MaterialApp(
      home: BaseGameScreen(
        title: 'T',
        gameId: 'simon',
        gameConfig: const {},
        onReset: () {},
        onUndo: onUndo ?? () {},
        child: const SizedBox(),
      ),
    );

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

  testWidgets('AppBar Restart abandons the run, starts a new one', (t) async {
    await t.pumpWidget(_app());
    await _settle(t);
    await t.tap(find.byTooltip('Restart'));
    await _settle(t);
    final p = (await t.runAsync(() => CareerService.instance.load()))!;
    expect(p.games['simon'], containsPair('started', 2));
    expect(p.games['simon'], containsPair('completed', 0));
  });

  testWidgets('time in Settings is not career play time', (t) async {
    await t.pumpWidget(_app());
    await _settle(t);
    await t.tap(find.byTooltip('Settings'));
    await t.pumpAndSettle();
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 1200)));
    await t.pageBack();
    await t.pumpAndSettle();
    await t.pumpWidget(const MaterialApp(home: SizedBox())); // abandon -> addTime
    await _settle(t);
    final p = (await t.runAsync(() => CareerService.instance.load()))!;
    expect(p.games['simon'], containsPair('seconds', 0));
  });
}
