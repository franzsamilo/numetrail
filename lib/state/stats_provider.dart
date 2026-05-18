import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../core/types/attempt_log.dart';

class StatsNotifier extends Notifier<List<AttemptLog>> {
  late Box<String> _box;

  @override
  List<AttemptLog> build() {
    _box = Hive.box<String>('stats');
    // Each Hive entry is one serialised AttemptLog. Corrupt entries are
    // skipped individually so a single bad record cannot wipe the whole log.
    final result = <AttemptLog>[];
    for (final raw in _box.values) {
      try {
        result.add(
          AttemptLog.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        );
      } catch (e, st) {
        debugPrint('[StatsNotifier] skipping corrupt entry: $e\n$st');
      }
    }
    return result;
  }

  /// Appends one log entry.  O(1) Hive write — does NOT re-serialise the
  /// whole list.
  void append(AttemptLog log) {
    state = [...state, log];
    _box.add(jsonEncode(log.toJson())).catchError(
      (Object e, StackTrace st) {
        debugPrint('[StatsNotifier] append persist failed: $e\n$st');
        return -1; // satisfy Future<int> contract
      },
    );
  }

  /// Clears all logs.  Intended for research wipe / test environments only.
  void clearAll() {
    state = [];
    // deleteAll is synchronous against the in-memory Hive store; the returned
    // Future covers the flush to disk only.
    _box.deleteAll(_box.keys).catchError(
      (Object e, StackTrace st) {
        debugPrint('[StatsNotifier] clearAll failed: $e\n$st');
      },
    );
  }
}

final statsProvider =
    NotifierProvider<StatsNotifier, List<AttemptLog>>(StatsNotifier.new);
