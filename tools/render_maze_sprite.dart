// One-shot tool: regenerates the per-level world sprites used by
// `_LevelWorldSprite` on the play screen. Each level gets a sprite
// themed to match its content (meadow, river, cliffs, dense forest,
// crystals, mountain summit).
//
// Run with:
//
//   flutter test tools/render_maze_sprite.dart
//
// Produces in `assets/sprites/`:
//   maze_world.png            (generic fallback — meadow at 800×700)
//   level_1_world.png         (Sundered Sets — meadow with stone runes)
//   level_2_world.png         (Counting Hall — meadow basic-ops maze)
//   level_3_world.png         (Number Bridge — sunny mul maze)
//   level_4_world.png         (Cipher's Vault — forest div maze)
//   level_11_world.png        (Sunny Steps — flowery meadow)
//   level_12_world.png        (River Rapids — meadow with corner stream)
//   level_13_world.png        (Cloud Climb — meadow + cloud puffs)
//   level_21_world.png        (Forest Trail — dense forest)
//   level_22_world.png        (Cave Crystals — rocky + crystals)
//   level_23_world.png        (Mountain Peak — mountain summit)
//
// The sprite is **level-aware**: it reads each level's room layout,
// computes the corridor envelope (rooms + altExit/decoy stubs), and
// refuses to place trees, mushrooms, or rocks inside the envelope's
// buffer zone. That stops the maze paths from cutting through props
// — the visual disconnect that made the earlier sprites look awkward.
//
// "State variants" are handled by `MazePainter` drawing flags / sparkles
// on top — the sprite is the static stage; the painter is the live state
// overlay.

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// Storybook Adventure palette (mirrors lib/design/colors.dart).
const Color _meadow = Color(0xFF8FCB6F);
const Color _meadowDeep = Color(0xFF5FA34C);
const Color _pond = Color(0xFF6BB7D6);
const Color _pondDeep = Color(0xFF2E7A99);
const Color _trunk = Color(0xFF8A6A3F);
const Color _mushCap = Color(0xFFE0612D);
const Color _petal = Color(0xFFF0B23A);
const Color _cream = Color(0xFFFFF6E0);
const Color _ink = Color(0xFF2B1F14);
const Color _rock = Color(0xFF8E8479);
const Color _rockDeep = Color(0xFF5E564D);
const Color _crystal = Color(0xFF7CC7E0);
const Color _crystalDeep = Color(0xFF3994B5);
const Color _snow = Color(0xFFF5F1E4);

/// Target PNG width in pixels. The per-sprite render resolution is derived
/// to hold roughly this width regardless of canvas size, so spreading a
/// maze (a bigger canvas) doesn't balloon the APK. A 1100-wide canvas
/// renders at ~2.0x; a 1.5x-spread 1650-wide canvas at ~1.33x. Flat cartoon
/// art tolerates the lower density well.
const double _targetSpriteWidthPx = 4400.0;

/// How much larger the sprite is than the maze's logical canvas, in each
/// dimension. The maze coordinate space lives in the central
/// `1 / _spriteOversize` portion of the PNG; the surrounding frame is
/// pure biome decoration so the camera never reveals an edge no matter
/// where Numi walks. 2.0 means the sprite is twice as wide and twice as
/// tall as the maze canvas, with the maze area centered.
const double _spriteOversize = 2.0;

/// Half-width (in canvas-logical units) of the corridor buffer. Any
/// decoration whose center falls within this many units of a corridor
/// segment is rejected and re-rolled. The baked corridor is ~21 units
/// wide on each side; this buffer adds enough slack to keep most prop
/// silhouettes off the path while still letting biome decoration sit
/// *along* the trail rather than far away from it. Tighter than before
/// — at walking zoom the player needs to see grass + flowers + trees
/// *next to* the path, not just on the far perimeter.
const double _corridorBuffer = 32;

enum _Theme {
  /// Generic meadow used by the level-1 sets bonus + as the fallback.
  meadow,

  /// Sunny meadow — extra flowers, very few trees.
  sunny,

  /// River — meadow ground with a winding stream along the bottom-right
  /// corner, lily pads on the far side.
  river,

  /// Cloud climb — meadow with cloud puffs at the top.
  cloud,

  /// Dense forest — many trees, lots of canopy.
  forest,

  /// Rocky + crystals — meadow replaced by rock tones, crystals scattered.
  cave,

  /// Mountain summit — snow caps + jagged silhouettes.
  mountain,
}

const Map<int, _Theme> _levelThemes = <int, _Theme>{
  1: _Theme.meadow,
  2: _Theme.meadow,
  3: _Theme.sunny,
  4: _Theme.forest,
  11: _Theme.sunny,
  12: _Theme.river,
  13: _Theme.cloud,
  21: _Theme.forest,
  22: _Theme.cave,
  23: _Theme.mountain,
};

Future<void> main() async {
  test('regenerate Numetrail per-level world sprites', () async {
    final root = _projectRoot();
    final outDir = Directory('${root.path}/assets/sprites')
      ..createSync(recursive: true);

    // Generic fallback — meadow with no corridor mask. Sized to the
    // default 800×700 canvas so it can stand in for any level whose
    // dedicated sprite is missing.
    final fallback = await _renderSprite(
      theme: _Theme.meadow,
      canvasW: 800,
      canvasH: 700,
      corridors: const _Corridors.empty(),
      level: null,
    );
    File('${outDir.path}/maze_world.png').writeAsBytesSync(fallback);

    for (final entry in _levelThemes.entries) {
      final levelId = entry.key;
      final theme = entry.value;
      final levelData = _loadLevel(root, levelId);
      final corridors = _Corridors.fromLevel(levelData);
      final bytes = await _renderSprite(
        theme: theme,
        canvasW: levelData.canvasW,
        canvasH: levelData.canvasH,
        corridors: corridors,
        level: levelData,
      );
      File('${outDir.path}/level_${levelId}_world.png')
          .writeAsBytesSync(bytes);
    }

    expect(fallback.lengthInBytes, greaterThan(2048));
  });
}

