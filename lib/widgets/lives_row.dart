import 'package:material_ui/material_ui.dart';

/// "Lives: N" with a heart icon (emoji skewed the WCAG contrast sample).
class LivesRow extends StatelessWidget {
  const LivesRow(this.lives, {super.key});
  final int lives;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontWeight: FontWeight.bold, fontSize: 16);
    return Semantics(
      label: 'Lives: $lives',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text('Lives: $lives', style: style),
        const SizedBox(width: 4),
        const Icon(Icons.favorite, color: Colors.redAccent, size: 18),
      ]),
    );
  }
}
