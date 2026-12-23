import 'package:material_ui/material_ui.dart';
import '../models/game_metadata.dart';
import '../services/game_registry.dart';
import 'game_pause.dart';
import 'rules_text_games.dart';

/// Active rules of a running game in plain words, built from the same
/// [ConfigOption]s the setup screen offered plus a few per-game sentences.
/// Games without a sentence below fall back to the option lines alone.
List<String> activeRules(String gameId, Map<String, dynamic> config) {
  final game = GameRegistry.games.where((g) => g.id == gameId).firstOrNull;
  if (game == null) return const [];
  return [
    for (final o in game.configOptions)
      if (config[o.key] != null) '${o.label}: ${_valueText(o, config[o.key] as Object)}',
    ..._sentences(gameId, config),
  ];
}

String _valueText(ConfigOption o, Object v) {
  if (o is SwitchConfigOption) return v == true ? 'On' : 'Off';
  if (o is DropdownConfigOption) {
    for (final item in o.items) {
      final iv = item.value;
      if (iv == v || (iv is Enum && iv.name == v.toString())) {
        final c = item.child;
        if (c is Text && c.data != null) return c.data!;
      }
    }
  }
  if (o is SliderConfigOption && v is num) {
    final d = v.toDouble();
    return o.labelFormatter?.call(d) ??
        (o.divisions != null ? d.round().toString() : d.toStringAsFixed(2));
  }
  return v.toString();
}

// Only active rules get a sentence, so a hidden rule never appears.
List<String> _sentences(String id, Map<String, dynamic> c) {
  switch (id) {
    case 'territory':
      return [
        'Claim cells next to your territory and land exactly on ${c['targetArea']}; going over busts you.',
        if (c['maxMoves'] != null) 'You have ${c['maxMoves']} moves.',
        if (c['traps'] == 'low' || c['traps'] == 'high')
          'Some cells are hidden traps that subtract from your total.',
        if (c['rival'] == true) 'A rival claims cells too, and you cannot take theirs.',
      ];
    case 'sumgrid':
      return [
        c['gameMode'] == 'timed'
            ? 'Make each target sum from adjacent numbers before the 60 second clock runs out.'
            : 'Clear 10 target sums in as few moves as you can.',
      ];
    case 'collapse':
      return [
        'Reach ${c['targetScore']} points in ${c['moves']} moves by clearing groups of ${c['minMatchCount']} or more.',
      ];
    case 'wordsearch':
      return [
        'Find ${c['wordCount']} hidden words in the ${c['gridSize']} by ${c['gridSize']} grid.',
        if (c['moveMode'] == 'challenge') 'The clock is running; wrong guesses cost 10 seconds.',
      ];
  }
  return moreSentences(id, c);
}

/// Collapsed "Rules" app-bar button; opens a sheet listing [activeRules]. Null if none.
Widget? rulesChip(BuildContext context, String? gameId, Map<String, dynamic>? config) {
  if (gameId == null || config == null) return null;
  final lines = activeRules(gameId, config);
  if (lines.isEmpty) return null;
  return Semantics(
    label: '${lines.length} active rules',
    child: IconButton(
      icon: const Icon(Icons.rule),
      tooltip: 'Rules',
      onPressed: () async {
        GamePause.paused.value = true; // like Settings: hold timers while reading
        try {
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                          header: true,
                          child: const Text('Active rules',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                      const SizedBox(height: 8),
                      for (final l in lines)
                        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(l)),
                    ],
                  ),
                ),
              ),
            ),
          );
        } finally {
          GamePause.paused.value = false;
        }
      },
    ),
  );
}
