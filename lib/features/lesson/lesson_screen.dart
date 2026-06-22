import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart' as yt;

import '../../core/content/lesson_videos.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';

/// Video lesson screen — shown before each maze level.
///
/// Plays the YouTube clip mapped to [levelId] in `kLessonVideos`. The
/// Continue button is locked until either:
/// - the player has watched ≥ 90% of the video, or
/// - `onEnded` fires.
///
/// Once the threshold is hit, the level is recorded in
/// `PlayerState.lessonsWatched` and the Continue button enables. The router
/// uses that field to skip this screen on subsequent plays.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.group});

  /// 'as' or 'md'.
  final String group;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  yt.YoutubePlayerController? _controller;
  Timer? _progressPoll;
  bool _unlocked = false;
  bool _ready = false;

  static const double _unlockThreshold = 0.9;

  @override
  void initState() {
    super.initState();
    final videoId = lessonVideoForGroup(widget.group);

    // If the player has already watched this group's lesson, unlock now.
    final alreadyWatched =
        ref.read(playerProvider).groupsLessonsWatched.contains(widget.group);
    _unlocked = alreadyWatched;

    if (videoId != null) {
      _controller = yt.YoutubePlayerController(
        initialVideoId: videoId,
        flags: const yt.YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          enableCaption: true,
          forceHD: false,
        ),
      );
      _controller!.addListener(_onPlayerEvent);
    } else {
      // No video available — let the player continue without watching.
      _unlocked = true;
    }
  }

  void _onPlayerEvent() {
    final c = _controller;
    if (c == null) return;
    if (!c.value.isReady) return;
    if (!_ready) setState(() => _ready = true);

    _progressPoll ??= Timer.periodic(const Duration(seconds: 1), (_) {
      _checkProgress();
    });

    // `onEnded` analogue — when playerState transitions to ended, force unlock.
    if (c.value.playerState == yt.PlayerState.ended && !_unlocked) {
      _markWatched();
    }
  }

  void _checkProgress() {
    final c = _controller;
    if (c == null) return;
    if (_unlocked) return;
    final pos = c.value.position;
    final dur = c.metadata.duration;
    if (dur.inMilliseconds <= 0) return;
    final ratio = pos.inMilliseconds / dur.inMilliseconds;
    if (ratio >= _unlockThreshold) _markWatched();
  }

  void _markWatched() {
    if (_unlocked) return;
    ref.read(playerProvider.notifier).markGroupLessonWatched(widget.group);
    setState(() => _unlocked = true);
  }

  @override
  void dispose() {
    _progressPoll?.cancel();
    _controller?.removeListener(_onPlayerEvent);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videoId = lessonVideoForGroup(widget.group);
    final title = lessonTitleForGroup(widget.group);

    // No video: skip the YoutubePlayerBuilder entirely — it can't accept a
    // null controller, and the placeholder doesn't need any player chrome.
    if (videoId == null || _controller == null) {
      return _buildShell(
        videoBlock: _MissingVideoPlaceholder(group: widget.group),
        title: title,
      );
    }

    // `YoutubePlayerBuilder` is the only way to get a working fullscreen
    // toggle out of `youtube_player_flutter` — the bare `YoutubePlayer`
    // widget doesn't handle the orientation change. When the user taps
    // the fullscreen button (added via topActions below), the player
    // takes over the entire screen until they tap it again.
    return yt.YoutubePlayerBuilder(
      player: yt.YoutubePlayer(
        controller: _controller!,
        showVideoProgressIndicator: true,
        progressIndicatorColor: AppColors.coral,
        progressColors: const yt.ProgressBarColors(
          playedColor: AppColors.coral,
          handleColor: AppColors.coral,
          bufferedColor: AppColors.cream100,
          backgroundColor: AppColors.canvasLine,
        ),
        // Top-right cluster: just a fullscreen toggle — keeps the player
        // chrome minimal for younger players while still letting them
        // expand the video when they want a bigger screen.
        topActions: <Widget>[
          const Spacer(),
          GestureDetector(
            onTap: () => _controller!.toggleFullScreenMode(),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.all(8),
              child: Icon(
                Icons.fullscreen,
                color: AppColors.paper,
                size: 28,
              ),
            ),
          ),
        ],
      ),
      builder: (context, player) => _buildShell(
        videoBlock: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.canvasMuted,
              border: Border.all(color: AppColors.canvasLine, width: 1),
            ),
            child: player,
          ),
        ),
        title: title,
      ),
    );
  }

  Widget _buildShell({required Widget videoBlock, required String title}) {
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BackLink(
                    label: '←  back to levels',
                    onTap: () => context.go('/codex'),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'LESSON · ${widget.group.toUpperCase()}',
                    style: AppText.monoLabel,
                  ),
                  const SizedBox(height: 8),
                  Text(title, style: AppText.headlineSmall),
                  const SizedBox(height: 16),
                  Expanded(child: Center(child: videoBlock)),
                  const SizedBox(height: 14),
                  _ContinueBlock(
                    unlocked: _unlocked,
                    group: widget.group,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MissingVideoPlaceholder extends StatelessWidget {
  const _MissingVideoPlaceholder({required this.group});

  final String group;

  @override
  Widget build(BuildContext context) {
    final label = group == 'as' ? 'Add & Subtract' : 'Multiply & Divide';
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AppColors.canvasMuted,
        border: Border.all(color: AppColors.canvasLine, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'No lesson yet',
            style: AppText.headlineSmall.copyWith(fontSize: 22),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            "The $label video is still being prepared. Continue to the maze.",
            style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _ContinueBlock extends StatelessWidget {
  const _ContinueBlock({required this.unlocked, required this.group});

  final bool unlocked;
  final String group;

  @override
  Widget build(BuildContext context) {
    final label = unlocked ? 'Pick a Level →' : 'Watch the lesson first';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (!unlocked)
          Text(
            'WATCH AT LEAST 90% TO UNLOCK',
            style: AppText.monoLabel.copyWith(
              color: AppColors.textOnCanvasDim,
              fontSize: 11,
            ),
            textAlign: TextAlign.center,
          ).animate(onPlay: (c) => c.repeat(reverse: true)).fadeIn(
                duration: 1200.ms,
                curve: Curves.easeInOutCubic,
              ),
        if (!unlocked) const SizedBox(height: 8),
        Center(
          child: BrassButton(
            label: label,
            enabled: unlocked,
            onPressed:
                unlocked ? () => context.go('/codex/group/$group') : null,
          ),
        ),
      ],
    );
  }
}
