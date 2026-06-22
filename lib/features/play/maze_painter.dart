import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/types/level.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';

/// Paints a top-down maze: a paper border, coral-ink corridors connecting the
/// rooms along the correct path, faint trap stubs at each junction, and the
/// numbered checkpoint seals. Numi (the player marker) is painted on top at
/// `playerPos` in logical-canvas coordinates.
///
/// Logical-canvas coordinates are read from [Level.canvas] (defaults to
/// 900×700). The painter applies a uniform BoxFit.contain scale so the maze
/// fits inside the widget area regardless of phone aspect ratio.
class MazePainter extends CustomPainter {
  MazePainter({
    required this.level,
    required this.currentRoomIdx,
    required this.playerPos,
    required this.wrongPathProgress,
    required this.fogDepth,
    this.decoyPathProgress = 0.0,
    this.altExitPathProgress = 0.0,
    this.cameraZoom = 2.9,
    this.revealNext = false,
    this.decoyConsumed = false,
    this.altExitConsumed = false,
    this.trapConsumed = false,
    this.traversedRoomIds = const <String>[],
    this.pulse,
  }) : super(repaint: pulse);

  /// Long-running 0..1..0 controller that drives the idle door-disc pulse.
  /// Passed to [CustomPainter.repaint] so the painter refreshes on each
  /// tick without forcing a parent `setState`. Null disables the pulse.
  final Animation<double>? pulse;

  /// The level whose room graph is being painted.
  final Level level;

  /// Index of the current room. Used both for fog-of-war and for the player
  /// marker position when not animating.
  final int currentRoomIdx;

  /// Where to paint Numi, in logical-canvas coordinates.
  final Offset playerPos;

  /// 0..1 — how "active" the wrong-path (trap) stub is. Used to tint the
  /// dead-end red while Numi walks into it on a no-quiz wrong turn.
  final double wrongPathProgress;

  /// 0..1 — how far along the decoy corridor Numi has committed. Tints the
  /// decoy red while the player walks down it after correctly answering on
  /// the wrong path.
  final double decoyPathProgress;

  /// 0..1 — how far Numi has committed down the alternate-exit corridor.
  /// Mirrors [decoyPathProgress] but for the second real exit.
  final double altExitPathProgress;

  /// How many rooms ahead of the current room are visible. Past the depth,
  /// rooms and corridors render at very low opacity (fog of war).
  final int fogDepth;

  /// Camera-follow zoom factor. The maze is rendered at this scale around
  /// [playerPos], clamped so the view doesn't slide past the playable area's
  /// edges. 1.0 = no zoom (the whole canvas fits the widget); higher values
  /// crop the view and let Numi feel chased through corridors.
  final double cameraZoom;

  /// When false (the default during roaming), the current corridor is drawn
  /// as a short stub that matches the decoy's silhouette and the next-room
  /// checkpoint is hidden. This is what makes the correct path actually
  /// look like a real gamble. Flipped to true once Numi commits to the
  /// correct exit so the full corridor + destination reveal as he walks.
  final bool revealNext;

  /// True after the player has explored this room's decoy and walked back.
  /// The decoy stub renders in a desaturated slate tone — a visual marker
  /// that this corridor is "known wrong" so the player can focus on the
  /// remaining quiz door.
  final bool decoyConsumed;

  /// Same idea for altExit when this room's `altExitRoom` is null — the
  /// altExit corridor is then a dead-end branch in the tree maze, not a
  /// real second forward path, and gets muted once explored.
  final bool altExitConsumed;

  /// Same idea for the no-quiz trap corridor.
  final bool trapConsumed;

  /// Ordered list of room ids Numi has walked through. Drives the inked-in
  /// "you've been here" wash — the maze's memory beat. When empty, the
  /// painter falls back to next-in-array order (legacy linear levels).
  final List<String> traversedRoomIds;

  // --- cached paints (created in fields, mutated in paint by .color) -------

  final Paint _wallPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  final Paint _doorDiscFill = Paint()..style = PaintingStyle.fill;
  final Paint _doorDiscBorder = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;

