import 'package:material_ui/material_ui.dart';
import '../services/career_service.dart';
import '../services/game_registry.dart';

/// Settings > Career: local play stats and achievements. Nothing here leaves the device.
class CareerScreen extends StatefulWidget {
  const CareerScreen({super.key});

  @override
  State<CareerScreen> createState() => _CareerScreenState();
}

class _CareerScreenState extends State<CareerScreen> {
  CareerProfile? _profile;

  @override
  void initState() {
    super.initState();
    CareerService.instance.load().then((p) {
      if (p.corrupt || p.recovered) CareerService.instance.acknowledgeCorrupt();
      if (mounted) setState(() => _profile = p);
    });
  }

  String _gameName(String? id) {
    if (id == null) return 'None yet';
    for (final g in GameRegistry.games) {
      if (g.id == id) return g.title;
    }
    return id;
  }

  String _time(int s) => s >= 3600 ? '${s ~/ 3600} h ${(s % 3600) ~/ 60} min' : '${s ~/ 60} min';

  Widget _card(ThemeData theme, String title, IconData icon, List<Widget> children) => Card(
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold, color: theme.colorScheme.primary, letterSpacing: 0.5)),
              ),
            ]),
          ),
          ...children,
        ]),
      );

  // Row, not ListTile: a long label plus value must wrap instead of overflowing at 1.5x text.
  Widget _stat(String label, String value) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(children: [
            Expanded(child: Text(label)),
            const SizedBox(width: 12),
            Flexible(child: Text(value, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold))),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = _profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Career'), elevation: 0),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16).copyWith(bottom: 16 + MediaQuery.paddingOf(context).bottom),
              children: [
                if (p.corrupt)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      'Your saved career data could not be read, so it was reset. New games will be tracked from now on.',
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                if (p.recovered)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Text('Your career data was restored from its backup.'),
                  ),
                _card(theme, 'Stats', Icons.bar_chart, [
                  _stat('Games started', '${p.started}'),
                  _stat('Games completed', '${p.completed}'),
                  _stat('Games won', '${p.wins}'),
                  _stat('Play time', _time(p.seconds)),
                  _stat('Best daily streak', '${p.bestStreak} ${p.bestStreak == 1 ? 'day' : 'days'}'),
                  _stat('Favourite game', _gameName(p.favourite)),
                ]),
                _card(theme, 'Achievements (${p.unlocked.length}/${kAchievements.length})', Icons.emoji_events_outlined, [
                  for (final a in kAchievements)
                    ListTile(
                      minTileHeight: 48,
                      leading: Icon(
                        p.unlocked.containsKey(a.id) ? Icons.check_circle : Icons.lock_outline,
                        color: p.unlocked.containsKey(a.id) ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                      ),
                      title: Text(a.title),
                      subtitle: Text('${a.description}\n${p.unlocked.containsKey(a.id) ? 'Unlocked ${p.unlocked[a.id]}' : 'Locked'}'),
                    ),
                ]),
              ],
            ),
    );
  }
}
