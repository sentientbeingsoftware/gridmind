import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'app_persistence_service.dart';
import 'game_registry.dart';

/// One unlockable achievement. [test] runs against the profile after each finished game.
class Achievement {
  final String id, title, description;
  final bool Function(CareerProfile p) test;
  const Achievement(this.id, this.title, this.description, this.test);
}

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Local-only career data. Stored as one JSON string; nothing is sent anywhere.
class CareerProfile {
  static const int version = 1;

  /// gameId -> {started, completed, won, seconds}
  final Map<String, Map<String, int>> games = {};
  final Map<String, String> unlocked = {}; // achievement id -> unlock day
  String lastDay = '';
  int streak = 0, bestStreak = 0;
  /// Win-only flags that the per-game counters cannot express.
  bool noUndoWin = false, hardWin = false;

  /// True when stored data was unreadable and this profile started empty.
  bool corrupt = false;

  /// True when the main copy was unreadable and this profile came from the backup (info, nothing lost).
  bool recovered = false;

  CareerProfile();

  factory CareerProfile.fromJson(String? raw) {
    final p = CareerProfile();
    if (raw == null || raw.isEmpty) return p;
    try {
      final m = json.decode(raw) as Map<String, dynamic>;
      if (m['v'] != version) throw const FormatException('version');
      // Drop ids of removed/renamed games and achievements so they cannot inflate totals.
      final gameIds = {for (final g in GameRegistry.games) g.id};
      (m['games'] as Map<String, dynamic>).forEach((id, s) {
        if (!gameIds.contains(id)) return;
        final g = (s as Map<String, dynamic>);
        p.games[id] = {
          for (final k in const ['started', 'completed', 'won', 'seconds']) k: (g[k] as num? ?? 0).toInt().clamp(0, 1 << 40),
        };
      });
      final achIds = {for (final a in kAchievements) a.id};
      (m['unlocked'] as Map<String, dynamic>).forEach((k, v) {
        final day = v as String;
        if (achIds.contains(k)) p.unlocked[k] = day;
      });
      p.lastDay = m['lastDay'] as String? ?? '';
      p.streak = (m['streak'] as num? ?? 0).toInt();
      p.bestStreak = (m['bestStreak'] as num? ?? 0).toInt();
      p.noUndoWin = m['noUndoWin'] == true;
      p.hardWin = m['hardWin'] == true;
      return p;
    } catch (_) {
      return CareerProfile()..corrupt = true;
    }
  }

  String toJson() => json.encode({
        'v': version,
        'games': games,
        'unlocked': unlocked,
        'lastDay': lastDay,
        'streak': streak,
        'bestStreak': bestStreak,
        'noUndoWin': noUndoWin,
        'hardWin': hardWin,
      });

  int _sum(String k) => games.values.fold(0, (a, g) => a + (g[k] ?? 0));
  int get started => _sum('started');
  int get completed => _sum('completed');
  int get wins => _sum('won');
  int get seconds => _sum('seconds');
  int get gamesWon => games.values.where((g) => (g['won'] ?? 0) > 0).length;
  int get gamesPlayed => games.length;

  /// Most-started game; first one wins a tie.
  String? get favourite {
    String? best;
    games.forEach((id, g) {
      if (best == null || (g['started'] ?? 0) > (games[best]!['started'] ?? 0)) best = id;
    });
    return best;
  }
}

final List<Achievement> kAchievements = [
  Achievement('first_win', 'First Win', 'Win any game.', (p) => p.wins >= 1),
  Achievement('five_games', 'Five Different Wins', 'Win at least once in 5 different games.', (p) => p.gamesWon >= 5),
  Achievement('wins_25', 'Getting Good', 'Win 25 games in total.', (p) => p.wins >= 25),
  Achievement('wins_100', 'Centurion', 'Win 100 games in total.', (p) => p.wins >= 100),
  Achievement('explorer', 'Explorer', 'Play 10 different games.', (p) => p.gamesPlayed >= 10),
  Achievement('streak_3', 'On a Roll', 'Play on 3 days in a row.', (p) => p.bestStreak >= 3),
  Achievement('streak_7', 'Week Streak', 'Play on 7 days in a row.', (p) => p.bestStreak >= 7),
  Achievement('no_undo', 'No Take-Backs', 'Win a game that has Undo without using it.', (p) => p.noUndoWin),
  Achievement('hard_win', 'Hard Mode', 'Finish a game set to Hard.', (p) => p.hardWin),
  Achievement('hour', 'Settled In', 'Play for one hour in total.', (p) => p.seconds >= 3600),
];

