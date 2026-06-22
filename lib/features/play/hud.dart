import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/types/level.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/session_provider.dart';

/// Slim top strip on the play screen: level name on the left, a row of
/// checkpoint dots in the middle showing the player's position in the
/// maze, elapsed time on the right.
///
/// Rank / compass / glyph counter were dropped from the original spec HUD —
/// the cohort needs the screen to read as a math game, not a research console.
class Hud extends ConsumerWidget {
  const Hud({
    super.key,
    this.level,
    this.starsEarned = 0,
    this.streak = 0,
    this.floating = false,
  });

  /// Optional level — when provided we show the checkpoint progress strip.
  final Level? level;

  /// Stars accumulated this run. Displayed as "★ N" next to the timer.
  final int starsEarned;

  /// Current correct-streak (resets on wrong). Renders a small chip
  /// from ×2 upward so the player feels the chain.
  final int streak;

  /// When true, the HUD draws on a translucent pill that floats over the
  /// maze (used inside the play screen). Otherwise, it draws as a flat
  /// strip with a divider line at the bottom (used by test screens).
  final bool floating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startedAt = ref.watch(sessionProvider.select((s) => s.startedAt));
    final currentRoomId =
        ref.watch(sessionProvider.select((s) => s.currentRoomId));

    final levelName = level?.name ?? 'Math Game';
    final progress = _checkpointProgress(level, currentRoomId);

    final decoration = floating
        ? BoxDecoration(
            color: AppColors.paper.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.canvasLine, width: 2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: AppColors.shadow,
                offset: Offset(0, 3),
                blurRadius: 0,
              ),
            ],
          )
        : const BoxDecoration(
            color: AppColors.canvas,
            border: Border(
              bottom: BorderSide(color: AppColors.canvasLine, width: 1),
            ),
          );
    final padding = floating
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 18, vertical: 8);

    return SafeArea(
      bottom: false,
      child: Padding(
        // Floating HUD sits BELOW the pause / zoom buttons so it can use
        // the full width without colliding with them.
        padding: floating
            ? const EdgeInsets.fromLTRB(20, 76, 20, 0)
            : EdgeInsets.zero,
        child: Container(
          height: floating ? 48 : 60,
          padding: padding,
          decoration: decoration,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (!floating) ...<Widget>[
                Flexible(
                  flex: 3,
                  child: Text(
                    levelName.toUpperCase(),
                    style: AppText.monoLabel.copyWith(
                      color: AppColors.textOnCanvas,
                      fontSize: 12,
                      letterSpacing: 1.4,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              if (progress != null) ...<Widget>[
                if (!floating) const SizedBox(width: 12),
                _CheckpointStrip(
                  total: progress.total,
                  current: progress.current,
                ),
                const SizedBox(width: 12),
              ],
              if (!floating && streak >= 2) ...<Widget>[
                _StreakChip(streak: streak),
                const SizedBox(width: 10),
              ],
              if (!floating && starsEarned > 0) ...<Widget>[
                _StarTally(count: starsEarned),
                const SizedBox(width: 10),
              ],
              _HudTimer(startedAt: startedAt),
            ],
          ),
        ),
      ),
    );
  }

  /// Total non-exit checkpoints + current index, or null if we can't
  /// figure out where the player is.
  _Progress? _checkpointProgress(Level? level, String? currentRoomId) {
    if (level == null || currentRoomId == null) return null;
    final idx = level.rooms.indexWhere((r) => r.id == currentRoomId);
    if (idx < 0) return null;
    return _Progress(current: idx, total: level.checkpoints.length);
  }
}

class _Progress {
  const _Progress({required this.current, required this.total});
  final int current;
  final int total;
}

