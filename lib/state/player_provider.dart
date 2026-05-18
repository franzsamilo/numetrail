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

  /// Replaces the [Echo] with matching [problemId] with one where
  /// `reviewed = true`.  No-op when no match exists.
  void markEchoReviewed(String problemId) {
    final idx =
        state.echoes.indexWhere((e) => e.problemId == problemId);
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
