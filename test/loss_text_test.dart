import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gridmind/screens/missing_piece_game_screen.dart';
import 'package:gridmind/screens/pattern_echo_game_screen.dart';
import 'package:gridmind/screens/sequence_trail_game_screen.dart';
import 'package:gridmind/utils/loss_text.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('no screen passes the bare Game Over! message', () {
    final bare = RegExp(r"gameOverMessage:[^;]*'Game Over!'");
    for (final f in Directory('lib/screens').listSync().whereType<File>()) {
      expect(bare.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  testWidgets('missing piece loss shows reason and tip', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: MissingPieceGameScreen(
        gridSize: 3,
        contentType: 'numbers',
        initialHiddenCount: 1,
        lives: 1,
        testMode: true,
        testValues: ['1', '2', '3', '4', '5', '6', '7', '8', '9'],
        testHiddenIndices: [4],
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, '1'));
    await tester.pumpAndSettle();
    expect(find.text(LossText.missingPiece), findsOneWidget);
  });

  testWidgets('sequence trail loss shows reason and tip', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: SequenceTrailGameScreen(
        gridSize: 3,
        timeLimit: 5.0,
        enableDecoys: false,
        enableMoving: false,
        lives: 1,
        testMode: true,
        testLayout: [1, 2, -1, -1, -1, -1, -1, -1, -1],
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(find.text(LossText.sequenceTrail), findsOneWidget);
  });

  testWidgets('pattern echo loss shows reason and tip', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: PatternEchoGameScreen(
        gridSize: 3,
        transformationMode: 'rotate',
        displayMode: 'mental',
        lives: 1,
        testMode: true,
        testPattern: [Point(0, 0)],
        testTransformation: 'rotate90',
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
      of: find.byType(GridView),
      matching: find.byType(GestureDetector),
    ).first);
    await tester.pumpAndSettle();
    expect(find.text(LossText.patternEcho), findsOneWidget);
  });

  test('sum grid text includes score and tip', () {
    expect(LossText.sumGrid(7), contains('Final Score: 7'));
    expect(LossText.sumGrid(7), contains('Next time'));
  });
}
