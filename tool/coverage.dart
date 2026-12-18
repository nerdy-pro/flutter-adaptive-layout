import 'dart:io';

final _generated = RegExp(r'\.(g|gen|gr|freezed|mocks|generated)\.dart$');

bool _isLibrarySource(Directory root, String path) =>
    path.startsWith('lib/') &&
    path.endsWith('.dart') &&
    !path.contains('/../') &&
    !path.contains('/generated/') &&
    !_generated.hasMatch(path) &&
    !File('${root.path}/$path')
        .readAsLinesSync()
        .contains('// GENERATED CODE - DO NOT MODIFY BY HAND');

// Keep complete Flutter LCOV records so exclusions also remove their totals.
Iterable<List<String>> _records(File input) sync* {
  var record = <String>[];
  for (final line in input.readAsLinesSync()) {
    if (line.isEmpty || line.startsWith('TN:')) continue;
    // SF must be the first line and cannot start another unfinished record.
    if (line.startsWith('SF:') != record.isEmpty) {
      throw FormatException('Expected one SF entry per LCOV record', line);
    }
    record.add(line);
    if (line == 'end_of_record') {
      yield record;
      record = [];
    }
  }
  if (record.isNotEmpty) {
    throw FormatException('Incomplete LCOV record', record.first);
  }
}

String _score(int hits, int lines) =>
    '$hits/$lines (${(100 * hits / lines).toStringAsFixed(1)}%)';

/// Filters the Flutter test run in [root] and returns its Markdown summary.
String writeCoverageReport(Directory root) {
  final directory = '${root.path}/build/coverage';
  final output = File('$directory/lcov.info');
  if (output.existsSync()) output.deleteSync();
  final filtered = StringBuffer();
  final rows = <String>[];
  final data = RegExp(r'^DA:([1-9]\d*),(\d+)$');
  var total = 0;
  var hits = 0;

  for (final record in _records(File('$directory/raw.info'))) {
    final path = record.first.substring(3).replaceAll('\\', '/');
    if (!_isLibrarySource(root, path)) continue;
    var lines = 0;
    final missed = <String>[];
    for (final line in record.where((line) => line.startsWith('DA:'))) {
      final match = data.firstMatch(line);
      if (match == null) throw FormatException('Invalid LCOV line data', line);
      lines++;
      if (match[2] == '0') missed.add(match[1]!);
    }
    final covered = lines - missed.length;
    if (record.any((line) =>
        (line.startsWith('LF:') && line != 'LF:$lines') ||
        (line.startsWith('LH:') && line != 'LH:$covered'))) {
      throw FormatException('Inconsistent line totals for $path');
    }
    if (lines == 0) continue;
    total += lines;
    hits += covered;
    record.first = 'SF:$path';
    filtered.writeln(record.join('\n'));
    final uncovered = missed.isEmpty ? '—' : missed.join(', ');
    rows.add('| `$path` | ${_score(covered, lines)} | $uncovered |');
  }

  if (total == 0) throw StateError('No measurable library lines in LCOV input');
  output.writeAsStringSync(filtered.toString());
  rows.sort();
  return '''## Package line coverage — ${_score(hits, total)}

| Source | Covered | Uncovered lines |
| --- | ---: | --- |
${rows.join('\n')}''';
}

void main() => stdout.writeln(writeCoverageReport(Directory.current));
