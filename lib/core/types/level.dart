class Room {
  final String id;
  final double x;
  final double y;
  final bool isStart;
  final bool isExit;
  final List<String> exits;

  const Room({
    required this.id,
    required this.x,
    required this.y,
    this.isStart = false,
    this.isExit = false,
    required this.exits,
  });

  factory Room.fromJson(Map<String, dynamic> json) {
    return Room(
      id: json['id'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      isStart: json['isStart'] as bool? ?? false,
      isExit: json['isExit'] as bool? ?? false,
      exits: (json['exits'] as List<dynamic>).map((e) => e as String).toList(),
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

  const Level({
    required this.id,
    required this.name,
    required this.topic,
    required this.glyph,
    required this.problemPool,
    required this.rooms,
  });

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
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'topic': topic,
      'glyph': glyph,
      'problemPool': problemPool,
      'rooms': rooms.map((r) => r.toJson()).toList(),
    };
  }
}
