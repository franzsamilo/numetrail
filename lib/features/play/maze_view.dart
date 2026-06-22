import 'package:flutter/widgets.dart';

import '../../core/types/level.dart';
import '../../design/colors.dart';
import '../../ui/widgets/numi_mascot.dart';
import 'maze_painter.dart';

/// Thin wrapper around [MazePainter] driven by the parent's continuous
/// player position. The parent (PlayScreen) owns the game loop and computes
/// Numi's coordinates each frame; this widget just paints whatever it's
/// handed.
///
/// No more tap-doors here — junctions are surfaced as proximity popups now,
/// not Positioned chips.
class MazeView extends StatelessWidget {
  const MazeView({
    super.key,
    required this.level,
    required this.currentRoomIdx,
    required this.playerPos,
    this.wrongPathProgress = 0.0,
    this.decoyPathProgress = 0.0,
    this.altExitPathProgress = 0.0,
    this.fogDepth = 1,
    this.cameraZoom = 2.9,
    this.revealNext = false,
    this.decoyConsumed = false,
    this.altExitConsumed = false,
    this.trapConsumed = false,
    this.traversedRoomIds = const <String>[],
    this.pulse,
    this.numiMood = NumiMood.happy,
  });

  /// Ordered list of room ids Numi has walked through. Drives the
  /// inked-in path wash so the kid can see their journey trailing
  /// behind them.
  final List<String> traversedRoomIds;

  /// Long-running 0..1..0 animation that drives the door-disc breathing.
  /// Forwarded straight to [MazePainter]. Null disables the pulse.
  final Animation<double>? pulse;

  /// Numi's current mood — drives his expression/reaction sprite. The
  /// walk state is detected internally and overrides this when moving.
  final NumiMood numiMood;

  final Level level;
  final int currentRoomIdx;

  /// Numi's position in canvas coordinates.
  final Offset playerPos;

  /// 0..1 — drives the red tint on the trap stub while Numi commits to it.
  final double wrongPathProgress;

  /// 0..1 — drives the red tint on the decoy corridor while Numi commits to
  /// it.
  final double decoyPathProgress;

  /// 0..1 — drives the coral tint on the alt-exit corridor while Numi
  /// commits to it.
  final double altExitPathProgress;

  /// How many rooms ahead of the current one are visible. Past that, painter
  /// renders them with very low opacity.
  final int fogDepth;

  /// Camera-follow zoom factor. 1.0 = no zoom (whole canvas visible).
  final double cameraZoom;

  /// When true the painter draws the full current corridor and the next-room
  /// disc; when false it hides both so the correct exit reads identically
  /// to the decoy from the junction.
  final bool revealNext;

  /// Whether the player has already explored this room's decoy / altExit
  /// stub / trap and walked back. Drives a muted slate tint on the
  /// corresponding arrow so the kid can see which dead-ends are spent.
  final bool decoyConsumed;
  final bool altExitConsumed;
  final bool trapConsumed;

