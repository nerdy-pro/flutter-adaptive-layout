@TestOn('vm')
library coverage_test;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'coverage.dart';

void main() {
  late Directory root;
  late File raw;
  late File output;
  File file(String path) => File('${root.path}/$path');

  setUp(() {
    root = Directory.systemTemp.createTempSync('adaptive_layout_coverage_');
    addTearDown(() => root.deleteSync(recursive: true));
    raw = file('build/coverage/raw.info')..createSync(recursive: true);
    output = file('build/coverage/lcov.info');
    file('lib/layout.dart').createSync(recursive: true);
  });

  test('only library lines contribute to the summary and LCOV file', () {
    const layout =
        'SF:lib/layout.dart\nDA:2,3\nDA:7,0\nLF:2\nLH:1\nend_of_record\n';
    const other = 'SF:lib/src/size.dart\nDA:1,1\nLF:1\nLH:1\nend_of_record\n';
    file('lib/src/size.dart').createSync(recursive: true);
    const excluded = [
      'example/lib/main.dart',
      'test/layout_test.dart',
      'lib/src/generated/model.dart',
      'lib/model.g.dart',
      'lib/model.freezed.dart',
      'lib/other.dart',
    ];
    for (final path in excluded) {
      file(path).createSync(recursive: true);
    }
    file('lib/other.dart').writeAsStringSync(
      '// GENERATED CODE - DO NOT MODIFY BY HAND\n',
    );
    raw.writeAsStringSync([
      layout,
      for (final path in excluded)
        'SF:$path\nDA:1,1\nLF:1\nLH:1\nend_of_record\n',
      other,
    ].join());

    final summary = writeCoverageReport(root);
    expect(summary, contains('Package line coverage — 2/3 (66.7%)'));
    expect(summary, contains('| `lib/layout.dart` | 1/2 (50.0%) | 7 |'));
    expect(output.readAsStringSync(), layout + other);
  });

  test('empty or truncated coverage cannot leave a stale artifact', () {
    output.writeAsStringSync('previous report');
    expect(() => writeCoverageReport(root), throwsStateError);
    expect(output.existsSync(), isFalse);

    raw.writeAsStringSync('SF:lib/layout.dart\nDA:2,1\n');
    expect(() => writeCoverageReport(root), throwsFormatException);
    expect(output.existsSync(), isFalse);
  });
}