Directory _projectRoot() {
  var dir = Directory.current;
  for (var i = 0; i < 6; i++) {
    if (File('${dir.path}/pubspec.yaml').existsSync()) return dir;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  throw StateError(
      'Could not find project root from ${Directory.current.path}');
}

// ---------------------------------------------------------------------------
// Level data + corridor envelope
// ---------------------------------------------------------------------------

class _LevelData {
  _LevelData({
    required this.canvasW,
    required this.canvasH,
    required this.rooms,
  });

  final double canvasW;
  final double canvasH;
  final List<_RoomData> rooms;
}

class _RoomData {
  _RoomData({
    required this.id,
    required this.x,
    required this.y,
    this.isStart = false,
    this.isExit = false,
    this.correctExitId,
    this.altExitRoomId,
    this.altDx,
    this.altDy,
    this.decoyDx,
    this.decoyDy,
  });

  final String id;
  final double x;
  final double y;
  final bool isStart;
  final bool isExit;
  final String? correctExitId;
  final String? altExitRoomId;
  final double? altDx;
  final double? altDy;
  final double? decoyDx;
  final double? decoyDy;
}

_LevelData _loadLevel(Directory root, int levelId) {
  final file = File('${root.path}/assets/content/levels/level_$levelId.json');
  final raw = file.readAsStringSync();
  final json = jsonDecode(raw) as Map<String, dynamic>;
  final canvas = json['canvas'] as Map<String, dynamic>?;
  final canvasW =
      canvas == null ? 900.0 : (canvas['width'] as num).toDouble();
  final canvasH =
      canvas == null ? 700.0 : (canvas['height'] as num).toDouble();
  final rooms = (json['rooms'] as List<dynamic>).map((r) {
    final m = r as Map<String, dynamic>;
    final alt = m['altExit'] as Map<String, dynamic>?;
    final decoy = m['decoy'] as Map<String, dynamic>?;
    return _RoomData(
      id: m['id'] as String,
      x: (m['x'] as num).toDouble(),
      y: (m['y'] as num).toDouble(),
      isStart: m['isStart'] as bool? ?? false,
      isExit: m['isExit'] as bool? ?? false,
      correctExitId: m['correctExit'] as String?,
      altExitRoomId: m['altExitRoom'] as String?,
      altDx: alt == null ? null : (alt['dx'] as num).toDouble(),
      altDy: alt == null ? null : (alt['dy'] as num).toDouble(),
      decoyDx: decoy == null ? null : (decoy['dx'] as num).toDouble(),
      decoyDy: decoy == null ? null : (decoy['dy'] as num).toDouble(),
    );
  }).toList();
  return _LevelData(canvasW: canvasW, canvasH: canvasH, rooms: rooms);
}

_RoomData? _findRoom(_LevelData level, String? id) {
  if (id == null) return null;
  for (final r in level.rooms) {
    if (r.id == id) return r;
  }
  return null;
}

/// Resolve the next room on the correct path from [from], using the room
/// graph. Falls back to the next index in JSON order when no explicit ID
/// is set (legacy levels).
_RoomData? _correctNext(_LevelData level, _RoomData from, int idx) {
  final byId = _findRoom(level, from.correctExitId);
  if (byId != null) return byId;
  if (idx + 1 < level.rooms.length) {
    final candidate = level.rooms[idx + 1];
    if (!from.isExit) return candidate;
  }
  return null;
}

/// Pre-computed corridor segments and room centers for a level. Used to
/// reject decoration placements that would overlap the maze paths.
class _Corridors {
  const _Corridors({
    required this.segments,
    required this.roomCenters,
  });

  const _Corridors.empty()
      : segments = const <(Offset, Offset)>[],
        roomCenters = const <Offset>[];

  factory _Corridors.fromLevel(_LevelData level) {
    final centers = <Offset>[];
    for (final r in level.rooms) {
      centers.add(Offset(r.x, r.y));
    }
    final segments = <(Offset, Offset)>[];

    void connect(Offset a, Offset b, bool horizontalFirst) {
      if (a.dx == b.dx || a.dy == b.dy) {
        segments.add((a, b));
        return;
      }
      final elbow = horizontalFirst ? Offset(b.dx, a.dy) : Offset(a.dx, b.dy);
      segments.add((a, elbow));
      segments.add((elbow, b));
    }

    // Walk every correct-exit and altExitRoom edge in the room graph.
    // Mirrors MazePainter's orthogonal Manhattan elbow rule (longest axis
    // first) so corridors bend along the dominant direction instead of
    // alternating per-room. Levels with no explicit `correctExit` fall
    // back to next-in-JSON-order to preserve legacy linear chains.
    for (var i = 0; i < level.rooms.length; i++) {
      final from = level.rooms[i];
      if (from.isExit) continue;
      final a = Offset(from.x, from.y);

      final correct = _correctNext(level, from, i);
      if (correct != null) {
        final b = Offset(correct.x, correct.y);
        connect(a, b, _horizontalFirstFor(b.dx - a.dx, b.dy - a.dy));
      }

      final alt = _findRoom(level, from.altExitRoomId);
      if (alt != null) {
        final b = Offset(alt.x, alt.y);
        connect(a, b, _horizontalFirstFor(b.dx - a.dx, b.dy - a.dy));
      }
    }

    // Per-room altExit and decoy stubs — these are short corridors that
    // emanate from the room center along the given (dx, dy). The painter
    // draws them with the same tan width, so decorations need to stay
    // clear of them too.
    for (final r in level.rooms) {
      final c = Offset(r.x, r.y);
      if (r.altDx != null && r.altDy != null) {
        segments.add((c, c.translate(r.altDx!, r.altDy!)));
      }
      if (r.decoyDx != null && r.decoyDy != null) {
        segments.add((c, c.translate(r.decoyDx!, r.decoyDy!)));
      }
    }

    return _Corridors(segments: segments, roomCenters: centers);
  }

  final List<(Offset, Offset)> segments;
  final List<Offset> roomCenters;

  /// True if `p` is within `buffer` units of any corridor segment OR
  /// within `clearingR` of any room center. Used to reject decoration
  /// positions that would overlap the maze.
  bool isInsideMaze(
    Offset p, {
    required double buffer,
    required double clearingR,
  }) {
    for (final c in roomCenters) {
      if ((p - c).distance < clearingR) return true;
    }
    for (final (a, b) in segments) {
      if (_distanceToSegment(p, a, b) < buffer) return true;
    }
    return false;
  }

  /// Translate every segment and room center by (dx, dy). Used when
  /// rendering the maze content at the CENTER of an oversized sprite so
  /// the buffer logic still protects the maze region.
  _Corridors shifted(double dx, double dy) {
    return _Corridors(
      segments: <(Offset, Offset)>[
        for (final s in segments) (s.$1.translate(dx, dy), s.$2.translate(dx, dy)),
      ],
      roomCenters: <Offset>[
        for (final c in roomCenters) c.translate(dx, dy),
      ],
    );
  }
}

double _distanceToSegment(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final lenSq = ab.dx * ab.dx + ab.dy * ab.dy;
  if (lenSq == 0) return (p - a).distance;
  final ap = p - a;
  final t = ((ap.dx * ab.dx + ap.dy * ab.dy) / lenSq).clamp(0.0, 1.0);
  final proj = a + Offset(ab.dx * t, ab.dy * t);
  return (p - proj).distance;
}

/// Whether the orthogonal corridor between two rooms should bend along
/// the horizontal axis first. Mirrors `MazePainter._horizontalFirstFor`
/// and `_PlayScreenState._horizontalFirstFor`. Keeping the three rules
/// in lock-step is what stops the runtime painter from drawing a corner
/// the sprite doesn't have baked.
bool _horizontalFirstFor(double dx, double dy) {
  return dx.abs() >= dy.abs();
}

// ---------------------------------------------------------------------------
// Rendering
// ---------------------------------------------------------------------------

Future<Uint8List> _renderSprite({
  required _Theme theme,
  required double canvasW,
  required double canvasH,
  required _Corridors corridors,
  required _LevelData? level,
}) async {
  // The sprite is rendered at [_spriteOversize] × the maze canvas in
  // each dimension so the camera always has biome to show beyond the
  // maze edges. The maze area itself sits at the center; the corridor
  // envelope is shifted to match so the buffer logic still protects it.
  final spriteW = canvasW * _spriteOversize;
  final spriteH = canvasH * _spriteOversize;
  final padX = (spriteW - canvasW) / 2;
  final padY = (spriteH - canvasH) / 2;
  final shiftedCorridors = corridors.shifted(padX, padY);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // Adaptive resolution holds the PNG's pixel size ~constant as canvases
  // grow (see [_targetSpriteWidthPx]) so spreading a maze doesn't bloat the
  // APK. Legacy 1100-wide canvases keep ~2.0x; spread canvases drop lower.
  final resolution = (_targetSpriteWidthPx / spriteW).clamp(0.8, 2.0);
  final pngW = (spriteW * resolution).toInt();
  final pngH = (spriteH * resolution).toInt();
  canvas.scale(resolution, resolution);
  _paint(canvas, Size(spriteW, spriteH), theme, shiftedCorridors);
  // After biome decoration is laid down, bake the maze geometry on
  // top — stubs and clearings — so the playable map is part of the
  // sprite instead of UI painted over it at runtime.
  if (level != null) {
    _paintLandmark(canvas, theme, level, shiftedCorridors, padX, padY);
    _paintBakedMaze(canvas, level, padX, padY);
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(pngW, pngH);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return png!.buffer.asUint8List();
}

// ---------------------------------------------------------------------------
// Maze map — baked corridor stubs and clearings
// ---------------------------------------------------------------------------

/// Paint the static maze geometry (3 stubs per room + a clearing at every
/// room center) directly into the sprite. The painter no longer draws
/// these — it only handles dynamic state on top (past-corridor green
/// tint, door discs, labels, sparkles). The result reads as a treasure
/// map etched onto the biome.
void _paintBakedMaze(
    Canvas canvas, _LevelData level, double padX, double padY) {
  // Same tan/deep-tan as lib/design/colors.dart's pathTan + pathTanDeep
  // so the painted door discs and Numi's checkpoint clearing read as
  // the same trail.
  const Color pathTan = Color(0xFFE6C998);
  const Color pathTanDeep = Color(0xFFB6975A);

  Paint outlineAt(double width) => Paint()
    ..color = pathTanDeep
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint fillAt(double width) => Paint()
    ..color = pathTan
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // Helper: paint a corridor from a to b. For pure horizontal/vertical
  // segments, a straight line. For diagonals, a quadratic bezier through
  // the orthogonal elbow as the control point.
  //
  // The trail is a single smooth bezier stroke (one outline + one fill
  // pass at fixed width). The "worn" feel comes from a subtle dappled
  // inner highlight along the centreline — handles of tan-light dots
  // suggesting sun on packed earth, plus a few off-path foliage dabs at
  // the edge so the path doesn't look like a perfectly drawn ribbon.
  void corridor(Offset a, Offset b, bool horizontalFirst, int seed) {
    final elbow = (a.dx == b.dx || a.dy == b.dy)
        ? null
        : (horizontalFirst ? Offset(b.dx, a.dy) : Offset(a.dx, b.dy));
    Offset along(double t) {
      if (elbow == null) {
        return Offset.lerp(a, b, t)!;
      }
      final mt = 1 - t;
      return Offset(
        mt * mt * a.dx + 2 * mt * t * elbow.dx + t * t * b.dx,
        mt * mt * a.dy + 2 * mt * t * elbow.dy + t * t * b.dy,
      );
    }

    final path = Path()..moveTo(a.dx, a.dy);
    if (elbow == null) {
      path.lineTo(b.dx, b.dy);
    } else {
      path.quadraticBezierTo(elbow.dx, elbow.dy, b.dx, b.dy);
    }
    canvas.drawPath(path, outlineAt(24));
    canvas.drawPath(path, fillAt(18));

    // Sun-dapple highlight — small lighter dabs along the centreline.
    final rng = math.Random(seed);
    final dapple = Paint()
      ..color = const Color(0xFFEFD9B0).withValues(alpha: 0.55);
    for (var k = 0; k < 6; k++) {
      final t = 0.08 + rng.nextDouble() * 0.84;
      final tangent = along((t + 0.005).clamp(0.0, 1.0)) -
          along((t - 0.005).clamp(0.0, 1.0));
      final tn = tangent.distance;
      if (tn < 0.001) continue;
      final perp = Offset(-tangent.dy / tn, tangent.dx / tn);
      final off = (rng.nextDouble() - 0.5) * 6;
      final pos = along(t) + perp * off;
      canvas.drawCircle(pos, 2 + rng.nextDouble() * 1.5, dapple);
    }

    // Edge wear — a few darker scuffs that sit just barely on the
    // outside of the corridor, hinting at foot-traffic wear without
    // breaking the trail's silhouette.
    final scuff = Paint()..color = pathTanDeep.withValues(alpha: 0.5);
    for (var k = 0; k < 2; k++) {
      final t = 0.22 + rng.nextDouble() * 0.56;
      final tangent = along((t + 0.005).clamp(0.0, 1.0)) -
          along((t - 0.005).clamp(0.0, 1.0));
      final tn = tangent.distance;
      if (tn < 0.001) continue;
      final perp = Offset(-tangent.dy / tn, tangent.dx / tn);
      final side = rng.nextBool() ? 1.0 : -1.0;
      final pos = along(t) + perp * (14 + rng.nextDouble() * 3) * side;
      canvas.drawCircle(pos, 1.6 + rng.nextDouble() * 0.8, scuff);
    }
  }

  // Pass 1: draw the correct-path and altExitRoom corridors between
  // rooms — full orthogonal paths so the trail is continuous, even when
  // two rooms are farther apart than two 140-unit stubs would reach.
  for (var i = 0; i < level.rooms.length; i++) {
    final r = level.rooms[i];
    if (r.isExit) continue;
    final a = Offset(r.x + padX, r.y + padY);

    final idBase = r.id.codeUnits.fold<int>(0, (acc, c) => acc + c);
    final next = _correctNext(level, r, i);
    if (next != null) {
      final b = Offset(next.x + padX, next.y + padY);
      corridor(a, b, _horizontalFirstFor(b.dx - a.dx, b.dy - a.dy),
          idBase * 7 + 1);
    }
    final alt = _findRoom(level, r.altExitRoomId);
    if (alt != null) {
      final b = Offset(alt.x + padX, alt.y + padY);
      corridor(a, b, _horizontalFirstFor(b.dx - a.dx, b.dy - a.dy),
          idBase * 11 + 2);
    }
  }

  // Pass 2: short stubs for altExit / decoy doors that don't lead to
  // their own room. These are the visible "door direction" indicators —
  // the painter places door discs at their endpoints.
  for (var i = 0; i < level.rooms.length; i++) {
    final r = level.rooms[i];
    if (r.isExit) continue;
    final center = Offset(r.x + padX, r.y + padY);
    // Skip the altExit stub when it's already been drawn as a full
    // corridor to altExitRoom — otherwise the stub overshoots the
    // corridor at a wrong angle and creates a visible double-line.
    if (r.altDx != null && r.altDy != null && r.altExitRoomId == null) {
      final end = center.translate(r.altDx!, r.altDy!);
      canvas.drawLine(center, end, outlineAt(24));
      canvas.drawLine(center, end, fillAt(18));
    }
    if (r.decoyDx != null && r.decoyDy != null) {
      final end = center.translate(r.decoyDx!, r.decoyDy!);
      canvas.drawLine(center, end, outlineAt(24));
      canvas.drawLine(center, end, fillAt(18));
    }
  }

  // Pass 2: clearings on top of stubs so the stub joins the clearing
  // cleanly (no visible seam where the stroke meets the disc). The
  // start node gets a larger oval clearing; exits get a slightly larger
  // round; mid-rooms vary subtly by ID hash so no two look identical.
  for (var i = 0; i < level.rooms.length; i++) {
    final r = level.rooms[i];
    final center = Offset(r.x + padX, r.y + padY);
    final hash = r.id.codeUnits.fold<int>(0, (a, c) => a + c);
    final jitter = (hash % 7) - 3; // -3..+3 px
    final tilt = ((hash % 13) - 6) * 0.018; // tiny rotation per room
    final double baseR;
    final double aspect;
    if (r.isStart) {
      baseR = 44;
      aspect = 1.18;
    } else if (r.isExit) {
      baseR = 40;
      aspect = 1.0;
    } else {
      baseR = 32 + jitter.toDouble();
      aspect = 1.0 + (jitter.abs() * 0.04);
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);
    final rectDeep = Rect.fromCenter(
      center: Offset.zero,
      width: (baseR + 4) * 2 * aspect,
      height: (baseR + 4) * 2,
    );
    final rectFill = Rect.fromCenter(
      center: Offset.zero,
      width: baseR * 2 * aspect,
      height: baseR * 2,
    );
    canvas.drawOval(rectDeep, Paint()..color = pathTanDeep);
    canvas.drawOval(rectFill, Paint()..color = pathTan);
    canvas.restore();
  }

  // Pass 3: anticipation marks at the exits. A faint coral X (a sailor's
  // "X marks the spot") sits on top of each exit clearing so the
  // destination is visible from anywhere on the map. The kid sees where
  // they're going without yet knowing the route — the maze's first beat.
  for (final r in level.rooms.where((rm) => rm.isExit)) {
    final center = Offset(r.x + padX, r.y + padY);
    final xPaint = Paint()
      ..color = const Color(0xFFE0612D).withValues(alpha: 0.78)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center.translate(-16, -16),
      center.translate(16, 16),
      xPaint,
    );
    canvas.drawLine(
      center.translate(16, -16),
      center.translate(-16, 16),
      xPaint,
    );
    // A small ink halo so the X reads even on busy terrain.
    canvas.drawCircle(
      center,
      24,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF8B2C24).withValues(alpha: 0.55),
    );
  }
}

