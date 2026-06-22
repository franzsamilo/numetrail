import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../core/types/echo.dart';
import '../core/types/player_state.dart';

class PlayerNotifier extends Notifier<PlayerState> {
  late Box<String> _box;

  @override
  PlayerState build() {
    _box = Hive.box<String>('player');
    final raw = _box.get('state');
    if (raw == null) return PlayerState.initial();
    try {
      return PlayerState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e, st) {
      debugPrint('[PlayerNotifier] corrupt state — resetting. $e\n$st');
      return PlayerState.initial();
    }
  }

  // ---------------------------------------------------------------------------
  // Public mutations — all synchronous, all call _persist().
  // ---------------------------------------------------------------------------

  void setName(String name) {
    state = state.copyWith(name: name);
    _persist();
  }

  void addGlyph(String glyph) {
    if (state.glyphsCollected.contains(glyph)) return;
    state = state.copyWith(
      glyphsCollected: [...state.glyphsCollected, glyph],
    );
    _persist();
  }

  void markLevelComplete(int levelId) {
    if (state.levelsCompleted.contains(levelId)) return;
    state = state.copyWith(
      levelsCompleted: [...state.levelsCompleted, levelId],
    );
    _persist();
  }

  /// Records the result of a Trail Run. When [completed] (the run reached its
  /// final problem), marks the run level done and keeps the *fastest* finish
  /// time in [PlayerState.bestSprintMs]. A bailed-out run ([completed] false)
  /// is a no-op — partial runs never set a best time or completion. Idempotent
  /// on the completed-levels list.
  void recordSprintResult(int runId, int timeMs, {required bool completed}) {
    if (!completed) return;
    final key = runId.toString();
    final prevBest = state.bestSprintMs[key];
    final newBest = (prevBest == null || timeMs < prevBest) ? timeMs : prevBest;
    final levels = state.levelsCompleted.contains(runId)
        ? state.levelsCompleted
        : <int>[...state.levelsCompleted, runId];
    state = state.copyWith(
      levelsCompleted: levels,
      bestSprintMs: <String, int>{...state.bestSprintMs, key: newBest},
    );
    _persist();
  }

  void recordPreTestScore(int score) {
    state = state.copyWith(preTestScore: score);
    _persist();
  }

  void recordPostTestScore(int score) {
    state = state.copyWith(postTestScore: score);
    _persist();
  }

  void addEcho(Echo echo) {
    state = state.copyWith(echoes: [...state.echoes, echo]);
    _persist();
  }

  /// Records that the player has finished the video lesson for [levelId].
  /// Idempotent — calling twice with the same id is a no-op.
  void markLessonWatched(int levelId) {
    if (state.lessonsWatched.contains(levelId)) return;
    state = state.copyWith(
      lessonsWatched: [...state.lessonsWatched, levelId],
    );
    _persist();
  }

  /// Records that the player watched the group video lesson for [groupId]
  /// (`'as'` or `'md'`). Idempotent.
  void markGroupLessonWatched(String groupId) {
    if (state.groupsLessonsWatched.contains(groupId)) return;
    state = state.copyWith(
      groupsLessonsWatched: [...state.groupsLessonsWatched, groupId],
    );
    _persist();
  }

  /// Persisted music playback toggle. The AudioService is updated separately
  /// by the caller — this notifier only owns the persisted bit.
  void setAudioMusic(bool on) {
    if (state.audioMusic == on) return;
    state = state.copyWith(audioMusic: on);
    _persist();
  }

  /// Persisted SFX playback toggle.
  void setAudioSfx(bool on) {
    if (state.audioSfx == on) return;
    state = state.copyWith(audioSfx: on);
    _persist();
  }

  /// Replaces the [Echo] with matching [problemId] with one where
  /// `reviewed = true`.  No-op when no match exists.
  void markEchoReviewed(String problemId) {
    final idx = state.echoes.indexWhere((e) => e.problemId == problemId);
    if (idx == -1) return;

    final updated = List<Echo>.from(state.echoes);
    final old = updated[idx];
    updated[idx] = Echo(
      problemId: old.problemId,
      attemptedAt: old.attemptedAt,
      wrongAnswer: old.wrongAnswer,
      reviewed: true,
    );
    state = state.copyWith(echoes: updated);
    _persist();
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  void _persist() {
    _box.put('state', jsonEncode(state.toJson())).catchError(
      (Object e, StackTrace st) {
        debugPrint('[PlayerNotifier] persist failed: $e\n$st');
      },
    );
  }
}

final playerProvider =
    NotifierProvider<PlayerNotifier, PlayerState>(PlayerNotifier.new);
