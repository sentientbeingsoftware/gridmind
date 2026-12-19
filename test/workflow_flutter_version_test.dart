import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Set<String> _versions(String file) => RegExp(r"flutter-version:\s*'([^']+)'")
    .allMatches(File('.github/workflows/$file').readAsStringSync())
    .map((m) => m.group(1)!)
    .toSet();

void main() {
  test('golden.yml pins the same Flutter version as ci_cd.yml', () {
    final ci = _versions('ci_cd.yml');
    final golden = _versions('golden.yml');
    expect(ci, hasLength(1), reason: 'ci_cd.yml must pin exactly one version');
    expect(golden, ci);
  });
}
