import 'dart:io';

import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/types/attempt_log.dart';

/// Converts the player's [AttemptLog] history into research-friendly CSV and
/// pushes it through the system share sheet.
///
/// The pure conversion lives in [buildCsv] so it can be unit-tested without
/// touching the filesystem or the share plugin.
class CsvExport {
  CsvExport._();

  /// One row per attempt. Columns are stable — Antique National School's
  /// research team consumes this in spreadsheets.
  static const List<String> columns = <String>[
    'playerName',
    'levelId',
    'problemId',
    'skill',
    'correct',
    'timeMs',
    'rankAtTime',
    'timestamp',
  ];

  /// Pure: convert [stats] into a CSV string. Header row is always written.
  static String buildCsv(
    List<AttemptLog> stats, {
    String? playerName,
  }) {
    final rows = <List<dynamic>>[columns];
    for (final s in stats) {
      rows.add(<dynamic>[
        playerName ?? '',
        s.levelId,
        s.problemId,
        s.skill.tag,
        s.correct,
        s.timeMs,
        s.rankAtTime,
        s.timestamp,
      ]);
    }
    return const ListToCsvConverter().convert(rows);
  }

  /// Writes [stats] as a timestamped CSV inside [dir] and returns the full
  /// path. Pure-ish — touches the filesystem but not path_provider or the
  /// share plugin, so tests can hand it a [Directory.systemTemp.createTemp].
  static Future<String> writeCsvTo({
    required Directory dir,
    required List<AttemptLog> stats,
    String? playerName,
  }) async {
    final csv = buildCsv(stats, playerName: playerName);
    final name = 'numetrail_stats_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File('${dir.path}${Platform.pathSeparator}$name');
    await file.writeAsString(csv);
    return file.path;
  }

  /// Writes [stats] to a timestamped file in the app documents directory and
  /// opens the system share sheet pointing at it. Returns the file path so
  /// the caller can show a confirmation.
  ///
  /// Throws on filesystem or plugin error.
  static Future<String> writeAndShare({
    required List<AttemptLog> stats,
    String? playerName,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final path = await writeCsvTo(
      dir: dir,
      stats: stats,
      playerName: playerName,
    );
    final name = path.split(Platform.pathSeparator).last;
    await Share.shareXFiles(
      <XFile>[XFile(path, mimeType: 'text/csv', name: name)],
      subject: 'Numetrail stats export',
    );
    return path;
  }
}
