import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gridmind/screens/career_screen.dart';
import 'package:gridmind/screens/settings_screen.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pump(WidgetTester t, Size size, {double scale = 1.5, ThemeMode mode = ThemeMode.light}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(MaterialApp(
    themeMode: mode,
    theme: ThemeData.light(),
    darkTheme: ThemeData.dark(),
    builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)), child: w!),
    home: const CareerScreen(),
  ));
  await t.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final size in [const Size(360, 640), const Size(1080, 1920)]) {
    for (final mode in ThemeMode.values.where((m) => m != ThemeMode.system)) {
      testWidgets('Career renders at $size $mode, text 1.5, rows >= 48dp', (t) async {
        // Seed storage directly: real async service calls would stall in the widget-test fake-async zone.
        final seed = CareerProfile()
          ..games['simon'] = {'started': 3, 'completed': 2, 'won': 1, 'seconds': 4000}
          ..unlocked['first_win'] = '2026-12-19'
          ..bestStreak = 2;
        SharedPreferences.setMockInitialValues({'career_profile': seed.toJson()});
        await _pump(t, size, mode: mode);
        expect(find.text('Games won'), findsOneWidget);
        expect(find.text('Simon Game'), findsOneWidget); // favourite
        for (final tile in t.widgetList<ListTile>(find.byType(ListTile))) {
          expect(t.getSize(find.byWidget(tile)).height, greaterThanOrEqualTo(48));
        }
        expect(t.getSize(find.ancestor(of: find.text('Games won'), matching: find.byType(ConstrainedBox)).first).height, greaterThanOrEqualTo(48));
        // Lazy list: scroll to the end, where the last achievement lives.
        await t.drag(find.byType(ListView), const Offset(0, -5000));
        await t.pumpAndSettle();
        expect(find.text('Settled In'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('corrupt profile shows a plain message, no crash', (t) async {
    SharedPreferences.setMockInitialValues({'career_profile': '{oops'});
    await _pump(t, const Size(360, 640));
    expect(find.textContaining('could not be read'), findsOneWidget);
  });

  testWidgets('Settings has a Career entry that opens the screen', (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('settings_career')));
    await t.pumpAndSettle();
    expect(find.byType(CareerScreen), findsOneWidget);
  });
}
