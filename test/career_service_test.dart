import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final svc = CareerService.instance;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('win, loss and abandon update stats', () async {
    await svc.gameStarted('simon');
    await svc.gameEnded('simon', won: true, seconds: 30);
    await svc.gameStarted('simon');
    await svc.gameEnded('simon', won: false, seconds: 10);
    await svc.gameStarted('simon');
    await svc.addTime('simon', 5); // abandoned
    final p = await svc.load();
    expect(p.games['simon'], {'started': 3, 'completed': 2, 'won': 1, 'seconds': 45});
    expect(p.favourite, 'simon');
  });

  test('streak continues on consecutive days, resets after a gap, best is kept', () async {
    for (final d in [1, 2, 3, 10]) {
      await svc.gameStarted('simon', now: DateTime(2026, 12, d, 12));
    }
    await svc.gameStarted('simon', now: DateTime(2026, 12, 10, 18)); // same day: no change
    final p = await svc.load();
    expect(p.streak, 1);
    expect(p.bestStreak, 3);
  });

  test('achievements unlock once', () async {
    final first = await svc.gameEnded('simon', won: true, seconds: 1, undoAvailable: true);
    expect(first.map((a) => a.id), containsAll(['first_win', 'no_undo']));
    final second = await svc.gameEnded('simon', won: true, seconds: 1, undoAvailable: true);
    expect(second, isEmpty);
    final hard = await svc.gameEnded('simon', won: true, seconds: 1, hard: true);
    expect(hard.map((a) => a.id), ['hard_win']);
  });

  test('undo used or unavailable does not earn no_undo', () async {
    final r = await svc.gameEnded('simon', won: true, seconds: 1, undoAvailable: true, usedUndo: true);
    expect(r.map((a) => a.id), ['first_win']);
  });

  test('corrupt or future-version profile is tolerated', () async {
    for (final raw in ['{not json', '{"v":99,"games":{},"unlocked":{}}', '[]', '{"v":1,"games":5}']) {
      SharedPreferences.setMockInitialValues({'career_profile': raw});
      final p = await svc.load();
      expect(p.corrupt, isTrue, reason: raw);
      expect(p.wins, 0);
    }
    // A game start must not overwrite it before the notice is shown (see career_recovery_test.dart).
    await svc.gameStarted('simon');
    expect((await svc.load()).corrupt, isTrue);
  });

  test('missing data is a fresh profile, not corrupt', () async {
    expect((await svc.load()).corrupt, isFalse);
  });
}