void _paint(Canvas canvas, Size size, _Theme theme, _Corridors corridors) {
  final w = size.width;
  final h = size.height;
  // Seed per-theme so each level paints deterministically but distinctly.
  final rng = math.Random(31 + theme.index * 7);

  // ---- 1. Base fill (varies by theme) -----------------------------------
  // No more giant central water band for the river theme — the maze
  // would run straight through it. Instead the river is a corner stream
  // painted in step 2.
  final baseFill = switch (theme) {
    _Theme.cave => _rock,
    _Theme.mountain => _meadowDeep,
    _Theme.sunny => const Color(0xFFA8DA84), // brighter lush meadow
    _Theme.cloud => const Color(0xFFB7DFCB), // pale sky-grass
    _ => _meadow,
  };
  canvas.drawRect(Offset.zero & size, Paint()..color = baseFill);

  // Subtle banding for painted-look depth.
  for (var i = 0; i < 8; i++) {
    final y = (h / 8) * i;
    canvas.drawRect(
      Rect.fromLTWH(0, y, w, h / 16),
      Paint()
        ..color = (theme == _Theme.cave ? _rockDeep : _meadowDeep)
            .withValues(alpha: 0.06),
    );
  }

  // ---- 2. Theme-specific atmosphere -------------------------------------
  switch (theme) {
    case _Theme.cloud:
      _paintCloudPuffs(canvas, w, h, rng, corridors);
      break;
    case _Theme.mountain:
      _paintMountainSilhouettes(canvas, w, h);
      break;
    case _Theme.cave:
      _paintCaveRocks(canvas, w, h, rng, corridors);
      break;
    case _Theme.river:
      _paintCornerStream(canvas, w, h, corridors);
      break;
    default:
      break;
  }

  // ---- 3. Scattered grass / dust tufts ----------------------------------
  // Tufts are tiny and the painter draws over them, so they can sit on
  // the trail — but trees/mushrooms can't. Counts scale with the area
  // bump so density stays consistent across the oversized sprite.
  final tuftCount = switch (theme) {
    _Theme.cave => 150,
    _Theme.forest => 340,
    _ => 260,
  };
  final tuftColor = theme == _Theme.cave ? _rockDeep : _meadowDeep;
  for (var i = 0; i < tuftCount; i++) {
    final cx = rng.nextDouble() * w;
    final cy = rng.nextDouble() * h;
    final r = 5 + rng.nextDouble() * 9;
    canvas.drawCircle(
      Offset(cx, cy),
      r,
      Paint()..color = tuftColor.withValues(alpha: 0.55),
    );
  }

  // ---- 4. Ponds (theme-specific count) ----------------------------------
  final pondCount = switch (theme) {
    _Theme.river => 8,
    _Theme.sunny => 3,
    _Theme.cave => 0,
    _Theme.mountain => 0,
    _ => 5,
  };
  for (var i = 0; i < pondCount; i++) {
    final p = _findFree(rng, w, h, corridors,
        buffer: _corridorBuffer + 20, clearingR: 90);
    if (p == null) continue;
    final rx = 40 + rng.nextDouble() * 40;
    final ry = 22 + rng.nextDouble() * 18;
    final rect = Rect.fromCenter(center: p, width: rx * 2, height: ry * 2);
    canvas.drawOval(rect, Paint()..color = _pond);
    canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = _pondDeep);
  }

  // ---- 5. Trees (clustered into groves by theme) -----------------------
  // Groves instead of a uniform scatter — clumps of trees with open
  // ground between them read as a designed landscape, not confetti, and
  // the gaps give the eye somewhere to rest (less "cramped").
  final treeClusters = switch (theme) {
    _Theme.forest => 22,
    _Theme.cave => 6,
    _Theme.mountain => 8,
    _Theme.sunny => 9,
    _ => 15,
  };
  _scatterClustered(
    rng, w, h, corridors,
    clusters: treeClusters,
    perCluster: 4,
    spread: 95,
    buffer: _corridorBuffer + 50,
    clearingR: 90,
    place: (p) {
      final r = 38 + rng.nextDouble() * 22;
      _tree(canvas, p.dx, p.dy, r, theme);
    },
  );

  // ---- 6. Mushrooms (little clusters, not a carpet) --------------------
  final mushroomClusters = switch (theme) {
    _Theme.cave => 6,
    _Theme.mountain => 3,
    _Theme.forest => 22,
    _ => 14,
  };
  _scatterClustered(
    rng, w, h, corridors,
    clusters: mushroomClusters,
    perCluster: 3,
    spread: 46,
    buffer: _corridorBuffer + 6,
    clearingR: 52,
    place: (p) => _mushroom(canvas, p.dx, p.dy, 0.7 + rng.nextDouble() * 0.6),
  );

  // ---- 7. Flowers (clumped into patches, beside the trail) -------------
  // Flower beds, not a uniform sprinkle. Patches beside the trail make it
  // read as threading through a garden while leaving bare lawn between.
  final flowerClusters = switch (theme) {
    _Theme.sunny => 26,
    _Theme.mountain => 4,
    _Theme.cave => 0,
    _Theme.forest => 9,
    _Theme.river => 7,
    _ => 14,
  };
  _scatterClustered(
    rng, w, h, corridors,
    clusters: flowerClusters,
    perCluster: 9,
    spread: 60,
    buffer: _corridorBuffer * 0.6,
    clearingR: 44,
    place: (p) => _flower(canvas, p.dx, p.dy, theme),
  );

  // ---- 8. Cave crystals -------------------------------------------------
  if (theme == _Theme.cave) {
    for (var i = 0; i < 60; i++) {
      final p = _findFree(rng, w, h, corridors,
          buffer: _corridorBuffer + 4, clearingR: 50);
      if (p == null) continue;
      _crystalCluster(canvas, p.dx, p.dy, 0.7 + rng.nextDouble() * 0.6);
    }
  }

  // ---- 9. Snow caps (mountain theme) — only at the top of the canvas --
  if (theme == _Theme.mountain) {
    for (var i = 0; i < 36; i++) {
      final cx = rng.nextDouble() * w;
      final cy = rng.nextDouble() * h * 0.35;
      // Snow patches are flat ovals — fine even if a corridor passes
      // nearby because they read as ground texture, not blocking props.
      _snowPatch(canvas, cx, cy, 0.8 + rng.nextDouble() * 0.6);
    }
  }

  // No border frame — a tan-deep stroke around the canvas edge read as a
  // hard "boxed in" line whenever the sprite was letterboxed or the
  // camera neared the canvas edge. The sprite bleeds into the base-tone
  // letterbox instead.
}

