import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/utils/loss_text.dart';

void main() {
  test('every screen passes gameOverMessage through LossText', () {
    final call = RegExp(r'gameOverMessage:\s*(?!\s|LossText\.)');
    for (final f in Directory('lib/screens').listSync().whereType<File>()) {
      final isBase = f.path.endsWith('base_game_screen.dart'); // declares the parameter
      expect(!isBase && call.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });

  // reason (what ended the run) + tip, per game.
  final cases = <String, String>{
    'binaryLights': LossText.binaryLights(12),
    'colorFlood': LossText.colorFlood(12),
    'gridPainter': LossText.gridPainter(12),
    'shapeShift': LossText.shapeShift(12),
    'mirrorMatch': LossText.mirrorMatch(12),
    'simon': LossText.simon(5),
    'collapse': LossText.collapse(5),
    'pulse': LossText.pulse(5),
    'gridRunner': LossText.gridRunner,
    'rotateMatrix': LossText.rotateMatrix,
    'gravityShift': LossText.gravityShift,
    'pathWeaver': LossText.pathWeaver,
    'wordSearch': LossText.wordSearch,
    'chainReaction': LossText.chainReaction,
    'cluster': LossText.cluster,
    'gridMiner energy': LossText.gridMiner(energy: true),
    'gridMiner moves': LossText.gridMiner(energy: false),
    'territory bust': LossText.territory(bust: true),
    'territory stuck': LossText.territory(bust: false),
  };
  cases.forEach((name, text) {
    test('$name has a reason and a next-time tip', () {
      final parts = text.split('Next time: ');
      expect(parts.length, 2, reason: text);
      expect(parts[0].trim(), isNotEmpty);
      expect(parts[1].trim(), isNotEmpty);
    });
  });

  test('scores and limits are kept', () {
    expect(LossText.simon(5), contains('Final score: 5'));
    expect(LossText.collapse(5), contains('Final Score: 5'));
    expect(LossText.pulse(5), contains('Final Score: 5'));
    expect(LossText.colorFlood(12), contains('move limit of 12'));
  });
}
