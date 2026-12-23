import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('frozen v1 fixture loads, prunes unknown ids, keeps valid data and streaks', () async {
    SharedPreferences.setMockInitialValues({'career_profile': File('test/fixtures/career_v1.json').readAsStringSync()});
    final p = await CareerService.instance.load();
    expect(p.corrupt, isFalse);
    expect(p.games.keys, ['simon']);
    expect(p.games['simon'], {'started': 4, 'completed': 3, 'won': 2, 'seconds': 120});
    expect(p.gamesPlayed, 1);
    expect(p.wins, 2);
    expect(p.unlocked.keys, ['first_win']);
    expect([p.streak, p.bestStreak, p.lastDay], [2, 5, '2026-12-01']);
    expect(p.noUndoWin, isTrue);
    expect(p.toJson(), contains('"v":1'));
  });
}
