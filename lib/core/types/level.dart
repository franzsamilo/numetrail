/// Logical canvas dimensions used to lay out a maze. The renderer scales
/// the maze (BoxFit.contain) to whatever widget area it has on screen.
class MazeCanvas {
  final double width;
  final double height;

  const MazeCanvas({required this.width, required this.height});

  factory MazeCanvas.fromJson(Map<String, dynamic> json) => MazeCanvas(
        width: (json['width'] as num).toDouble(),
        height: (json['height'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {'width': width, 'height': height};

  static const defaultCanvas = MazeCanvas(width: 900, height: 700);
}

/// Trap offset — relative (dx, dy) added to a room's (x, y) to compute the
/// "wrong-path" dead-end position. Numi briefly walks here on a wrong answer
/// before the game-over overlay appears.
class TrapOffset {
  final double dx;
  final double dy;

  const TrapOffset({required this.dx, required this.dy});

  factory TrapOffset.fromJson(Map<String, dynamic> json) => TrapOffset(
        dx: (json['dx'] as num).toDouble(),
        dy: (json['dy'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {'dx': dx, 'dy': dy};
}

class Room {
  final String id;
  final double x;
  final double y;
  final bool isStart;
  final bool isExit;
  final List<String> exits;

  /// The exit id that leads to the next checkpoint on the correct path. When
  /// null, defaults to `exits.first` (back-compat with older levels).
  final String? correctExit;

  /// Short dead-end stub off this room. Drawn as a corridor with a visible
  /// end-cap; walking into it triggers game-over with no problem (the
  /// "no-quiz dead end"). Retained for backward compatibility — current
  /// levels migrated their trap stubs into [decoy2] so every junction has
  /// three problem-bearing doors.
  final TrapOffset? trap;

  /// Decoy corridor — drawn identically to the correct corridor's stub so
  /// the player can't tell them apart by sight; opens the same kind of
  /// problem popup. Answering correctly here doesn't end the run — Numi
  /// walks to the dead-end and back, losing time. Answering incorrectly is
  /// sudden death.
  final TrapOffset? decoy;

  /// Alternate exit corridor off this room. Like [decoy] it opens a problem
  /// popup on approach, BUT a correct answer here actually advances Numi
  /// to the next room — it's a real second exit, not a dead-end. With both
  /// the implicit primary exit (via [correctExit]) and [altExit] set, a
  /// junction has two real ways forward, each gated by its own problem, so
  /// the player gets to pick which problem to solve.
  final TrapOffset? altExit;

  /// Room the [altExit] door leads to. When null the altExit door simply
  /// advances along the main chain (legacy behavior). When set, the alt
  /// door branches Numi into a separate sub-chain — typically one that
  /// converges at, or terminates in, a *second* exit. This is the data
  /// hook the maze graph uses to support two real ways to win.
  final String? altExitRoom;

  const Room({
    required this.id,
    required this.x,
    required this.y,
    this.isStart = false,
    this.isExit = false,
    required this.exits,
    this.correctExit,
    this.trap,
    this.decoy,
    this.altExit,
    this.altExitRoom,
  });

  /// The next room id on the correct path (or null if this is the exit).
  String? resolveCorrectExit() {
    if (isExit) return null;
    if (correctExit != null) return correctExit;
    if (exits.isEmpty) return null;
    return exits.first;
  }

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      isStart: json['isStart'] as bool? ?? false,
      isExit: json['isExit'] as bool? ?? false,
      exits: (json['exits'] as List<dynamic>).map((e) => e as String).toList(),
      correctExit: json['correctExit'] as String?,
      trap: json['trap'] is Map<String, dynamic>
          ? TrapOffset.fromJson(json['trap'] as Map<String, dynamic>)
          : null,
      decoy: json['decoy'] is Map<String, dynamic>
          ? TrapOffset.fromJson(json['decoy'] as Map<String, dynamic>)
          : null,
      altExit: json['altExit'] is Map<String, dynamic>
          ? TrapOffset.fromJson(json['altExit'] as Map<String, dynamic>)
          : null,
      altExitRoom: json['altExitRoom'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'x': x,
      'y': y,
      'isStart': isStart,
      'isExit': isExit,
      'exits': exits,
      if (correctExit != null) 'correctExit': correctExit,
      if (trap != null) 'trap': trap!.toJson(),
      if (decoy != null) 'decoy': decoy!.toJson(),
      if (altExit != null) 'altExit': altExit!.toJson(),
      if (altExitRoom != null) 'altExitRoom': altExitRoom,
    };
  }
}

class Level {
  final int id;
  final String name;
  final String topic;
  final String glyph;
  final String problemPool;
  final List<Room> rooms;
  final MazeCanvas canvas;

  /// Optional scope for the problem picker. When set, only problems whose
  /// `skill.tag` is in this list are eligible. Used by the new A&S / M&D
  /// group sub-levels which share a pool with the legacy level but want a
  /// narrower band.
  final List<String>? skillFilter;

  /// Restrict the picker to a single difficulty band. Both required when
  /// either is set; null = no band.
  final int? difficultyMin;
  final int? difficultyMax;

  /// Restrict the picker to problem ids starting with this prefix. Useful
  /// for the new integer-arithmetic sub-pools (`ops-add-erunt`, `mul-erunt`,
  /// `div-erunt`).
  final String? idPrefix;

  /// Membership in a learning group, e.g. `'as'` (Add & Subtract) or `'md'`
  /// (Multiply & Divide). Drives the group lesson gate.
  final String? groupId;

  const Level({
    required this.id,
    required this.name,
    required this.topic,
    required this.glyph,
    required this.problemPool,
    required this.rooms,
    this.canvas = MazeCanvas.defaultCanvas,
    this.skillFilter,
    this.difficultyMin,
    this.difficultyMax,
    this.idPrefix,
    this.groupId,
  });

  /// Convenience: the rooms before the exit room. These are the checkpoints
  /// where the player is asked a problem.
  List<Room> get checkpoints =>
      rooms.where((r) => !r.isExit).toList(growable: false);

  /// Compute the `(min, max)` band for `pickNextProblem`, or null if no band
  /// is configured.
  (int, int)? get difficultyBand {
    if (difficultyMin == null || difficultyMax == null) return null;
    return (difficultyMin!, difficultyMax!);
  }

  factory Level.fromJson(Map<String, dynamic> json) {
    return Level(
      id: json['id'] as int,
      name: json['name'] as String,
      topic: json['topic'] as String,
      glyph: json['glyph'] as String,
      problemPool: json['problemPool'] as String,
      rooms: (json['rooms'] as List<dynamic>)
          .map((r) => Room.fromJson(r as Map<String, dynamic>))
          .toList(),
      canvas: json['canvas'] is Map<String, dynamic>
          ? MazeCanvas.fromJson(json['canvas'] as Map<String, dynamic>)
          : MazeCanvas.defaultCanvas,
      skillFilter: (json['skillFilter'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
      difficultyMin: json['difficultyMin'] as int?,
      difficultyMax: json['difficultyMax'] as int?,
      idPrefix: json['idPrefix'] as String?,
      groupId: json['groupId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'topic': topic,
      'glyph': glyph,
      'problemPool': problemPool,
      'canvas': canvas.toJson(),
      'rooms': rooms.map((r) => r.toJson()).toList(),
      if (skillFilter != null) 'skillFilter': skillFilter,
      if (difficultyMin != null) 'difficultyMin': difficultyMin,
      if (difficultyMax != null) 'difficultyMax': difficultyMax,
      if (idPrefix != null) 'idPrefix': idPrefix,
      if (groupId != null) 'groupId': groupId,
    };
  }
}