  final Paint _checkpointFill = Paint()..style = PaintingStyle.fill;
  final Paint _checkpointBorder = Paint()..style = PaintingStyle.stroke;
  final Paint _checkpointShadow = Paint()..style = PaintingStyle.fill;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = level.canvas.width;
    final ch = level.canvas.height;
    if (cw <= 0 || ch <= 0) return;

    // BoxFit.contain — uniform scale, letterbox. Everything below this
    // works in logical-canvas coordinates (0..cw × 0..ch).
    final scale = math.min(size.width / cw, size.height / ch);
    final dx = (size.width - cw * scale) / 2;
    final dy = (size.height - ch * scale) / 2;

    canvas.save();
    canvas.translate(dx, dy);
    canvas.scale(scale, scale);

    // No border around the playable region — the maze blends into the
    // surrounding world sprite for a less boxed-in look.

    // Camera-follow: zoom around playerPos, clamped to the playable rect so
    // the view never reveals empty space outside the card. Clip to the card
    // interior so corridors and Numi never bleed past the border.
    final zoom = cameraZoom <= 0 ? 1.0 : cameraZoom;
    final halfW = cw / (2 * zoom);
    final halfH = ch / (2 * zoom);
    final camX = playerPos.dx.clamp(halfW, cw - halfW);
    final camY = playerPos.dy.clamp(halfH, ch - halfH);

    // No card-shaped clip — the playable region used to be inset by a
    // 15px rounded-rect to mimic a paper card, but at portrait aspect
    // it just produced visible "boxed in" edges. The world sprite is
    // the frame now.
    canvas.save();
    canvas.translate(cw / 2, ch / 2);
    canvas.scale(zoom, zoom);
    canvas.translate(-camX, -camY);

    // Corridor lanes + room clearings + altExit/decoy stubs are baked
    // into the world sprite — the painter only draws the dynamic state
    // layered over the top.
    _paintPastCorridorWashes(canvas);
    _paintCurrentCorridorWash(canvas);
    _paintDoorArrows(canvas);
    _paintCheckpoints(canvas);
    _paintStateMarkers(canvas);
    // Numi is now rendered as the new kid-explorer sprite by MazeView,
    // positioned on top of this painter. The painter no longer draws
    // the player marker.

