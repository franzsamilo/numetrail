import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../types/level.dart';
import '../types/problem.dart';

class ContentLoader {
  ContentLoader._();
  static final ContentLoader instance = ContentLoader._();

  final Map<int, Level> _levels = {};
  final Map<String, List<Problem>> _pools = {};

  Future<void>? _loadFuture;

  static const List<String> _poolNames = [
    'sets_grade7',
    'reals_grade7',
    'algebra_grade7',
    'equations_grade7',
    'measurement_grade7',
  ];

  Future<void> load() {
    return _loadFuture ??= _doLoad();
  }

  Future<void> _doLoad() async {
    // Load levels 1–5, silently skipping any that are missing.
    for (int i = 1; i <= 5; i++) {
      final path = 'assets/content/levels/level_$i.json';
      try {
        final raw = await rootBundle.loadString(path);
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final level = Level.fromJson(json);
        _levels[level.id] = level;
      } catch (_) {
        // Asset missing or malformed — skip quietly.
      }
    }

    // Load problem pools by the five known names, silently skipping missing ones.
    for (final poolName in _poolNames) {
      final path = 'assets/content/problems/$poolName.json';
      try {
        final raw = await rootBundle.loadString(path);
        final list = jsonDecode(raw) as List<dynamic>;
        _pools[poolName] = list
            .map((e) => Problem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        // Asset missing or malformed — skip quietly.
      }
    }

    if (kDebugMode) {
      _validate();
    }
  }

  Level? level(int id) => _levels[id];

  List<Problem> problemPool(String poolName) => _pools[poolName] ?? [];

  void _validate() {
    // Validate all loaded problem pools.
    for (final entry in _pools.entries) {
      for (final problem in entry.value) {
        // Every problem's skill must be a valid SkillTag (fromTag already
        // throws on unknown strings, so if we got here it parsed correctly).
        // Multiple-choice problems must have non-empty choices.
        assert(
          problem.type != 'multiple-choice' ||
              (problem.choices != null && problem.choices!.isNotEmpty),
          'Problem "${problem.id}" is multiple-choice but has no choices.',
        );
      }
    }

    // Validate all loaded levels.
    for (final level in _levels.values) {
      final roomIds = level.rooms.map((r) => r.id).toSet();
      for (final room in level.rooms) {
        for (final exitId in room.exits) {
          assert(
            roomIds.contains(exitId),
            'Level ${level.id}: Room "${room.id}" references unknown exit "$exitId".',
          );
        }
      }
    }
  }
}