class CareerService {
  CareerService._();
  static final CareerService instance = CareerService._();

  final AppPersistenceService _store = AppPersistenceService();
  // Serialises read-modify-write so overlapping events cannot lose updates.
  Future<void> _queue = Future.value();

  /// Widget tests run each case in its own fake-async zone; a chain from a finished zone never resumes.
  @visibleForTesting
  void resetQueue() => _queue = Future.value();

  /// Main copy, else the known-good backup, else an empty profile flagged [CareerProfile.corrupt].
  Future<CareerProfile> load() async {
    try {
      final raw = await _store.getCareerJson();
      final p = CareerProfile.fromJson(raw);
      if (!p.corrupt) return p;
      final bakRaw = await _store.getCareerBak();
      if (bakRaw != null && bakRaw.isNotEmpty) {
        final bak = CareerProfile.fromJson(bakRaw);
        if (!bak.corrupt) return bak..recovered = true;
      }
      if (await _store.getCareerQuarantine() == null && raw != null) await _store.setCareerQuarantine(raw);
      return p;
    } catch (_) {
      return CareerProfile()..corrupt = true;
    }
  }

  /// Call once the reset/recovery notice has been shown: only now may an empty profile replace the unreadable one.
  Future<void> acknowledgeCorrupt() => _edit<void>((p) {}, force: true);

  Future<T> _edit<T>(T Function(CareerProfile p) fn, {bool force = false}) {
    final c = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        final p = await load();
        final r = fn(p);
        // An unreadable profile stays untouched until the player has been told (see acknowledgeCorrupt).
        if (!p.corrupt || force) {
          final j = p.toJson();
          await _store.setCareerJson(j);
          await _store.setCareerBak(j);
        }
        c.complete(r);
      } catch (e) {
        debugPrint('Career update failed: $e');
        c.completeError(e);
      }
    });
    return c.future;
  }

  Map<String, int> _g(CareerProfile p, String id) =>
      p.games.putIfAbsent(id, () => {'started': 0, 'completed': 0, 'won': 0, 'seconds': 0});

  Future<void> gameStarted(String id, {DateTime? now}) => _edit((p) {
        _g(p, id)['started'] = _g(p, id)['started']! + 1;
        final today = _day(now ?? DateTime.now());
        if (p.lastDay != today) {
          final prev = DateTime.tryParse(p.lastDay);
          final t = DateTime.parse(today);
          // Calendar-day gap (UTC-normalised so DST cannot make 23h/25h days).
          final gap = prev == null ? 99 : DateTime.utc(t.year, t.month, t.day).difference(DateTime.utc(prev.year, prev.month, prev.day)).inDays;
          p.streak = gap == 1 ? p.streak + 1 : 1;
          p.lastDay = today;
          if (p.streak > p.bestStreak) p.bestStreak = p.streak;
        }
      });

  /// Adds foreground play time (an abandoned game just calls this).
  Future<void> addTime(String id, int seconds) =>
      _edit((p) => _g(p, id)['seconds'] = _g(p, id)['seconds']! + seconds);

  /// Records a finished game; returns achievements unlocked by it (each only once).
  Future<List<Achievement>> gameEnded(String id,
      {required bool won, required int seconds, bool undoAvailable = false, bool usedUndo = false, bool hard = false, DateTime? now}) =>
      _edit((p) {
        final g = _g(p, id);
        g['completed'] = g['completed']! + 1;
        g['seconds'] = g['seconds']! + seconds;
        if (won) {
          g['won'] = g['won']! + 1;
          if (undoAvailable && !usedUndo) p.noUndoWin = true;
          if (hard) p.hardWin = true;
        }
        final fresh = kAchievements.where((a) => !p.unlocked.containsKey(a.id) && a.test(p)).toList();
        for (final a in fresh) {
          p.unlocked[a.id] = _day(now ?? DateTime.now());
        }
        return fresh;
      });
}
