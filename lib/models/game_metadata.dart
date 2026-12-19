import 'package:material_ui/material_ui.dart';

/// Base class representing a configuration option for a game
abstract class ConfigOption<T> {
  final String key;
  final String label;
  final T defaultValue;

  ConfigOption({
    required this.key,
    required this.label,
    required this.defaultValue,
  });

  Widget buildControl(BuildContext context, T currentValue, ValueChanged<T> onChanged);

  /// Converts a value restored from JSON back to this option's type.
  /// Returns [defaultValue] if the stored value is unusable.
  dynamic decode(dynamic stored) => stored is T ? stored : defaultValue;
}

/// A slider configuration control for numeric range inputs
class SliderConfigOption extends ConfigOption<double> {
  final double min;
  final double max;
  final int? divisions;
  final String Function(double)? labelFormatter;

  /// Optional upper limit that depends on the other settings (e.g. words that fit
  /// the grid). The slider and [GameMetadata.resolveConfig] both honour it.
  final double Function(Map<String, dynamic> config)? maxFor;

  SliderConfigOption({
    required super.key,
    required super.label,
    required super.defaultValue,
    required this.min,
    required this.max,
    this.divisions,
    this.labelFormatter,
    this.maxFor,
  });

  /// The same slider with its top end lowered to [newMax] (one step per whole number).
  SliderConfigOption withMax(double newMax) => SliderConfigOption(
        key: key,
        label: label,
        defaultValue: defaultValue,
        min: min,
        max: newMax,
        divisions: divisions == null ? null : (newMax - min).round().clamp(1, 1000),
        labelFormatter: labelFormatter,
      );

  @override
  Widget buildControl(BuildContext context, double currentValue, ValueChanged<double> onChanged) {
    final displayVal = labelFormatter != null 
        ? labelFormatter!(currentValue)
        : (divisions != null ? currentValue.round().toString() : currentValue.toStringAsFixed(2));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label: $displayVal', style: const TextStyle(fontWeight: FontWeight.bold)),
          Slider(
            value: currentValue,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

/// A simple toggle switch control for boolean inputs
class SwitchConfigOption extends ConfigOption<bool> {
  SwitchConfigOption({
    required super.key,
    required super.label,
    required super.defaultValue,
  });

  @override
  Widget buildControl(BuildContext context, bool currentValue, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      value: currentValue,
      onChanged: onChanged,
    );
  }
}

/// A dropdown selector control for picking from a list of options
class DropdownConfigOption<T> extends ConfigOption<T> {
  final List<DropdownMenuItem<T>> items;

  DropdownConfigOption({
    required super.key,
    required super.label,
    required super.defaultValue,
    required this.items,
  });

  /// Enums are persisted by name; map the stored name back to the item value.
  @override
  dynamic decode(dynamic stored) {
    for (final item in items) {
      final v = item.value;
      if (v == stored || (v is Enum && stored is String && v.name == stored)) return v;
    }
    return defaultValue;
  }

  @override
  Widget buildControl(BuildContext context, T currentValue, ValueChanged<T> onChanged) {
    // Label above a full-width dropdown so long labels never get squeezed
    // into a one-character column.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          DropdownButton<T>(
            isExpanded: true,
            value: currentValue,
            items: items,
            onChanged: (val) {
              if (val != null) onChanged(val);
            },
          ),
        ],
      ),
    );
  }
}

/// Model carrying full game classification details and dynamic screen builders
class GameMetadata {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final String category;
  final List<ConfigOption> configOptions;
  final Widget Function(BuildContext context, Map<String, dynamic> config) gameBuilder;
  final bool lowerIsBetter;
  final String Function(int score, Map<String, dynamic> config)? scoreFormatter;

  /// Optional step-by-step walkthrough. When empty, [walkthroughSteps] falls
  /// back to a single page containing [description].
  final List<String> walkthrough;

  /// Keyboard controls (PC / hardware keyboard). Always shown as the last
  /// walkthrough step so phone players discover it too. Null = no keys.
  final String? keyboardHint;

  List<String> get walkthroughSteps => [
        ...(walkthrough.isNotEmpty ? walkthrough : [description]),
        if (keyboardHint != null) 'Keyboard: $keyboardHint',
      ];

  /// Saved setup values merged over defaults, decoded to their real types.
  /// This is the exact config used for score keys, so setup, game and
  /// settings screens must all build it through here.
  Map<String, dynamic> resolveConfig(Map<String, dynamic>? saved) {
    final config = {
      for (final o in configOptions)
        o.key: saved?[o.key] == null ? o.defaultValue : o.decode(saved![o.key]),
    };
    for (final o in configOptions) {
      if (o is SliderConfigOption && o.maxFor != null) {
        final cap = o.maxFor!(config).clamp(o.min, o.max);
        if ((config[o.key] as double) > cap) config[o.key] = cap;
      }
    }
    return config;
  }

  /// Keys that make a game harder when raised, in the order they are tried.
  /// Dropdown items are listed easy -> hard, so "next item" is harder.
  static const _harderKeys = ['gridSize', 'numberOfSquares', 'colorCount', 'difficulty', 'speed'];

  /// [current] (a running game's config) with ONE setting raised a step, or null at the maximum.
  Map<String, dynamic>? harderConfig(Map<String, dynamic> current) {
    // Games pass ints; resolveConfig expects the slider's doubles.
    final base = resolveConfig({
      for (final e in current.entries) e.key: e.value is num ? (e.value as num).toDouble() : e.value,
    });
    for (final key in _harderKeys) {
      for (final o in configOptions.where((o) => o.key == key)) {
        dynamic next;
        if (o is SliderConfigOption) {
          final step = o.divisions == null ? 1.0 : (o.max - o.min) / o.divisions!;
          next = (base[key] as double) + step;
          if (next > o.max + 1e-9) continue;
        } else if (o is DropdownConfigOption) {
          final i = o.items.indexWhere((it) => it.value == base[key]);
          if (i < 0 || i + 1 >= o.items.length) continue;
          next = o.items[i + 1].value;
        } else {
          continue;
        }
        final raised = resolveConfig({...base, key: next});
        if (raised[key] != base[key]) return raised;
      }
    }
    return null;
  }

  GameMetadata({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.category,
    required this.configOptions,
    required this.gameBuilder,
    this.lowerIsBetter = false,
    this.scoreFormatter,
    this.walkthrough = const [],
    this.keyboardHint,
  });
}