/// Pick a position that isn't inside the maze envelope. Up to 24 retries
/// per request; returns null on failure (the caller drops the prop, which
/// is fine — better one missing tree than a tree on the path).
Offset? _findFree(
  math.Random rng,
  double w,
  double h,
  _Corridors corridors, {
  required double buffer,
  required double clearingR,
}) {
  for (var t = 0; t < 24; t++) {
    final cx = rng.nextDouble() * w;
    final cy = rng.nextDouble() * h;
    if (!corridors.isInsideMaze(Offset(cx, cy),
        buffer: buffer, clearingR: clearingR)) {
      return Offset(cx, cy);
    }
  }
  return null;
}

/// Scatter props in clumps: pick [clusters] corridor-clear centres, then
/// drop ~[perCluster] props around each within [spread] units. Clumping
/// (rather than a uniform scatter) reads as a designed landscape and
/// leaves open ground between groves so the world feels less cramped.
void _scatterClustered(
  math.Random rng,
  double w,
  double h,
  _Corridors corridors, {
  required int clusters,
  required int perCluster,
  required double spread,
  required double buffer,
  required double clearingR,
  required void Function(Offset) place,
}) {
  for (var c = 0; c < clusters; c++) {
    final centre = _findFree(rng, w, h, corridors,
        buffer: buffer + spread * 0.35, clearingR: clearingR + spread * 0.3);
    if (centre == null) continue;
    final n = (perCluster * (0.6 + rng.nextDouble() * 0.8)).round();
    for (var i = 0; i < n; i++) {
      final ang = rng.nextDouble() * math.pi * 2;
      final dist = rng.nextDouble() * spread;
      final p = centre + Offset(math.cos(ang) * dist, math.sin(ang) * dist);
      if (p.dx < 0 || p.dy < 0 || p.dx > w || p.dy > h) continue;
      if (corridors.isInsideMaze(p, buffer: buffer, clearingR: clearingR)) {
        continue;
      }
      place(p);
    }
  }
}

