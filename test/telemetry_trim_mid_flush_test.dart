import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gridmind/services/telemetry_service.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the POST open until [status] completes.
class _GatedClient extends http.BaseClient {
  final status = Completer<int>();
  final started = Completer<void>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    started.complete();
    return http.StreamedResponse(Stream.value(utf8.encode('{}')), await status.future);
  }
}

Future<List<String>> _ids() async =>
    [for (final e in await TelemetryService().getQueue()) e['gameId'] as String];

Future<void> _run(int status, void Function(List<String>) check) async {
  SharedPreferences.setMockInitialValues({
    'telemetry_enabled': true,
    'telemetry_queue': [
      for (var i = 0; i < 199; i++) json.encode({'gameId': 'old$i'}),
    ],
  });
  final client = _GatedClient();
  TelemetryService.httpClient = client;
  final service = TelemetryService();
  final flush = service.flushPending();
  await client.started.future;
  // 5 more while the 199 are in flight: 204 > cap 200, so the oldest 4 are trimmed.
  for (var i = 0; i < 5; i++) {
    await service.logGameSession(
        gameId: 'new$i',
        startTime: DateTime.now(),
        durationSeconds: 1,
        status: 'victory',
        config: {});
  }
  client.status.complete(status);
  await flush;
  check(await _ids());
}

void main() {
  test('successful flush keeps the newest events after a mid-flush trim', () async {
    await _run(201, (ids) => expect(ids, [for (var i = 0; i < 5; i++) 'new$i']));
  });

  test('failed flush keeps everything that survived the trim', () async {
    await _run(500, (ids) {
      expect(ids.length, 200);
      expect(ids.first, 'old4');
      expect(ids.last, 'new4');
    });
  });
}
