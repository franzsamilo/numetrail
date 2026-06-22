// Trail Run level catalog.
//
// Run level ids are the maze sibling id + 100, so they drop into the same
// `levelsCompleted: List<int>` and `AttemptLog.levelId: int` without a schema
// change: A&S Easy/Medium/Hard = 111/112/113, M&D = 121/122/123. The 110–129
// band is reserved for runs; everything below is the maze (and the bonus Sets
// level 1).

/// Problems served per run.
const int kSprintLength = 10;

/// The six runs, ordered A&S then M&D, Easy→Hard.
const List<int> kSprintLevelIds = <int>[111, 112, 113, 121, 122, 123];

/// True for the run id band (110–129). Maze ids (11–23) and the bonus Sets
/// level (1) return false.
bool isSprintLevel(int id) => id >= 110 && id < 130;

/// `'as'` for the 110s, `'md'` for the 120s.
String sprintGroup(int id) => ((id ~/ 10) % 10) == 2 ? 'md' : 'as';

/// Difficulty tier 1..3 — the ones digit of the run id.
int sprintDifficulty(int id) => id % 10;

/// The maze level this run mirrors (run id − 100). Lets the run reuse the
/// maze sibling's level name.
int mazeSiblingOf(int runId) => runId - 100;

/// Problem skill tags a group's run draws from.
List<String> sprintSkillFilter(String group) => group == 'md'
    ? const <String>['ops.multiply', 'ops.divide']
    : const <String>['ops.add', 'ops.subtract'];

const Map<String, List<String>> _names = <String, List<String>>{
  'as': <String>['Sunny Steps', 'River Rapids', 'Cloud Climb'],
  'md': <String>['Forest Trail', 'Cave Crystals', 'Mountain Peak'],
};

/// Display name for a run — reuses the maze sibling's level name so a kid sees
/// one consistent level name across both games.
String sprintLevelName(int id) {
  final names = _names[sprintGroup(id)]!;
  final idx = (sprintDifficulty(id) - 1).clamp(0, names.length - 1);
  return names[idx];
}

/// Difficulty the picker should prefer for problem [index] (0-based) of a run
/// whose [tier] is 1..3. Warm-ups start easy and ramp up to the tier, so even a
/// Hard run opens gently. Never decreases across the run.
int sprintDifficultyForPosition(int index, int tier) {
  if (tier <= 1) return 1;
  if (tier == 2) return index < 3 ? 1 : 2;
  // tier == 3: first third easy, middle medium, last third hard.
  if (index < 3) return 1;
  if (index < 7) return 2;
  return 3;
}