// ---------------------------------------------------------------------------
// Tree / mushroom / flower primitives — unchanged from the prior
// generator, just with their placement decisions moved into _findFree.
// ---------------------------------------------------------------------------

void _tree(Canvas canvas, double cx, double cy, double r, _Theme theme) {
  final trunkRect = Rect.fromCenter(
    center: Offset(cx, cy + r * 0.78),
    width: r * 0.48,
    height: r * 1.10,
  );
  final trunkRRect =
      RRect.fromRectAndRadius(trunkRect, Radius.circular(r * 0.16));
  canvas.drawRRect(trunkRRect, Paint()..color = _trunk);
  canvas.save();
  canvas.clipRect(Rect.fromLTWH(
      trunkRect.right - r * 0.16, trunkRect.top,
      r * 0.16, trunkRect.height));
  canvas.drawRRect(
      trunkRRect, Paint()..color = const Color(0xFF5A422A));
  canvas.restore();
  canvas.drawRRect(
      trunkRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _ink);

  final canopyFill = switch (theme) {
    _Theme.cave => _rockDeep,
    _ => _meadowDeep,
  };
  final canopyHighlight = switch (theme) {
    _Theme.cave => const Color(0xFFA39A8A),
    _ => const Color(0xFF7EB967),
  };
  final canopy = Path()
    ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.05))
    ..addOval(Rect.fromCircle(
        center: Offset(cx - r * 0.60, cy + r * 0.10),
        radius: r * 0.72))
    ..addOval(Rect.fromCircle(
        center: Offset(cx + r * 0.62, cy + r * 0.06),
        radius: r * 0.72))
    ..addOval(Rect.fromCircle(
        center: Offset(cx - r * 0.28, cy - r * 0.52),
        radius: r * 0.58))
    ..addOval(Rect.fromCircle(
        center: Offset(cx + r * 0.32, cy - r * 0.50),
        radius: r * 0.58))
    ..addOval(Rect.fromCircle(
        center: Offset(cx, cy - r * 0.78),
        radius: r * 0.42));
  canvas.drawPath(canopy, Paint()..color = canopyFill);

  final lit = Path()
    ..addOval(Rect.fromCircle(
        center: Offset(cx - r * 0.40, cy - r * 0.42),
        radius: r * 0.32))
    ..addOval(Rect.fromCircle(
        center: Offset(cx - r * 0.12, cy - r * 0.62),
        radius: r * 0.26))
    ..addOval(Rect.fromCircle(
        center: Offset(cx - r * 0.68, cy - r * 0.06),
        radius: r * 0.26));
  canvas.drawPath(lit, Paint()..color = canopyHighlight);

  canvas.drawPath(
      canopy,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _ink);

  if (theme == _Theme.mountain) {
    final snowPath = Path()
      ..addOval(Rect.fromCircle(
          center: Offset(cx, cy - r * 0.78),
          radius: r * 0.42))
      ..addOval(Rect.fromCircle(
          center: Offset(cx - r * 0.20, cy - r * 0.60),
          radius: r * 0.28))
      ..addOval(Rect.fromCircle(
          center: Offset(cx + r * 0.22, cy - r * 0.58),
          radius: r * 0.28));
    canvas.drawPath(snowPath, Paint()..color = _snow);
  }
}

