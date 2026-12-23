import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/services/game_registry.dart';
import 'package:gridmind/utils/rules_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
      'every game with config options has a sentence beyond the option lines, max 3 per case',
      () {
    for (final g
        in GameRegistry.games.where((g) => g.configOptions.isNotEmpty)) {
      final cfg = g.resolveConfig({});
      final lines = activeRules(g.id, cfg);
      final extra = lines.length -
          g.configOptions.where((o) => cfg[o.key] != null).length;
      expect(extra, inInclusiveRange(1, 3), reason: g.id);
    }
  });

  test('every ConfigOption key is read by its game builder', () {
    final src = File('lib/services/game_registry.dart').readAsStringSync();
    final starts =
        RegExp(r"^\s+id: '(\w+)',", multiLine: true).allMatches(src).toList();
    for (var n = 0; n < starts.length; n++) {
      final id = starts[n].group(1)!;
      final body = src.substring(starts[n].start,
          n + 1 < starts.length ? starts[n + 1].start : src.length);
      final builder = body.substring(body.indexOf('gameBuilder'));
      final g = GameRegistry.games.firstWhere((g) => g.id == id);
      for (final o in g.configOptions) {
        expect(builder.contains("config['${o.key}']"), isTrue,
            reason: '$id.${o.key} is never read');
      }
    }
  });

  test('a rule that is off does not appear', () {
    final c = GameRegistry.games
        .firstWhere((g) => g.id == 'sequence_trail')
        .resolveConfig({});
    expect(activeRules('sequence_trail', c).join(' '),
        isNot(contains('Never tap an X')));
    c['enableDecoys'] = true;
    expect(
        activeRules('sequence_trail', c).join(' '), contains('Never tap an X'));
  });
}