  /// Most-representative ground colour for each level theme — used as a
  /// flat fill underneath the sprite so the viewport is never empty
  /// (sky-blue) when the sprite letterboxes.
  Color _baseTone(int levelId) {
    if (levelId == 22) return const Color(0xFF8E8479); // rock — cave
    if (levelId == 23) return const Color(0xFF5FA34C); // deep grass — mountain
    return const Color(0xFF8FCB6F); // meadow — everything else
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final widgetW = constraints.maxWidth;
          final widgetH = constraints.maxHeight;
          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // Flat themed colour fills the whole viewport so the screen
              // is never letterboxed when the sprite is letterboxed at
              // overview zoom. Picks the most representative ground
              // colour for the level's theme.
              Positioned.fill(
                child: ColoredBox(color: _baseTone(level.id)),
              ),
              // Pre-rendered themed sprite — the static world (meadow,
              // forest, cave, mountain) drawn once and stretched to
              // match the maze canvas + camera transform.
              Positioned.fill(
                child: _LevelWorldSprite(
                  levelId: level.id,
                  canvasW: level.canvas.width,
                  canvasH: level.canvas.height,
                  cameraZoom: cameraZoom,
                  playerPos: playerPos,
                ),
              ),
              Positioned.fill(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: MazePainter(
                    level: level,
                    currentRoomIdx: currentRoomIdx,
                    playerPos: playerPos,
                    wrongPathProgress: wrongPathProgress,
                    decoyPathProgress: decoyPathProgress,
                    altExitPathProgress: altExitPathProgress,
                    fogDepth: fogDepth,
                    cameraZoom: cameraZoom,
                    revealNext: revealNext,
                    decoyConsumed: decoyConsumed,
                    altExitConsumed: altExitConsumed,
                    trapConsumed: trapConsumed,
                    traversedRoomIds: traversedRoomIds,
                    pulse: pulse,
                  ),
                ),
              ),
              // Numi sprite — positioned at the screen-space pixel that
              // corresponds to playerPos under the same BoxFit + camera
              // transform the painter uses. Scaled with the camera zoom
              // so he looks bigger in walking view than in overview.
              _NumiOverlay(
                playerPos: playerPos,
                canvasW: level.canvas.width,
                canvasH: level.canvas.height,
                cameraZoom: cameraZoom,
                widgetW: widgetW,
                widgetH: widgetH,
                mood: numiMood,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Renders Numi at the right screen pixel for the current camera. Tracks
/// the player position so when the auto-walk controller drives Numi
/// between rooms, the widget moves with him in real time.
class _NumiOverlay extends StatefulWidget {
  const _NumiOverlay({
    required this.playerPos,
    required this.canvasW,
    required this.canvasH,
    required this.cameraZoom,
    required this.widgetW,
    required this.widgetH,
    required this.mood,
  });

  final Offset playerPos;
  final double canvasW;
  final double canvasH;
  final double cameraZoom;
  final double widgetW;
  final double widgetH;
  final NumiMood mood;

  @override
  State<_NumiOverlay> createState() => _NumiOverlayState();
}

class _NumiOverlayState extends State<_NumiOverlay> {
  bool _facingRight = true;
  bool _walking = false;
  DateTime _lastMove = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void didUpdateWidget(covariant _NumiOverlay old) {
    super.didUpdateWidget(old);
    final dx = widget.playerPos.dx - old.playerPos.dx;
    final dy = widget.playerPos.dy - old.playerPos.dy;
    final moved = dx.abs() > 0.1 || dy.abs() > 0.1;
    if (moved) {
      if (dx.abs() > 0.5) {
        _facingRight = dx >= 0;
      }
      _walking = true;
      _lastMove = DateTime.now();
    } else {
      // Auto-stop walking if no movement for 220 ms.
      if (_walking &&
          DateTime.now().difference(_lastMove).inMilliseconds > 220) {
        _walking = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mirror the painter's BoxFit.contain + camera-follow transform to
    // convert (playerPos in canvas units) → (pixel on widget).
    final cw = widget.canvasW;
    final ch = widget.canvasH;
    final boxFitScale = (widget.widgetW / cw) < (widget.widgetH / ch)
        ? widget.widgetW / cw
        : widget.widgetH / ch;
    final boxFitDx = (widget.widgetW - cw * boxFitScale) / 2;
    final boxFitDy = (widget.widgetH - ch * boxFitScale) / 2;
    final zoom = widget.cameraZoom <= 0 ? 1.0 : widget.cameraZoom;
    final halfW = cw / (2 * zoom);
    final halfH = ch / (2 * zoom);
    final camX = widget.playerPos.dx.clamp(halfW, cw - halfW);
    final camY = widget.playerPos.dy.clamp(halfH, ch - halfH);
    final screenX =
        boxFitDx + boxFitScale * (cw / 2 + zoom * (widget.playerPos.dx - camX));
    final screenY =
        boxFitDy + boxFitScale * (ch / 2 + zoom * (widget.playerPos.dy - camY));

    // Numi's logical canvas-space height (~80 units). Scale into widget
    // pixels via boxFit + zoom so he grows in walking view, shrinks in
    // overview.
    final numiH = 90 * boxFitScale * zoom;
    final numiW = numiH;

    // Place Numi so his feet (~93 % down the sprite) land on screenY.
    final left = screenX - numiW / 2;
    final top = screenY - numiH * 0.86;

    return Positioned(
      left: left,
      top: top,
      width: numiW,
      height: numiH,
      child: IgnorePointer(
        child: NumiMascot(
          size: numiH,
          mood: widget.mood,
          walking: _walking,
          facingRight: _facingRight,
        ),
      ),
    );
  }
}

/// The themed world sprite, transformed to match the MazePainter's
/// BoxFit.contain + camera-zoom transform so the meadow scrolls with
/// Numi when the camera is in walking mode.
///
/// The sprite is authored at [_kSpriteOversize] × the maze canvas in
/// each dimension, with the maze area centered. We display it at the
/// same oversize and offset by half a canvas back so the maze
/// coordinate space (0..cw, 0..ch) still aligns with the painter, while
/// the sprite extends `(spriteOversize - 1) / 2` canvas-units beyond
/// each edge — enough background to cover any letterbox at overview
/// zoom and any camera pan at walking zoom.
class _LevelWorldSprite extends StatelessWidget {
  const _LevelWorldSprite({
    required this.levelId,
    required this.canvasW,
    required this.canvasH,
    required this.cameraZoom,
    required this.playerPos,
  });

  final int levelId;
  final double canvasW;
  final double canvasH;
  final double cameraZoom;
  final Offset playerPos;

  /// Must match `_spriteOversize` in tools/render_maze_sprite.dart. If
  /// you change it there, change it here, or the sprite will misalign
  /// with the painter's room coordinates.
  static const double _kSpriteOversize = 2.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final widgetW = constraints.maxWidth;
        final widgetH = constraints.maxHeight;
        if (widgetW <= 0 || widgetH <= 0) {
          return const SizedBox.shrink();
        }
        final boxFitScale = (widgetW / canvasW) < (widgetH / canvasH)
            ? widgetW / canvasW
            : widgetH / canvasH;
        final boxFitDx = (widgetW - canvasW * boxFitScale) / 2;
        final boxFitDy = (widgetH - canvasH * boxFitScale) / 2;

        // Camera-follow clamps the camera so the view never reveals empty
        // space outside the canvas — match what MazePainter does so the
        // sprite stays aligned with the painted paths.
        final halfW = canvasW / (2 * cameraZoom);
        final halfH = canvasH / (2 * cameraZoom);
        final camX = playerPos.dx.clamp(halfW, canvasW - halfW);
        final camY = playerPos.dy.clamp(halfH, canvasH - halfH);

        // The sprite is authored at 2× canvas size with the maze at the
        // centre — so its corners in canvas coordinates are
        // (-padX, -padY) and (canvasW + padX, canvasH + padY).
        final padX = (canvasW * _kSpriteOversize - canvasW) / 2;
        final padY = (canvasH * _kSpriteOversize - canvasH) / 2;

        // Convert canvas → widget pixel for the painter's camera-follow
        // transform. This is the same equation MazePainter applies in
        // [paint], inlined so the sprite lands on the exact pixels the
        // painted geometry uses.
        double canvasToWidgetX(double cx) =>
            boxFitDx + boxFitScale * (canvasW / 2 + cameraZoom * (cx - camX));
        double canvasToWidgetY(double cy) =>
            boxFitDy + boxFitScale * (canvasH / 2 + cameraZoom * (cy - camY));

        final left = canvasToWidgetX(-padX);
        final top = canvasToWidgetY(-padY);
        final right = canvasToWidgetX(canvasW + padX);
        final bottom = canvasToWidgetY(canvasH + padY);
        final spritePixelW = right - left;
        final spritePixelH = bottom - top;

        return ClipRect(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: <Widget>[
              Positioned(
                left: left,
                top: top,
                width: spritePixelW,
                height: spritePixelH,
                child: Image.asset(
                  'assets/sprites/level_${levelId}_world.png',
                  fit: BoxFit.fill,
                  gaplessPlayback: true,
                  errorBuilder: (context, _, __) => Image.asset(
                    'assets/sprites/maze_world.png',
                    fit: BoxFit.fill,
                    gaplessPlayback: true,
                    errorBuilder: (context, __, ___) => Container(
                      color: AppColors.meadow,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