void _mushroom(Canvas canvas, double cx, double cy, double scale) {
  final capW = 32.0 * scale;
  final capH = 22.0 * scale;
  final stemW = 11.0 * scale;
  final stemH = 16.0 * scale;
  final stemRect = Rect.fromCenter(
      center: Offset(cx, cy + capH * 0.45),
      width: stemW,
      height: stemH);
  final stemRRect =
      RRect.fromRectAndRadius(stemRect, Radius.circular(stemW * 0.35));
  canvas.drawRRect(stemRRect, Paint()..color = _cream);
  canvas.drawRRect(
      stemRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _ink);
  final cap = Path()
    ..addArc(
      Rect.fromCenter(
          center: Offset(cx, cy), width: capW, height: capH * 2),
      math.pi,
      math.pi,
    )
    ..close();
  canvas.drawPath(cap, Paint()..color = _mushCap);
  canvas.drawPath(
      cap,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _ink);
  final spot = Paint()..color = _cream;
  canvas.drawCircle(
      Offset(cx - capW * 0.18, cy - capH * 0.15), capW * 0.08, spot);
  canvas.drawCircle(
      Offset(cx + capW * 0.14, cy - capH * 0.30), capW * 0.06, spot);
}

void _flower(Canvas canvas, double cx, double cy, _Theme theme) {
  final petal = Paint()
    ..color = theme == _Theme.mountain ? _cream : _petal;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = _ink;
  canvas.drawLine(Offset(cx, cy + 8), Offset(cx, cy), stroke);
  for (var i = -1; i <= 1; i++) {
    final px = cx + i * 7.0;
    final py = cy - (i == 0 ? 5 : 2);
    canvas.drawCircle(Offset(px, py), 5, petal);
    canvas.drawCircle(Offset(px, py), 5, stroke);
  }
}

void _crystalCluster(Canvas canvas, double cx, double cy, double scale) {
  final fill = Paint()..color = _crystal;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = _ink;
  void crystal(double dx, double dy, double s) {
    final p = Path()
      ..moveTo(cx + dx, cy + dy - 20 * s)
      ..lineTo(cx + dx + 12 * s, cy + dy)
      ..lineTo(cx + dx + 4 * s, cy + dy + 14 * s)
      ..lineTo(cx + dx - 6 * s, cy + dy + 14 * s)
      ..lineTo(cx + dx - 12 * s, cy + dy)
      ..close();
    canvas.drawPath(p, fill);
    canvas.drawPath(p, stroke);
    canvas.drawLine(
      Offset(cx + dx - 4 * s, cy + dy - 12 * s),
      Offset(cx + dx + 2 * s, cy + dy + 6 * s),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * s
        ..color = _crystalDeep,
    );
  }

  crystal(0, 0, scale);
  crystal(-14 * scale, 6 * scale, scale * 0.8);
  crystal(12 * scale, 8 * scale, scale * 0.7);
}

void _snowPatch(Canvas canvas, double cx, double cy, double scale) {
  final fill = Paint()..color = _snow;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..color = _ink.withValues(alpha: 0.5);
  final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: 40 * scale,
      height: 18 * scale);
  canvas.drawOval(rect, fill);
  canvas.drawOval(rect, stroke);
}

// ---------------------------------------------------------------------------
// Theme atmosphere painters
// ---------------------------------------------------------------------------

void _paintCloudPuffs(
    Canvas canvas, double w, double h, math.Random rng, _Corridors corridors) {
  final fill = Paint()..color = _cream;
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..color = _ink;
  for (var i = 0; i < 36; i++) {
    final p = _findFree(rng, w, h * 0.6, corridors,
        buffer: _corridorBuffer + 40, clearingR: 110);
    if (p == null) continue;
    final s = 0.6 + rng.nextDouble() * 0.9;
    final path = Path()
      ..addOval(Rect.fromCircle(center: p, radius: 30 * s))
      ..addOval(Rect.fromCircle(
          center: p.translate(28 * s, -10 * s), radius: 32 * s))
      ..addOval(Rect.fromCircle(
          center: p.translate(58 * s, 0), radius: 30 * s));
    canvas.drawPath(path, fill);
    canvas.drawPath(path, stroke);
  }
  // Friendly sun in the top-right.
  final sunCenter = Offset(w * 0.86, h * 0.12);
  const sunR = 36.0;
  canvas.drawCircle(sunCenter, sunR, Paint()..color = _petal);
  canvas.drawCircle(
      sunCenter,
      sunR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _ink);
  for (var i = 0; i < 6; i++) {
    final a = i * (math.pi * 2 / 6);
    final inner = sunCenter + Offset(math.cos(a), math.sin(a)) * (sunR + 6);
    final outer = sunCenter + Offset(math.cos(a), math.sin(a)) * (sunR + 22);
    canvas.drawLine(
      inner,
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFC68720),
    );
  }
}

void _paintMountainSilhouettes(Canvas canvas, double w, double h) {
  final back = Path()
    ..moveTo(-20, h * 0.62)
    ..lineTo(w * 0.18, h * 0.30)
    ..lineTo(w * 0.32, h * 0.45)
    ..lineTo(w * 0.50, h * 0.18)
    ..lineTo(w * 0.68, h * 0.40)
    ..lineTo(w * 0.85, h * 0.28)
    ..lineTo(w + 20, h * 0.55)
    ..lineTo(w + 20, h + 20)
    ..lineTo(-20, h + 20)
    ..close();
  canvas.drawPath(back, Paint()..color = _rockDeep.withValues(alpha: 0.55));
  canvas.drawPath(
      back,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = _ink);
  void cap(Offset center, double s) {
    final p = Path()
      ..moveTo(center.dx - 30 * s, center.dy + 20 * s)
      ..lineTo(center.dx, center.dy)
      ..lineTo(center.dx + 30 * s, center.dy + 20 * s)
      ..close();
    canvas.drawPath(p, Paint()..color = _snow);
    canvas.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _ink);
  }

  cap(Offset(w * 0.18, h * 0.30), 1.0);
  cap(Offset(w * 0.50, h * 0.18), 1.2);
  cap(Offset(w * 0.85, h * 0.28), 1.0);
}

void _paintCaveRocks(
    Canvas canvas, double w, double h, math.Random rng, _Corridors corridors) {
  for (var i = 0; i < 36; i++) {
    final p = _findFree(rng, w, h, corridors,
        buffer: _corridorBuffer + 18, clearingR: 80);
    if (p == null) continue;
    final s = 0.8 + rng.nextDouble() * 0.8;
    final cx = p.dx;
    final cy = p.dy;
    final path = Path()
      ..moveTo(cx - 50 * s, cy + 18 * s)
      ..lineTo(cx - 28 * s, cy - 26 * s)
      ..lineTo(cx + 14 * s, cy - 32 * s)
      ..lineTo(cx + 46 * s, cy - 8 * s)
      ..lineTo(cx + 36 * s, cy + 22 * s)
      ..close();
    canvas.drawPath(path, Paint()..color = _rockDeep);
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = _ink);
  }
}