/// A row of small dots — one per non-exit checkpoint. Past checkpoints
/// are filled coral; the current is filled coral with a ring; future
/// checkpoints are hollow.
class _CheckpointStrip extends StatelessWidget {
  const _CheckpointStrip({required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < total; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 8),
            _Dot(state: _stateFor(i)),
          ],
        ],
      ),
    );
  }

  _DotState _stateFor(int i) {
    if (i < current) return _DotState.past;
    if (i == current) return _DotState.current;
    return _DotState.future;
  }
}

enum _DotState { past, current, future }

/// Saffron star + count, next to the timer.
class _StarTally extends StatelessWidget {
  const _StarTally({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Stars earned $count',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.saffron.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: AppColors.canvasLine.withValues(alpha: 0.55), width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const IconStar(),
            const SizedBox(width: 4),
            Text(
              '$count',
              style: AppText.numeral.copyWith(
                color: AppColors.textOnCanvas,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cartoon "×N" streak chip — appears at streak ≥ 2, gets warmer as it
/// climbs.
class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});
  final int streak;

  @override
  Widget build(BuildContext context) {
    final color = streak >= 5
        ? AppColors.coralDeep
        : streak >= 3
            ? AppColors.coral
            : AppColors.saffronDeep;
    return Semantics(
      label: 'Streak times $streak',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color, width: 1.5),
        ),
        child: Text(
          '×$streak',
          style: AppText.numeral.copyWith(
            color: color,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}

/// Tiny CustomPainter star (saffron + ink outline). Kept inline so the
/// HUD doesn't drag a whole vector-asset pipeline.
class IconStar extends StatelessWidget {
  const IconStar({super.key, this.size = 14});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _StarIconPainter(),
    );
  }
}

class _StarIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;
    final r = w / 2;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final isOuter = i.isEven;
      final rr = isOuter ? r : r * 0.42;
      final a = -3.14159 / 2 + (i * 3.14159 / 5);
      final p = Offset(cx + rr * math.cos(a), cy + rr * math.sin(a));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = AppColors.saffron);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.canvasLine,
    );
  }

  @override
  bool shouldRepaint(_StarIconPainter old) => false;
}

class _Dot extends StatelessWidget {
  const _Dot({required this.state});
  final _DotState state;

  @override
  Widget build(BuildContext context) {
    switch (state) {
      case _DotState.past:
        return Container(
          width: 9,
          height: 9,
          decoration: const BoxDecoration(
            color: AppColors.coral,
            shape: BoxShape.circle,
          ),
        );
      case _DotState.current:
        return Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.coral,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.coralDeep,
              width: 2,
            ),
          ),
        );
      case _DotState.future:
        return Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: AppColors.canvasMuted,
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.canvasLine,
              width: 1,
            ),
          ),
        );
    }
  }
}

/// Owns a `Timer.periodic` so the rest of the HUD doesn't tick.
class _HudTimer extends StatefulWidget {
  const _HudTimer({required this.startedAt});

  final int startedAt;

  @override
  State<_HudTimer> createState() => _HudTimerState();
}

class _HudTimerState extends State<_HudTimer> {
  Timer? _ticker;
  // Local tick counter — incremented once per `Timer.periodic` callback.
  // We display this directly rather than reading `DateTime.now()` so the
  // widget is testable without leaking real wall-clock time into pumpAndSettle.
  int _ticks = 0;
  int _baseTicksAtStartedAt = 0;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (widget.startedAt == 0) return; // session not started yet
      setState(() => _ticks += 1);
    });
  }

  @override
  void didUpdateWidget(covariant _HudTimer old) {
    super.didUpdateWidget(old);
    if (old.startedAt != widget.startedAt) {
      setState(() {
        _ticks = 0;
        _baseTicksAtStartedAt = 0;
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String _format(int secs) {
    final s = secs < 0 ? 0 : secs;
    final mm = (s ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final secs = widget.startedAt == 0 ? 0 : _ticks - _baseTicksAtStartedAt;
    return Semantics(
      label: 'Elapsed time ${_format(secs)}',
      child: Text(
        _format(secs),
        style: AppText.numeral.copyWith(
          color: AppColors.coral,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
