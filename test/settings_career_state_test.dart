import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/screens/career_screen.dart';
import 'package:gridmind/screens/settings_screen.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Settings shows the reset notice once for a corrupt custom palette', (t) async {
    SharedPreferences.setMockInitialValues({'custom_palette_colors': 'zz,not-hex'});
    await t.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await t.pumpAndSettle();
    const msg = 'Saved settings could not be read and were reset';
    expect(find.text(msg), findsOneWidget);
    // Palette key was removed, so a second visit has nothing to report.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await t.pumpAndSettle();
    expect(find.text(msg), findsNothing);
  });

  testWidgets('Career achievement rows say Unlocked/Locked in text and semantics', (t) async {
    final seed = CareerProfile()..unlocked['first_win'] = '2026-12-19';
    SharedPreferences.setMockInitialValues({'career_profile': seed.toJson()});
    final handle = t.ensureSemantics();
    await t.pumpWidget(const MaterialApp(home: CareerScreen()));
    await t.pumpAndSettle();
    expect(find.textContaining('Unlocked 2026-12-19'), findsOneWidget);
    expect(find.textContaining('Locked'), findsWidgets);
    final tile = find.ancestor(of: find.textContaining('Unlocked 2026-12-19'), matching: find.byType(ListTile)).first;
    expect(t.getSemantics(tile).label, contains('Unlocked 2026-12-19'));
    final locked = find.ancestor(of: find.textContaining('Locked').first, matching: find.byType(ListTile)).first;
    expect(t.getSemantics(locked).label, contains('Locked'));
    handle.dispose();
  });
}
