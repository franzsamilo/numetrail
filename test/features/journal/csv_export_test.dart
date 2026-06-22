import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:numetrail/core/types/attempt_log.dart';
import 'package:numetrail/core/types/skill_tag.dart';
import 'package:numetrail/features/journal/csv_export.dart';

/// Splits CSV on any line ending the `csv` package emits (default `\r\n`).
List<String> _lines(String csv) =>
    csv.replaceAll('\r\n', '\n').trim().split('\n');

AttemptLog _log({
  int levelId = 1,
  String problemId = 'p1',
  SkillTag skill = SkillTag.setsUnion,
  bool correct = true,
  int timeMs = 1234,
  int rankAtTime = 2,
  int timestamp = 1700000000000,
}) {
  return AttemptLog(
    levelId: levelId,
    problemId: problemId,
    skill: skill,
    correct: correct,
    timeMs: timeMs,
    rankAtTime: rankAtTime,
    timestamp: timestamp,
  );
}

void main() {
  group('CsvExport.buildCsv', () {
    test('emits the canonical header even for empty input', () {
      final csv = CsvExport.buildCsv(const <AttemptLog>[]);
      final lines = _lines(csv);
      expect(lines, hasLength(1));
      expect(lines.first, CsvExport.columns.join(','));
    });

    test('header column order matches the documented contract', () {
      // Pinning the column order — the research workflow depends on it.
      expect(CsvExport.columns, <String>[
        'playerName',
        'levelId',
        'problemId',
        'skill',
        'correct',
        'timeMs',
        'rankAtTime',
        'timestamp',
      ]);
    });

    test('one row per attempt with values in column order', () {
      final csv = CsvExport.buildCsv(<AttemptLog>[_log()], playerName: 'Ana');
      final lines = _lines(csv);
      expect(lines, hasLength(2));
      expect(
        lines[1],
        'Ana,1,p1,sets.union,true,1234,2,1700000000000',
      );
    });

    test('null playerName serialises as an empty leading field', () {
      final csv = CsvExport.buildCsv(<AttemptLog>[_log()]);
      final row = _lines(csv)[1];
      expect(row.startsWith(','), isTrue);
      expect(row.split(',').first, isEmpty);
    });

    test('multiple attempts preserve input order', () {
      final csv = CsvExport.buildCsv(<AttemptLog>[
        _log(problemId: 'a', skill: SkillTag.setsUnion),
        _log(problemId: 'b', skill: SkillTag.algebraEvaluate, correct: false),
        _log(problemId: 'c', skill: SkillTag.measurementArea),
      ]);
      final rows = _lines(csv).skip(1).toList();
      expect(rows, hasLength(3));
      expect(rows[0], contains(',a,sets.union,'));
      expect(rows[1], contains(',b,algebra.evaluate,'));
      expect(rows[2], contains(',c,measurement.area,'));
    });

    test('correct boolean serialises as true / false', () {
      final csv = CsvExport.buildCsv(<AttemptLog>[
        _log(problemId: 'yes', correct: true),
        _log(problemId: 'no', correct: false),
      ]);
      final rows = _lines(csv).skip(1).toList();
      // Field index 4 (0=playerName, 1=levelId, 2=problemId, 3=skill, 4=correct)
      expect(rows[0].split(',')[4], 'true');
      expect(rows[1].split(',')[4], 'false');
    });
  });

  group('CsvExport.writeCsvTo', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('numetrail-csv-');
    });

    tearDown(() async {
      if (tempDir.existsSync()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('creates a file inside the supplied directory', () async {
      final path = await CsvExport.writeCsvTo(
        dir: tempDir,
        stats: <AttemptLog>[_log()],
        playerName: 'Ana',
      );
      expect(File(path).existsSync(), isTrue);
      expect(path.startsWith(tempDir.path), isTrue);
    });

    test('filename is timestamped and ends in .csv', () async {
      final path = await CsvExport.writeCsvTo(
        dir: tempDir,
        stats: const <AttemptLog>[],
      );
      final name = path.split(Platform.pathSeparator).last;
      expect(name, startsWith('numetrail_stats_'));
      expect(name, endsWith('.csv'));
    });

    test('written content matches buildCsv exactly', () async {
      final logs = <AttemptLog>[
        _log(problemId: 'a'),
        _log(problemId: 'b', skill: SkillTag.opsAdd, correct: false),
      ];
      final path = await CsvExport.writeCsvTo(
        dir: tempDir,
        stats: logs,
        playerName: 'Ana',
      );
      final onDisk = await File(path).readAsString();
      expect(onDisk, CsvExport.buildCsv(logs, playerName: 'Ana'));
    });

    test('written file includes the canonical header', () async {
      final path = await CsvExport.writeCsvTo(
        dir: tempDir,
        stats: const <AttemptLog>[],
      );
      final firstLine =
          (await File(path).readAsString()).split(RegExp(r'\r?\n')).first;
      expect(firstLine, CsvExport.columns.join(','));
    });
  });
}
