import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../core/types/attempt_log.dart';

class StatsNotifier extends Notifier<List<AttemptLog>> {
  late Box<String> _box;

  @override
  List<AttemptLog> build() {
    _box = Hive.box<String>('stats');
    final raw = _box.get('log');
    if (raw == null) return [];
    return (jsonDecode(raw) as List<dynamic>)
        .map((e) => AttemptLog.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void append(AttemptLog log) {
    state = [...state, log];
    _persist();
  }

  /// Clears all logs.  Intended for research wipe / test environments only.
  void clearAll() {
    state = [];
    _persist();
  }

  void _persist() {
    _box.put('log', jsonEncode(state.map((l) => l.toJson()).toList()));
  }
}

final statsProvider =
    NotifierProvider<StatsNotifier, List<AttemptLog>>(StatsNotifier.new);