/// The river is no longer a full-width band — that put the maze IN the
/// water. Instead it's a winding stream that hugs the corner of the
/// canvas that's least covered by corridors. The corner is chosen by
/// scoring each of the four corners and picking the one with the
/// fewest nearby corridor segments. Lily pads sit on the stream.
void _paintCornerStream(Canvas canvas, double w, double h, _Corridors corridors) {
  // Score each corner: lower = fewer corridors nearby.
  final corners = <(Offset, double)>[
    (Offset(0, 0), _cornerCorridorScore(Offset(0, 0), corridors, w, h)),
    (Offset(w, 0), _cornerCorridorScore(Offset(w, 0), corridors, w, h)),
    (Offset(0, h), _cornerCorridorScore(Offset(0, h), corridors, w, h)),
    (Offset(w, h), _cornerCorridorScore(Offset(w, h), corridors, w, h)),
  ];
  corners.sort((a, b) => a.$2.compareTo(b.$2));
  final corner = corners.first.$1;

  // Build a curved stream path inside that corner. The stream is a
  // sweeping arc from one canvas edge to the perpendicular edge,
  // bulging toward the corner.
  final isLeft = corner.dx == 0;
  final isTop = corner.dy == 0;
  final endA = Offset(isLeft ? 0 : w, h * (isTop ? 0.45 : 0.55));
  final endB = Offset(w * (isLeft ? 0.45 : 0.55), isTop ? 0 : h);
  final bulge = Offset(
    isLeft ? w * 0.05 : w * 0.95,
    isTop ? h * 0.05 : h * 0.95,
  );

  const streamHalfWidth = 36.0;
  final streamPaint = Paint()
    ..color = _pond
    ..style = PaintingStyle.stroke
    ..strokeWidth = streamHalfWidth * 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final streamEdge = Paint()
    ..color = _pondDeep
    ..style = PaintingStyle.stroke
    ..strokeWidth = streamHalfWidth * 2 + 6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final path = Path()
    ..moveTo(endA.dx, endA.dy)
    ..quadraticBezierTo(bulge.dx, bulge.dy, endB.dx, endB.dy);
  canvas.drawPath(path, streamEdge);
  canvas.drawPath(path, streamPaint);

  // Lily pads on the stream.
  final lily = Paint()..color = _meadowDeep;
  final lilyEdge = Paint()
    ..color = _ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;
  for (var i = 0; i < 5; i++) {
    final t = 0.18 + i * 0.16;
    final mt = 1 - t;
    final p = Offset(
      mt * mt * endA.dx + 2 * mt * t * bulge.dx + t * t * endB.dx,
      mt * mt * endA.dy + 2 * mt * t * bulge.dy + t * t * endB.dy,
    );
    final rect =
        Rect.fromCenter(center: p, width: 22, height: 14);
    canvas.drawOval(rect, lily);
    canvas.drawOval(rect, lilyEdge);
  }
}

/// Count how many corridor segments come within `radius` of a corner.
/// Lower means a corner has less corridor traffic — good place to put
/// the stream.
double _cornerCorridorScore(
    Offset corner, _Corridors corridors, double w, double h) {
  const radius = 220.0;
  var hits = 0.0;
  for (final (a, b) in corridors.segments) {
    // Sample 5 points along the segment and check distance to corner.
    for (var t = 0; t <= 4; t++) {
      final s = t / 4.0;
      final p = Offset(
        a.dx + (b.dx - a.dx) * s,
        a.dy + (b.dy - a.dy) * s,
      );
      if ((p - corner).distance < radius) hits += 1;
    }
  }
  // Also penalize corners that contain a room center.
  for (final c in corridors.roomCenters) {
    if ((c - corner).distance < radius) hits += 10;
  }
  return hits;
}

// ---------------------------------------------------------------------------
// Landmark — one distinct, hand-drawn fixture per level theme so the kid has
// a "place" to anchor memory by ("the level with the windmill", "the cave
// with the giant crystal"). Maze essence #6: turning rooms into a place.
// Placed near the start so it's visible from the very first frame, and
// nudged off any nearby corridor so it doesn't sit on the trail.
// ---------------------------------------------------------------------------

void _paintLandmark(
  Canvas canvas,
  _Theme theme,
  _LevelData level,
  _Corridors corridors,
  double padX,
  double padY,
) {
  final start = level.rooms.firstWhere(
    (r) => r.isStart,
    orElse: () => level.rooms.first,
  );

  // Candidate landmark positions relative to the start room — try
  // upper-left first, then alternates. Pick the first one that isn't
  // sitting on a corridor.
  const tries = <Offset>[
    Offset(-150, -100),
    Offset(150, -100),
    Offset(-150, 100),
    Offset(150, 100),
    Offset(-180, 0),
    Offset(180, 0),
    Offset(0, -150),
    Offset(0, 150),
  ];
  Offset? landmark;
  for (final off in tries) {
    final spritePos =
        Offset(start.x + off.dx + padX, start.y + off.dy + padY);
    // Stay inside the sprite extent.
    if (spritePos.dx < 80 || spritePos.dy < 80) continue;
    // Keep clear of corridors.
    if (corridors.isInsideMaze(spritePos, buffer: 70, clearingR: 110)) {
      continue;
    }
    landmark = spritePos;
    break;
  }
  if (landmark == null) return;

  switch (theme) {
    case _Theme.meadow:
      _drawMonolith(canvas, landmark);
      break;
    case _Theme.sunny:
      _drawRibbonTree(canvas, landmark);
      break;
    case _Theme.river:
      _drawWindmill(canvas, landmark);
      break;
    case _Theme.cloud:
      _drawBalloon(canvas, landmark);
      break;
    case _Theme.forest:
      _drawWell(canvas, landmark);
      break;
    case _Theme.cave:
      _drawCrystalSpire(canvas, landmark);
      break;
    case _Theme.mountain:
      _drawCairn(canvas, landmark);
      break;
  }
}

const Color _landmarkInk = Color(0xFF2B1F14);
const Color _landmarkShadow = Color(0x33000000);

void _drawMonolith(Canvas canvas, Offset p) {
  final body = Path()
    ..moveTo(p.dx - 18, p.dy + 50)
    ..lineTo(p.dx - 22, p.dy - 30)
    ..quadraticBezierTo(p.dx, p.dy - 60, p.dx + 22, p.dy - 30)
    ..lineTo(p.dx + 18, p.dy + 50)
    ..close();
  canvas.drawPath(body, Paint()..color = const Color(0xFF8E8479));
  canvas.drawPath(body, Paint()..color = _landmarkShadow);
  canvas.drawPath(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = _landmarkInk,
  );
  // Carved spiral.
  final spiral = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..color = _landmarkInk;
  final rect = Rect.fromCircle(center: Offset(p.dx, p.dy), radius: 9);
  canvas.drawArc(rect, 0, math.pi * 1.6, false, spiral);
  canvas.drawCircle(Offset(p.dx, p.dy), 2.5, Paint()..color = _landmarkInk);
}

void _drawRibbonTree(Canvas canvas, Offset p) {
  // Trunk.
  canvas.drawRect(
    Rect.fromLTWH(p.dx - 7, p.dy + 12, 14, 36),
    Paint()..color = const Color(0xFF6E4A2A),
  );
  canvas.drawRect(
    Rect.fromLTWH(p.dx - 7, p.dy + 12, 14, 36),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = _landmarkInk,
  );
  // Canopy — bigger and darker than ambient trees.
  canvas.drawCircle(
    Offset(p.dx, p.dy - 6),
    32,
    Paint()..color = const Color(0xFF2F6B36),
  );
  canvas.drawCircle(
    Offset(p.dx, p.dy - 6),
    32,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..color = _landmarkInk,
  );
  // Red ribbon.
  final ribbon = Path()
    ..moveTo(p.dx - 26, p.dy - 6)
    ..quadraticBezierTo(p.dx - 10, p.dy + 6, p.dx + 4, p.dy - 4)
    ..quadraticBezierTo(p.dx + 18, p.dy + 8, p.dx + 30, p.dy - 8);
  canvas.drawPath(
    ribbon,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFB4332E),
  );
}

