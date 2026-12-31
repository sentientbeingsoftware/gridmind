import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gridmind/screens/career_screen.dart';
import 'package:gridmind/services/app_persistence_service.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final p = AppPersistenceService();
  setUp(() {
    AppPersistenceService.takeResetNotice();
    AppPersistenceService.takeRecoveredNotice();
  });

  test('saves keep a .bak of config and palette', () async {
    SharedPreferences.setMockInitialValues({});
    await p.setLastConfig('simon', {'gridSize': 4});
    await p.setCustomPalette([const Color(0xFFFF0000)]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('last_config_simon.bak'), prefs.getString('last_config_simon'));
    expect(prefs.getString('custom_palette_colors.bak'), prefs.getString('custom_palette_colors'));
  });

  test('config: corrupt main + good bak restores and notes info', () async {
    SharedPreferences.setMockInitialValues({'last_config_simon': '{bad', 'last_config_simon.bak': '{"gridSize":4}'});
    expect(await p.getLastConfig('simon'), {'gridSize': 4});
    expect(AppPersistenceService.takeRecoveredNotice(), isTrue);
    expect(AppPersistenceService.takeResetNotice(), isFalse);
    expect((await SharedPreferences.getInstance()).getString('last_config_simon'), '{"gridSize":4}');
    await p.getLastConfig('simon');
    expect(AppPersistenceService.takeRecoveredNotice(), isFalse);
  });

  test('config: both corrupt notes loss once and resets', () async {
    SharedPreferences.setMockInitialValues({'last_config_simon': '{bad', 'last_config_simon.bak': '{worse'});
    expect(await p.getLastConfig('simon'), isNull);
    expect(AppPersistenceService.takeResetNotice(), isTrue);
    expect(AppPersistenceService.takeRecoveredNotice(), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('last_config_simon'), isFalse);
    expect(prefs.containsKey('last_config_simon.bak'), isFalse);
    await p.getLastConfig('simon');
    expect(AppPersistenceService.takeResetNotice(), isFalse);
  });

  test('palette: corrupt main + good bak restores and notes info', () async {
    SharedPreferences.setMockInitialValues({'custom_palette_colors': 'zzz', 'custom_palette_colors.bak': 'ffff0000'});
    expect(await p.getCustomPalette(), [const Color(0xFFFF0000)]);
    expect(AppPersistenceService.takeRecoveredNotice(), isTrue);
    expect(AppPersistenceService.takeResetNotice(), isFalse);
  });

  test('palette: both corrupt notes loss once and resets', () async {
    SharedPreferences.setMockInitialValues({'custom_palette_colors': 'zzz', 'custom_palette_colors.bak': 'yyy'});
    expect(await p.getCustomPalette(), isEmpty);
    expect(AppPersistenceService.takeResetNotice(), isTrue);
    expect(AppPersistenceService.takeRecoveredNotice(), isFalse);
    expect((await SharedPreferences.getInstance()).containsKey('custom_palette_colors'), isFalse);
  });

  testWidgets('Career shows an info (not an error) when restored from .bak, once', (t) async {
    SharedPreferences.setMockInitialValues({'career_profile': '{broken', 'career_profile_bak': CareerProfile().toJson()});
    CareerService.instance.resetQueue();
    await t.pumpWidget(const MaterialApp(home: CareerScreen()));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
    await t.pump();
    expect(find.text('Your career data was restored from its backup.'), findsOneWidget);
    expect(find.textContaining('could not be read'), findsNothing);
    await t.runAsync(() async => expect((await CareerService.instance.load()).recovered, isFalse));
  });
}
