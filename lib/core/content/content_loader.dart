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

  // Registered assets — extend these lists as new levels and problem pools
  // ship. Listing them explicitly avoids trying to load files that don't yet
  // exist, which `rootBundle.loadString` reports as a FlutterError (the test
  // harness picks that up as a failure even when the call site catches it).
  // ERUNT-aligned content for the cohort study: level 2 (mixed easy four-ops),
  // level 3 (multiplication focus), level 4 (division focus). Level 1 (sets)
  // is the secondary Grade 7 MELC track. `erunt_test` is the 15-question
  // standardized pool used for both pre- and post-test screens.
  // Legacy levels (1 = sets bonus, 2/3/4 = original ERUNT focus chapters) +
  // new group/difficulty levels:
  //   11/12/13 — Add & Subtract: Easy / Medium / Hard ("Sunny Steps",
  //              "River Rapids", "Cloud Climb")
  //   21/22/23 — Multiply & Divide: Easy / Medium / Hard ("Forest Trail",
  //              "Cave Crystals", "Mountain Peak")
  static const List<int> _levelIds = [1, 2, 3, 4, 11, 12, 13, 21, 22, 23];
  static const List<String> _poolNames = [
    'sets_grade7',
    'basic_ops_grade7',
    'multiplication_grade7',
    'division_grade7',
    'erunt_test',
  ];

  /// Loads any not-yet-loaded levels and problem pools.
  ///
  /// Idempotency is driven by the populated maps, not a memoized future.
  /// (Memoizing the future leaked a pending future across test zones — a
  /// later test's `await` on it would never resolve.)
  Future<void> load() async {
    for (final id in _levelIds) {
      if (_levels.containsKey(id)) continue;
      final path = 'assets/content/levels/level_$id.json';
      try {
        final raw = await rootBundle.loadString(path);
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final level = Level.fromJson(json);
        _levels[level.id] = level;
      } catch (e) {
        // Surface the failure so a malformed level JSON shows up in
        // `flutter logs` instead of silently rendering an empty maze.
        debugPrint('ContentLoader: failed to load $path: $e');
      }
    }

    for (final poolName in _poolNames) {
      if (_pools.containsKey(poolName)) continue;
      final path = 'assets/content/problems/$poolName.json';
      try {
        final raw = await rootBundle.loadString(path);
        final list = jsonDecode(raw) as List<dynamic>;
        _pools[poolName] = list
            .map((e) => Problem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        // Surface the failure so a malformed problem JSON shows up in
        // `flutter logs` instead of silently shipping a pool of zero.
        debugPrint('ContentLoader: failed to load $path: $e');
      }
    }

    if (kDebugMode) {
      _validate();
    }
  }

  Level? level(int id) => _levels[id];

  List<Problem> problemPool(String poolName) => _pools[poolName] ?? [];

  /// All currently loaded pool names. Used by the Reflection Chamber to
  /// look up an echo's problem without knowing which pool it came from.
  Iterable<String> get poolNames => _pools.keys;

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

      // Each junction must have three distinguishable corridor directions
      // — otherwise two stubs render on top of each other and the player
      // only "sees" one path where there should be two. This caught the
      // level-4 r2/r3 bug where altExit pointed the same way as correct.
      final roomsById = <String, Room>{
        for (final r in level.rooms) r.id: r,
      };
      for (var i = 0; i < level.rooms.length; i++) {
        final room = level.rooms[i];
        if (room.isExit) continue;
        Room? next = roomsById[room.correctExit];
        if (next == null) {
          if (i + 1 >= level.rooms.length) continue;
          next = level.rooms[i + 1];
        }
        final correct = _correctStubDir(room, next, i);
        final alt = room.altExit == null
            ? null
            : Offset(room.altExit!.dx, room.altExit!.dy);
        final decoy =
            room.decoy == null ? null : Offset(room.decoy!.dx, room.decoy!.dy);
        if (alt != null) {
          assert(
            !_sameDirection(correct, alt),
            'Level ${level.id}: Room "${room.id}" altExit points the same '
            'way as the correct stub — the two corridors will overlap '
            'and the player will only see one forward path.',
          );
        }
        if (decoy != null) {
          assert(
            !_sameDirection(correct, decoy),
            'Level ${level.id}: Room "${room.id}" decoy points the same '
            'way as the correct stub — the two corridors will overlap.',
          );
        }
        if (alt != null && decoy != null) {
          assert(
            !_sameDirection(alt, decoy),
            'Level ${level.id}: Room "${room.id}" altExit and decoy '
            'point the same way — the two stubs will overlap.',
          );
        }
      }
    }
  }

  /// Unit vector for the correct stub leaving `room` toward `next` —
  /// mirrors the elbow-choice logic in MazePainter (longest axis first)
  /// so the validator matches what actually gets drawn. `corridorIdx`
  /// is no longer consulted — the rule is purely per-edge geometry now.
  Offset _correctStubDir(Room room, Room next, int corridorIdx) {
    if (room.x == next.x) {
      final s = (next.y - room.y).sign;
      return Offset(0, s.toDouble());
    }
    if (room.y == next.y) {
      final s = (next.x - room.x).sign;
      return Offset(s.toDouble(), 0);
    }
    final dx = next.x - room.x;
    final dy = next.y - room.y;
    if (dx.abs() >= dy.abs()) {
      return Offset(dx.sign.toDouble(), 0);
    }
    return Offset(0, dy.sign.toDouble());
  }

  bool _sameDirection(Offset a, Offset b) {
    final am = a.distance;
    final bm = b.distance;
    if (am < 1e-6 || bm < 1e-6) return false;
    final dot = (a.dx * b.dx + a.dy * b.dy) / (am * bm);
    // > 0.95 ≈ within ~18° of identical heading. Catches "both go DOWN"
    // and "both go DOWN-ish" without flagging deliberately distinct
    // diagonals.
    return dot > 0.95;
  }
}
