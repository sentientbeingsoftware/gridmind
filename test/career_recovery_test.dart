import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/services/career_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final svc = CareerService.instance;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('normal saves update the backup', () async {
    await svc.gameStarted('simon');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('career_profile_bak'), prefs.getString('career_profile'));
    await svc.gameEnded('simon', won: true, seconds: 5);
    expect(prefs.getString('career_profile_bak'), prefs.getString('career_profile'));
  });

  test('corrupt main + good bak loads the bak and keeps saving', () async {
    await svc.gameStarted('simon');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('career_profile', '{broken');
    final p = await svc.load();
    expect(p.corrupt, isFalse);
    expect(p.started, 1);
    await svc.gameStarted('simon');
    expect((await svc.load()).started, 2);
  });

  test('corrupt both: notice flagged, game start keeps the quarantine copy, ack then resets', () async {
    SharedPreferences.setMockInitialValues({'career_profile': '{broken', 'career_profile_bak': 'also bad'});
    expect((await svc.load()).corrupt, isTrue);
    await svc.gameStarted('simon');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('career_profile'), '{broken');
    expect(prefs.getString('career_profile_quarantine'), '{broken');
    expect((await svc.load()).corrupt, isTrue);
    await svc.acknowledgeCorrupt();
    expect((await svc.load()).corrupt, isFalse);
    expect(prefs.getString('career_profile_quarantine'), '{broken');
    await svc.gameStarted('simon');
    expect((await svc.load()).started, 1);
  });

  test('frozen v1 fixture still loads', () async {
    SharedPreferences.setMockInitialValues({'career_profile': File('test/fixtures/career_v1.json').readAsStringSync()});
    expect((await svc.load()).corrupt, isFalse);
  });
}