    canvas.restore();
    canvas.restore();
  }

  // ---------------------------------------------------------------------------
  // State overlay — small visual markers that adapt to player progress
  // (visited rooms get a planted pennant flag; the exit shows a sparkle
  // halo when reached). These are the "different states" of the world.
  // ---------------------------------------------------------------------------

  void _paintStateMarkers(Canvas canvas) {
    for (var i = 0; i < level.rooms.length; i++) {
      final room = level.rooms[i];
      final isPast = i < currentRoomIdx;
      final isExitReached = room.isExit && currentRoomIdx >= i;

      if (isPast && !room.isExit) {
        _paintFlag(canvas, Offset(room.x + 32, room.y - 24));
      }

      if (isExitReached) {
        _paintExitSparkles(canvas, Offset(room.x, room.y));
      }
    }
  }

  /// A tiny saffron pennant flag on a brown pole, planted to the upper-right
  /// of a visited checkpoint.
  void _paintFlag(Canvas canvas, Offset base) {
    // Pole
    canvas.drawLine(
      Offset(base.dx, base.dy + 22),
      Offset(base.dx, base.dy - 24),
      Paint()
        ..color = AppColors.canvasLine
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    // Pennant triangle
    final pennant = Path()
      ..moveTo(base.dx, base.dy - 24)
      ..lineTo(base.dx + 22, base.dy - 16)
      ..lineTo(base.dx, base.dy - 8)
      ..close();
    canvas.drawPath(pennant, Paint()..color = AppColors.saffron);
    canvas.drawPath(
      pennant,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.canvasLine,
    );
  }

  /// Five small saffron sparkles around the exit star to celebrate
  /// arrival at the goal.
  void _paintExitSparkles(Canvas canvas, Offset center) {
    final sparkle = Paint()..color = AppColors.saffronDeep;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = AppColors.canvasLine;
    final offsets = <Offset>[
      Offset(center.dx - 60, center.dy - 40),
      Offset(center.dx + 55, center.dy - 45),
      Offset(center.dx - 50, center.dy + 50),
      Offset(center.dx + 60, center.dy + 40),
      Offset(center.dx, center.dy - 70),
    ];
    for (final o in offsets) {
      canvas.drawCircle(o, 5, sparkle);
      canvas.drawCircle(o, 5, outline);
    }
  }

  // ---------------------------------------------------------------------------
  // Border + playfield card
  //
  // The maze sits inside a white card with a clean slate border. Reads as a
  // framed playfield against the light canvas — minimalist and contained.
  // ---------------------------------------------------------------------------

  // ---------------------------------------------------------------------------
  // Corridors — orthogonal segments between consecutive rooms.
  // Past corridors render solid moss-green (the trail). Future corridors fade
  // with distance (fog).
  // ---------------------------------------------------------------------------

  /// Look up the room a door from [room] leads to. Mirrors PlayScreen's
  /// `_destinationRoomForDoor` so painter geometry tracks the same
  /// branching logic the game uses to advance Numi.
  Room? _doorDestination(Room room, {required bool useAltExit}) {
    String? targetId;
    if (useAltExit && room.altExitRoom != null) {
      targetId = room.altExitRoom;
    } else if (room.correctExit != null) {
      targetId = room.correctExit;
    } else if (room.exits.isNotEmpty) {
      targetId = room.exits.first;
    } else {
      final idx = level.rooms.indexOf(room);
      if (idx >= 0 && idx + 1 < level.rooms.length) {
        return level.rooms[idx + 1];
      }
      return null;
    }
    for (final r in level.rooms) {
      if (r.id == targetId) return r;
    }
    return null;
  }

  /// Wash a saturated moss-green tint over each corridor Numi has actually
  /// walked. The maze's memory beat — "I belong here now." The corridor
  /// *outline* is baked into the sprite, so this only adds the lived-in
  /// state colouring, with a darker spine drawn underneath so the wash
  /// reads like fresh ink soaking into parchment instead of a flat tint.
  ///
  /// Uses [traversedRoomIds] when available so branched paths (the kid
  /// who picked the B chain) get their actual journey inked, not the
  /// linear A-chain assumption.
  void _paintPastCorridorWashes(Canvas canvas) {
    final roomsById = <String, Room>{for (final r in level.rooms) r.id: r};

    void washSegment(Room from, Room to) {
      final path = _orthogonalPath(
        Offset(from.x, from.y),
        Offset(to.x, to.y),
        _horizontalFirstFor(to.x - from.x, to.y - from.y),
      );
      // Dark ink spine under the wash so the segment reads as a stamped
      // record, not a transparency.
      _wallPaint
        ..color = AppColors.success.withValues(alpha: 0.45)
        ..strokeWidth = 22;
      canvas.drawPath(path, _wallPaint);
      _wallPaint
        ..color = AppColors.success.withValues(alpha: 0.92)
        ..strokeWidth = 14;
      canvas.drawPath(path, _wallPaint);
    }

    if (traversedRoomIds.length >= 2) {
      for (var k = 0; k < traversedRoomIds.length - 1; k++) {
        final from = roomsById[traversedRoomIds[k]];
        final to = roomsById[traversedRoomIds[k + 1]];
        if (from == null || to == null) continue;
        washSegment(from, to);
      }
      return;
    }

    // Legacy fallback for older sessions / tests that don't pass a trail:
    // walk the correct-exit chain by index.
    for (var i = 0; i < currentRoomIdx && i < level.rooms.length - 1; i++) {
      final from = level.rooms[i];
      final to = _doorDestination(from, useAltExit: false);
      if (to == null) continue;
      washSegment(from, to);
    }
  }

  /// While Numi commits to advancing (correct or altExit), light up the
  /// current-room → next-room corridor as a bright tan trail. The baked
  /// sprite already shows the stub; this fills in the inter-room
  /// connection so the player visually sees the path completing.
  void _paintCurrentCorridorWash(Canvas canvas) {
    if (!revealNext) return;
    final idx = currentRoomIdx;
    if (idx < 0 || idx >= level.rooms.length) return;
    final from = level.rooms[idx];
    final to = _doorDestination(from, useAltExit: false);
    if (to == null) return;
    final hFirst = _horizontalFirstFor(to.x - from.x, to.y - from.y);
    _wallPaint
      ..color = AppColors.pathTanDeep
      ..strokeWidth = 22;
    canvas.drawPath(
      _orthogonalPath(Offset(from.x, from.y), Offset(to.x, to.y), hFirst),
      _wallPaint,
    );
    _wallPaint
      ..color = AppColors.pathTan
      ..strokeWidth = 16;
    canvas.drawPath(
      _orthogonalPath(Offset(from.x, from.y), Offset(to.x, to.y), hFirst),
      _wallPaint,
    );
  }

  /// Whether the orthogonal elbow should bend horizontally first when
  /// connecting two rooms with the given delta. Picks the longer axis as
  /// the first leg so the elbow lands somewhere natural along the
  /// dominant direction instead of always alternating by room index.
  /// Ties favour the horizontal leg (kid maze paths read left-right
  /// better than top-bottom when the deltas are equal).
  static bool _horizontalFirstFor(double dx, double dy) {
    return dx.abs() >= dy.abs();
  }

  // Build a curved path from `a` to `b`. Straight line for pure
  // horizontal/vertical pairs; quadratic bezier through the orthogonal
  // elbow for diagonals. Matches what the sprite baker draws so the
  // runtime "you've been here" wash sits exactly on top of the baked
  // corridor.
  Path _orthogonalPath(Offset a, Offset b, bool horizontalFirst) {
    final path = Path()..moveTo(a.dx, a.dy);
    if (a.dx == b.dx || a.dy == b.dy) {
      path.lineTo(b.dx, b.dy);
      return path;
    }
    final elbow = horizontalFirst ? Offset(b.dx, a.dy) : Offset(a.dx, b.dy);
    path.quadraticBezierTo(elbow.dx, elbow.dy, b.dx, b.dy);
    return path;
  }

  // ---------------------------------------------------------------------------
  // Door arrows — chevron arrowheads sitting along each corridor at the
  // current room, pointing the way Numi would walk if the player taps that
  // corridor. Replaces the older circle-discs that had to land exactly on
  // the baked corridor cap; an arrow just hovers along the stub and reads
  // as direction, so small layout drift between baker and painter is
  // invisible. Skipped while Numi is mid-commit so the arrow doesn't sit
  // on top of an animating corridor.
  // ---------------------------------------------------------------------------

  void _paintDoorArrows(Canvas canvas) {
    if (revealNext) return;
    if (decoyPathProgress > 0) return;
    if (altExitPathProgress > 0) return;

    final idx = currentRoomIdx;
    if (idx < 0 || idx >= level.rooms.length) return;
    final room = level.rooms[idx];
    if (room.isExit) return;

    // Correct corridor — arrow along the first leg of the orthogonal path
    // toward the destination.
    final correct = _correctArrowData(room);
    if (correct != null) {
      _drawDoorArrow(canvas, correct.$1, correct.$2, consumed: false);
    }

    // Alternate-exit — straight stub in the (altDx, altDy) direction.
    // When this room has no `altExitRoom`, the altExit corridor is a
    // dead-end stub (tree-maze branch). Treat its "consumed" flag the
    // same way the decoy stub is treated so the kid sees explored
    // branches fade.
    final alt = room.altExit;
    if (alt != null) {
      final placed = _stubArrowData(Offset(room.x, room.y), alt.dx, alt.dy);
      if (placed != null) {
        final isStub = room.altExitRoom == null;
        _drawDoorArrow(
          canvas,
          placed.$1,
          placed.$2,
          consumed: isStub && altExitConsumed,
        );
      }
    }

    // Decoy — muted slate when already explored so the player can see at
    // a glance which door is "off the menu" without remembering.
    final decoy = room.decoy;
    if (decoy != null) {
      final placed = _stubArrowData(Offset(room.x, room.y), decoy.dx, decoy.dy);
      if (placed != null) {
        _drawDoorArrow(canvas, placed.$1, placed.$2, consumed: decoyConsumed);
      }
    }
  }

  /// Position + unit direction for the correct-exit arrow, mirroring the
  /// painter's elbow-choice rule (longest axis first). The arrow sits
  /// along the first leg, well inside the stub, so it floats over the
  /// baked corridor instead of needing to land on the elbow point.
  (Offset, Offset)? _correctArrowData(Room room) {
    final next = _doorDestination(room, useAltExit: false);
    if (next == null) return null;
    final dx = next.x - room.x;
    final dy = next.y - room.y;
    Offset dir;
    double legLen;
    if (dx == 0) {
      dir = Offset(0, dy.sign.toDouble());
      legLen = dy.abs();
    } else if (dy == 0) {
      dir = Offset(dx.sign.toDouble(), 0);
      legLen = dx.abs();
    } else if (_horizontalFirstFor(dx, dy)) {
      dir = Offset(dx.sign.toDouble(), 0);
      legLen = dx.abs();
    } else {
      dir = Offset(0, dy.sign.toDouble());
      legLen = dy.abs();
    }
    final reach = math.min(80.0, legLen * 0.55);
    final pos = Offset(room.x + dir.dx * reach, room.y + dir.dy * reach);
    return (pos, dir);
  }

  /// Position + unit direction for a stub-style arrow (altExit / decoy).
  /// The arrow floats partway along the stub so a player can read which
  /// way the corridor goes without it sitting at the very tip.
  (Offset, Offset)? _stubArrowData(Offset origin, double dx, double dy) {
    final len = math.sqrt(dx * dx + dy * dy);
    if (len <= 0) return null;
    final dir = Offset(dx / len, dy / len);
    final reach = math.min(80.0, len * 0.55);
    return (
      Offset(origin.dx + dir.dx * reach, origin.dy + dir.dy * reach),
      dir
    );
  }

  /// Triangular chevron pointing in [direction], centered at [center].
  /// A coral fill with deeper coral outline, plus a breathing halo ring
  /// that pulses out from the arrow tip so the eye registers "tap this
  /// way." Consumed (already-explored) decoys render in muted slate.
  void _drawDoorArrow(
    Canvas canvas,
    Offset center,
    Offset direction, {
    required bool consumed,
  }) {
    const arrowLen = 44.0; // back-to-tip distance
    const arrowHalfW = 20.0; // half-width at the back
    final perp = Offset(-direction.dy, direction.dx);
    final tip = center + direction * (arrowLen * 0.55);
    final backC = center - direction * (arrowLen * 0.45);
    final backL = backC + perp * arrowHalfW;
    final backR = backC - perp * arrowHalfW;
    // A small notch in the back creates the chevron silhouette.
    final notch = backC + direction * (arrowLen * 0.18);

    final body = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(backL.dx, backL.dy)
      ..lineTo(notch.dx, notch.dy)
      ..lineTo(backR.dx, backR.dy)
      ..close();

    if (consumed) {
      _doorDiscFill.color = AppColors.canvasLine.withValues(alpha: 0.30);
      canvas.drawPath(body, _doorDiscFill);
      _doorDiscBorder
        ..color = AppColors.canvasLine.withValues(alpha: 0.55)
        ..strokeWidth = 3;
      canvas.drawPath(body, _doorDiscBorder);
      return;
    }

    // Breathing halo at the tip — same crisp single-stroke ring the discs
    // used, just centered on the arrowhead instead of a circle. Keeps the
    // visual heartbeat that draws the eye to each door.
    final phase = pulse?.value ?? 0.0;
    final eased = Curves.easeInOutCubic.transform(phase);
    final ringR = 20 + eased * 12;
    final ringAlpha = (0.55 - eased * 0.45).clamp(0.0, 1.0);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.coral.withValues(alpha: ringAlpha);
    canvas.drawCircle(tip, ringR, ring);

    // Soft drop shadow offset down-corridor so the arrow reads as lifted.
    final shadowPath = body.shift(const Offset(0, 2.5));
    final shadow = Paint()
      ..style = PaintingStyle.fill
      ..color = AppColors.shadow.withValues(alpha: 0.18);
    canvas.drawPath(shadowPath, shadow);

    _doorDiscFill.color = AppColors.coral;
    canvas.drawPath(body, _doorDiscFill);
    _doorDiscBorder
      ..color = AppColors.coralDeep
      ..strokeWidth = 3;
    canvas.drawPath(body, _doorDiscBorder);
  }

  // ---------------------------------------------------------------------------
  // Checkpoint seals — numbered wax seals at each non-exit room. The exit
  // gets a saffron "FINISH" disc.
  // ---------------------------------------------------------------------------

  /// Paints the *state overlay* on top of each room — the baked sprite
  /// already provides the tan clearing disc, so this only adds the
  /// label, tick, or saffron exit star.
  void _paintCheckpoints(Canvas canvas) {
    for (var i = 0; i < level.rooms.length; i++) {
      final room = level.rooms[i];
      final stepsAhead = i - currentRoomIdx;
      // The immediate-next room's label is hidden until Numi commits so
      // the player doesn't get a free hint about which door is correct
      // (the baked tan clearing itself is visible, but without a number).
      if (!revealNext && stepsAhead == 1) continue;

      final fogged = stepsAhead > fogDepth;
      final isPast = i < currentRoomIdx;
      final isCurrent = i == currentRoomIdx;
      final alpha = fogged ? 0.18 : (isCurrent ? 1.0 : (isPast ? 0.85 : 0.55));

      if (room.isExit) {
        _paintExitMark(canvas, room, alpha);
      } else if (isCurrent) {
        _drawCheckpointLabel(canvas, room, '${i + 1}',
            color: AppColors.textOnPaper, alpha: alpha, fontSize: 24);
      } else if (isPast) {
        _paintPastTick(canvas, room, alpha);
      } else {
        _drawCheckpointLabel(canvas, room, '${i + 1}',
            color: AppColors.textOnPaperDim, alpha: alpha, fontSize: 14);
      }
    }
  }

  /// Three short strokes forming a moss-green tick, centered on the
  /// baked clearing. Marks "I walked through here" without redrawing the
  /// clearing.
  void _paintPastTick(Canvas canvas, Room room, double alpha) {
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..color = AppColors.success.withValues(alpha: alpha);
    final p1 = Offset(room.x - 9, room.y);
    final p2 = Offset(room.x - 2, room.y + 7);
    final p3 = Offset(room.x + 10, room.y - 6);
    canvas.drawLine(p1, p2, tick);
    canvas.drawLine(p2, p3, tick);
  }

  /// The exit room overlay — saffron disc with a star glyph painted on
  /// top of the baked tan clearing so the goal pops against the trail.
  void _paintExitMark(Canvas canvas, Room room, double alpha) {
    const radius = 32.0;
    _checkpointShadow.color = AppColors.shadow.withValues(alpha: 0.30 * alpha);
    canvas.drawCircle(
      Offset(room.x + 2, room.y + 4),
      radius + 2,
      _checkpointShadow,
    );
    _checkpointFill.color = AppColors.saffron.withValues(alpha: alpha);
    canvas.drawCircle(Offset(room.x, room.y), radius, _checkpointFill);
    _checkpointBorder
      ..color = AppColors.saffronDeep.withValues(alpha: alpha)
      ..strokeWidth = 4;
    canvas.drawCircle(Offset(room.x, room.y), radius, _checkpointBorder);
    _drawCheckpointLabel(canvas, room, '★',
        color: AppColors.paper, alpha: alpha, fontSize: 32);
  }

  void _drawCheckpointLabel(
    Canvas canvas,
    Room room,
    String label, {
    required Color color,
    required double alpha,
    required double fontSize,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: AppText.numeralLarge.copyWith(
          fontSize: fontSize,
          color: color.withValues(alpha: alpha),
          fontWeight: FontWeight.w700,
          height: 1.0,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(room.x - tp.width / 2, room.y - tp.height / 2),
    );
  }

  // Note: the player marker used to paint a coral compass-diamond here.
  // Numi is now rendered as a kid-explorer sprite by MazeView on top of
  // this painter, so the painter no longer draws Numi at all.

  @override
  bool shouldRepaint(covariant MazePainter old) {
    return old.level.id != level.id ||
        old.currentRoomIdx != currentRoomIdx ||
        old.playerPos != playerPos ||
        old.wrongPathProgress != wrongPathProgress ||
        old.decoyPathProgress != decoyPathProgress ||
        old.altExitPathProgress != altExitPathProgress ||
        old.fogDepth != fogDepth ||
        old.cameraZoom != cameraZoom ||
        old.revealNext != revealNext ||
        old.decoyConsumed != decoyConsumed ||
        old.altExitConsumed != altExitConsumed ||
        old.trapConsumed != trapConsumed ||
        old.pulse != pulse;
  }
}
