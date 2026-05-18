import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

// ---------------------------------------------------------------------------
// SessionState
// ---------------------------------------------------------------------------

class SessionState {
  final int? levelId;
  final String? currentRoomId;
  final String? currentProblemId;
  final int rank; // 1..5
  final int correctStreak;
  final int wrongStreak;
  final int startedAt; // epoch millis; 0 = not started
  final List<String> traversedRoomIds;

  const SessionState({
    this.levelId,
    this.currentRoomId,
    this.currentProblemId,
    this.rank = 1,
    this.correctStreak = 0,
    this.wrongStreak = 0,
    this.startedAt = 0,
    this.traversedRoomIds = const [],
  });

  factory SessionState.empty() => const SessionState();

  // Sentinel used to distinguish "not passed" from a null value.
  static const Object _absent = Object();

  SessionState copyWith({
    Object? levelId = _absent,
    Object? currentRoomId = _absent,
    Object? currentProblemId = _absent,
    int? rank,
    int? correctStreak,
    int? wrongStreak,
    int? startedAt,
    List<String>? traversedRoomIds,
  }) {
    return SessionState(
      levelId: identical(levelId, _absent)
          ? this.levelId
          : levelId as int?,
      currentRoomId: identical(currentRoomId, _absent)
          ? this.currentRoomId
          : currentRoomId as String?,
      currentProblemId: identical(currentProblemId, _absent)
          ? this.currentProblemId
          : currentProblemId as String?,
      rank: rank ?? this.rank,
      correctStreak: correctStreak ?? this.correctStreak,
      wrongStreak: wrongStreak ?? this.wrongStreak,
      startedAt: startedAt ?? this.startedAt,
      traversedRoomIds: traversedRoomIds ?? this.traversedRoomIds,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'levelId': levelId,
      'currentRoomId': currentRoomId,
      'currentProblemId': currentProblemId,
      'rank': rank,
      'correctStreak': correctStreak,
      'wrongStreak': wrongStreak,
      'startedAt': startedAt,
      'traversedRoomIds': traversedRoomIds,
    };
  }

  factory SessionState.fromJson(Map<String, dynamic> json) {
    return SessionState(
      levelId: json['levelId'] as int?,
      currentRoomId: json['currentRoomId'] as String?,
      currentProblemId: json['currentProblemId'] as String?,
      rank: json['rank'] as int? ?? 1,
      correctStreak: json['correctStreak'] as int? ?? 0,
      wrongStreak: json['wrongStreak'] as int? ?? 0,
      startedAt: json['startedAt'] as int? ?? 0,
      traversedRoomIds:
          ((json['traversedRoomIds'] as List<dynamic>?) ?? const <dynamic>[])
              .map((e) => e as String)
              .toList(),
    );
  }
}

// ---------------------------------------------------------------------------
// SessionNotifier
// ---------------------------------------------------------------------------

class SessionNotifier extends Notifier<SessionState> {
  late Box<String> _box;

  @override
  SessionState build() {
    _box = Hive.box<String>('session');
    final raw = _box.get('state');
    if (raw == null) return SessionState.empty();
    try {
      return SessionState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, st) {
      debugPrint('[SessionNotifier] corrupt state — resetting. $e\n$st');
      return SessionState.empty();
    }
  }

  // ---------------------------------------------------------------------------
  // Public mutations
  // ---------------------------------------------------------------------------

  void startLevel(int levelId, String startRoomId) {
    state = SessionState(
      levelId: levelId,
      currentRoomId: startRoomId,
      rank: 1,
      correctStreak: 0,
      wrongStreak: 0,
      startedAt: DateTime.now().millisecondsSinceEpoch,
      traversedRoomIds: [startRoomId],
    );
    _persist();
  }

  /// Updates the active problem and resets the wrong-streak counter.
  void setCurrentProblem(String problemId) {
    state = state.copyWith(
      currentProblemId: problemId,
      wrongStreak: 0,
    );
    _persist();
  }

  /// A correct answer:
  /// - increments [correctStreak]
  /// - raises [rank] by 1 every 2 consecutive corrects (cap 5)
  /// - resets [wrongStreak]
  void recordCorrect() {
    final newStreak = state.correctStreak + 1;
    final newRank =
        (newStreak % 2 == 0 && newStreak > 0 && state.rank < 5)
            ? state.rank + 1
            : state.rank;
    state = state.copyWith(
      correctStreak: newStreak,
      rank: newRank,
      wrongStreak: 0,
    );
    _persist();
  }

  /// A wrong answer:
  /// - increments [wrongStreak]
  /// - drops [rank] by 1 (floor 1)
  /// - resets [correctStreak]
  void recordWrong() {
    state = state.copyWith(
      wrongStreak: state.wrongStreak + 1,
      rank: state.rank > 1 ? state.rank - 1 : 1,
      correctStreak: 0,
    );
    _persist();
  }

  /// Move into a room.  Appends to [traversedRoomIds] only if this room is
  /// not already the last entry (avoids double-appending on state reload).
  void enterRoom(String roomId) {
    final trail = state.traversedRoomIds;
    final newTrail =
        (trail.isNotEmpty && trail.last == roomId) ? trail : [...trail, roomId];
    state = state.copyWith(
      currentRoomId: roomId,
      traversedRoomIds: newTrail,
    );
    _persist();
  }

  /// Resets session to empty (call on level complete or abandon).
  void clear() {
    state = SessionState.empty();
    _persist();
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  void _persist() {
    _box.put('state', jsonEncode(state.toJson())).catchError(
      (Object e, StackTrace st) {
        debugPrint('[SessionNotifier] persist failed: $e\n$st');
      },
    );
  }
}

final sessionProvider =
    NotifierProvider<SessionNotifier, SessionState>(SessionNotifier.new);