void _drawWindmill(Canvas canvas, Offset p) {
  // Tower.
  final tower = Path()
    ..moveTo(p.dx - 18, p.dy + 36)
    ..lineTo(p.dx - 12, p.dy - 20)
    ..lineTo(p.dx + 12, p.dy - 20)
    ..lineTo(p.dx + 18, p.dy + 36)
    ..close();
  canvas.drawPath(tower, Paint()..color = const Color(0xFFE8D5A8));
  canvas.drawPath(
    tower,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = _landmarkInk,
  );
  // Conical roof.
  final roof = Path()
    ..moveTo(p.dx - 14, p.dy - 20)
    ..lineTo(p.dx, p.dy - 42)
    ..lineTo(p.dx + 14, p.dy - 20)
    ..close();
  canvas.drawPath(roof, Paint()..color = const Color(0xFFB4332E));
  canvas.drawPath(
    roof,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = _landmarkInk,
  );
  // 4 sail blades (rotated cross).
  final hub = Offset(p.dx, p.dy - 10);
  final bladePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.4
    ..strokeCap = StrokeCap.round
    ..color = _landmarkInk;
  canvas.drawLine(hub.translate(-26, -10), hub.translate(26, 10), bladePaint);
  canvas.drawLine(hub.translate(10, -26), hub.translate(-10, 26), bladePaint);
  canvas.drawCircle(hub, 4, Paint()..color = _landmarkInk);
}

void _drawBalloon(Canvas canvas, Offset p) {
  // Balloon envelope.
  final env = Rect.fromCenter(
    center: Offset(p.dx, p.dy - 16),
    width: 50,
    height: 60,
  );
  canvas.drawOval(env, Paint()..color = const Color(0xFFE0612D));
  canvas.drawOval(
    env,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = _landmarkInk,
  );
  // Vertical strap line.
  canvas.drawLine(
    Offset(p.dx, p.dy - 46),
    Offset(p.dx, p.dy + 14),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _landmarkInk,
  );
  // Basket.
  canvas.drawRect(
    Rect.fromLTWH(p.dx - 12, p.dy + 18, 24, 16),
    Paint()..color = const Color(0xFFB39570),
  );
  canvas.drawRect(
    Rect.fromLTWH(p.dx - 12, p.dy + 18, 24, 16),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = _landmarkInk,
  );
  // Ropes.
  final rope = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = _landmarkInk;
  canvas.drawLine(Offset(p.dx - 12, p.dy + 18), Offset(p.dx - 18, p.dy + 4), rope);
  canvas.drawLine(Offset(p.dx + 12, p.dy + 18), Offset(p.dx + 18, p.dy + 4), rope);
}

void _drawWell(Canvas canvas, Offset p) {
  // Stone ring base.
  final base = Rect.fromCenter(
    center: Offset(p.dx, p.dy + 18),
    width: 50,
    height: 22,
  );
  canvas.drawOval(base, Paint()..color = const Color(0xFF8E8479));
  canvas.drawOval(
    base,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = _landmarkInk,
  );
  // Inner shadow (the water hole).
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset(p.dx, p.dy + 18),
      width: 32,
      height: 12,
    ),
    Paint()..color = const Color(0xFF2B3D4F),
  );
  // Two posts.
  canvas.drawRect(Rect.fromLTWH(p.dx - 24, p.dy - 30, 5, 50),
      Paint()..color = const Color(0xFF6E4A2A));
  canvas.drawRect(Rect.fromLTWH(p.dx + 19, p.dy - 30, 5, 50),
      Paint()..color = const Color(0xFF6E4A2A));
  canvas.drawRect(Rect.fromLTWH(p.dx - 24, p.dy - 30, 5, 50),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _landmarkInk);
  canvas.drawRect(Rect.fromLTWH(p.dx + 19, p.dy - 30, 5, 50),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _landmarkInk);
  // Roof.
  final roof = Path()
    ..moveTo(p.dx - 30, p.dy - 28)
    ..lineTo(p.dx, p.dy - 48)
    ..lineTo(p.dx + 30, p.dy - 28)
    ..close();
  canvas.drawPath(roof, Paint()..color = const Color(0xFFB4332E));
  canvas.drawPath(
    roof,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = _landmarkInk,
  );
}

void _drawCrystalSpire(Canvas canvas, Offset p) {
  // Tall central crystal.
  final big = Path()
    ..moveTo(p.dx, p.dy - 48)
    ..lineTo(p.dx + 16, p.dy - 18)
    ..lineTo(p.dx + 10, p.dy + 30)
    ..lineTo(p.dx - 10, p.dy + 30)
    ..lineTo(p.dx - 16, p.dy - 18)
    ..close();
  canvas.drawPath(big, Paint()..color = const Color(0xFF8FB6E3));
  canvas.drawPath(
    big,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = _landmarkInk,
  );
  // Inner facet shadow.
  final facet = Path()
    ..moveTo(p.dx, p.dy - 48)
    ..lineTo(p.dx, p.dy + 30)
    ..lineTo(p.dx - 10, p.dy + 30)
    ..lineTo(p.dx - 16, p.dy - 18)
    ..close();
  canvas.drawPath(facet, Paint()..color = const Color(0xFF6F95C0));
  // Small side crystals.
  final small = Path()
    ..moveTo(p.dx + 18, p.dy + 4)
    ..lineTo(p.dx + 28, p.dy - 14)
    ..lineTo(p.dx + 34, p.dy + 12)
    ..lineTo(p.dx + 22, p.dy + 24)
    ..close();
  canvas.drawPath(small, Paint()..color = const Color(0xFF8FB6E3));
  canvas.drawPath(
    small,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = _landmarkInk,
  );
  // Glow halo.
  canvas.drawCircle(
    Offset(p.dx, p.dy - 8),
    36,
    Paint()
      ..color = const Color(0xFF8FB6E3).withValues(alpha: 0.18)
      ..maskFilter = const ui.MaskFilter.blur(ui.BlurStyle.normal, 8),
  );
}

void _drawCairn(Canvas canvas, Offset p) {
  // 4 stacked stones, narrowing upward.
  final stone = Paint()..color = const Color(0xFF8E8479);
  final stoneDeep = Paint()..color = const Color(0xFF6C6359);
  final ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..color = _landmarkInk;
  void rock(Offset c, double w, double h) {
    final r = Rect.fromCenter(center: c, width: w, height: h);
    canvas.drawOval(r, stone);
    canvas.drawArc(r, 0, math.pi, false, stoneDeep);
    canvas.drawOval(r, ink);
  }
  rock(Offset(p.dx, p.dy + 32), 50, 22);
  rock(Offset(p.dx, p.dy + 8), 40, 20);
  rock(Offset(p.dx, p.dy - 12), 30, 18);
  rock(Offset(p.dx, p.dy - 30), 18, 14);
}
