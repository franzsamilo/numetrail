/// Lesson video metadata keyed by **group** ('as' = Add & Subtract, 'md' =
/// Multiply & Divide) — the new IA from the kid-friendly overhaul.
///
/// Each group's video unlocks all its sub-levels. A null entry means the
/// recording isn't ready yet; the router bypasses the gate for that group
/// so the player isn't forced through a placeholder.
///
/// Per-level helpers (`lessonVideoFor`, `lessonTitleFor`, `lessonRequiredFor`)
/// translate a level id into its group and dispatch — keeps existing per-level
/// callers compiling without change.
const Map<String, String?> kGroupLessons = <String, String?>{
  // Single explainer (https://youtu.be/bM5xvxerFL8) now covers all four
  // operations, so both groups point at it. Replaced the earlier A&S-only
  // placeholder (O6bRgxVRoZ4) and fills the previously-null M&D slot — the
  // M&D lesson gate (levels 21/22/23) is now active.
  'as': 'bM5xvxerFL8',
  'md': 'bM5xvxerFL8',
};

const Map<String, String> kGroupLessonTitles = <String, String>{
  'as': 'Add and subtract',
  'md': 'Multiply and divide',
};

String? lessonVideoForGroup(String group) => kGroupLessons[group];
String lessonTitleForGroup(String group) =>
    kGroupLessonTitles[group] ?? 'Math lesson';

/// True iff this group has a registered, non-null video. When false the
/// router skips the lesson gate.
bool lessonRequiredForGroup(String group) {
  final v = kGroupLessons[group];
  return v != null && v.isNotEmpty;
}

// ---------------------------------------------------------------------------
// Per-level back-compat — translates a level id into a group.
// ---------------------------------------------------------------------------

/// Maps a level id to its group. New A&S levels are 11/12/13, M&D are
/// 21/22/23. Older levels (1/2/3/4) have no group (return empty string).
String groupForLevelId(int levelId) {
  if (levelId >= 10 && levelId < 20) return 'as';
  if (levelId >= 20 && levelId < 30) return 'md';
  // Trail Run levels mirror the maze ids + 100 (111–113 A&S, 121–123 M&D), so
  // they share the same group — and therefore the same lesson gate.
  if (levelId >= 110 && levelId < 120) return 'as';
  if (levelId >= 120 && levelId < 130) return 'md';
  return '';
}

String? lessonVideoFor(int levelId) =>
    lessonVideoForGroup(groupForLevelId(levelId));

String lessonTitleFor(int levelId) =>
    lessonTitleForGroup(groupForLevelId(levelId));

/// True if this level requires a group-level lesson watch. Legacy levels
/// (1–4) have no group, so the gate is bypassed for them.
bool lessonRequiredFor(int levelId) {
  final group = groupForLevelId(levelId);
  if (group.isEmpty) return false;
  return lessonRequiredForGroup(group);
}
