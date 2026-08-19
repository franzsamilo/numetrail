import 'dart:async';

import 'package:flutter/material.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart' as yt;

import '../../core/content/lesson_videos.dart';
import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';

/// Video lesson screen — shown before each maze level or on replay.
///
/// Plays the YouTube clip mapped to [group] in `kGroupLessons`. The
/// Continue button is locked for first-time viewers until either:
/// - the player has watched ≥ 90% of the video, or
/// - `onEnded` fires, or
/// - the user opens the video on external YouTube app/browser.
///
/// On replay (already watched), the Continue button remains enabled permanently,
/// ensuring replaying never locks out the levels or game progress.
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
  bool _isReplay = false;
  bool _hasError = false;

  static const double _unlockThreshold = 0.9;

  @override
  void initState() {
    super.initState();
    final videoId = lessonVideoForGroup(widget.group);

    // If the player has already watched this group's lesson, unlock now & mark as replay mode.
    final alreadyWatched =
        ref.read(playerProvider).groupsLessonsWatched.contains(widget.group);
    _unlocked = alreadyWatched;
    _isReplay = alreadyWatched;

    if (videoId != null) {
      _controller = yt.YoutubePlayerController(
        initialVideoId: videoId,
        flags: const yt.YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          enableCaption: true,
          forceHD: false,
          useHybridComposition: true,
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

    if (c.value.hasError) {
      if (!_hasError) {
        setState(() {
          _hasError = true;
          _unlocked = true;
        });
        _markWatched();
      }
      return;
    }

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
    if (_unlocked &&
        ref.read(playerProvider).groupsLessonsWatched.contains(widget.group)) {
      return;
    }
    ref.read(playerProvider.notifier).markGroupLessonWatched(widget.group);
    if (mounted) {
      setState(() => _unlocked = true);
    }
  }

  Future<void> _openExternalYouTube(String videoId) async {
    final uri = Uri.parse('https://www.youtube.com/watch?v=$videoId');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        final webUri = Uri.parse('https://youtu.be/$videoId');
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[LessonScreen] Failed to launch external YouTube: $e');
    }
    _markWatched();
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

    // No video registered: skip player chrome.
    if (videoId == null || _controller == null) {
      return _buildShell(
        videoBlock: _MissingVideoPlaceholder(group: widget.group),
        title: title,
        videoId: videoId,
      );
    }

    // Embed error fallback
    if (_hasError) {
      return _buildShell(
        videoBlock: _EmbedErrorPlaceholder(
          onOpenYouTube: () => _openExternalYouTube(videoId),
        ),
        title: title,
        videoId: videoId,
      );
    }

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
        videoId: videoId,
      ),
    );
  }

  Widget _buildShell({
    required Widget videoBlock,
    required String title,
    required String? videoId,
  }) {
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      BackLink(
                        label: '←  back to levels',
                        onTap: () => context.go('/codex'),
                      ),
                      if (_isReplay)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color:
                                    AppColors.success.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            'REPLAY MODE · UNLOCKED',
                            style: AppText.monoLabel.copyWith(
                              color: AppColors.success,
                              fontSize: 10,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'LESSON · ${widget.group.toUpperCase()}',
                    style: AppText.monoLabel,
                  ),
                  const SizedBox(height: 4),
                  Text(title, style: AppText.headlineSmall),
                  const SizedBox(height: 14),
                  Expanded(child: Center(child: videoBlock)),
                  if (videoId != null && !_hasError) ...<Widget>[
                    const SizedBox(height: 8),
                    Center(
                      child: GestureDetector(
                        onTap: () => _openExternalYouTube(videoId),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(Icons.open_in_new,
                                  size: 14, color: AppColors.textOnCanvasDim),
                              const SizedBox(width: 6),
                              Text(
                                'Watch on YouTube App / Browser',
                                style: AppText.monoLabel.copyWith(
                                  color: AppColors.textOnCanvasDim,
                                  fontSize: 11,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  _ContinueBlock(
                    unlocked: _unlocked,
                    group: widget.group,
                    isReplay: _isReplay,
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

class _EmbedErrorPlaceholder extends StatelessWidget {
  const _EmbedErrorPlaceholder({required this.onOpenYouTube});

  final VoidCallback onOpenYouTube;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.canvasMuted,
        border: Border.all(color: AppColors.canvasLine, width: 1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            'YouTube Embed Unavailable',
            style: AppText.headlineSmall.copyWith(fontSize: 20),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            "The embedded player couldn't load on this device or network. Tap below to watch directly on YouTube.",
            style: AppText.body.copyWith(color: AppColors.textOnCanvasDim),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          BrassButton(
            label: 'Open YouTube Video ↗',
            onPressed: onOpenYouTube,
          ),
        ],
      ),
    );
  }
}

class _ContinueBlock extends StatelessWidget {
  const _ContinueBlock({
    required this.unlocked,
    required this.group,
    required this.isReplay,
  });

  final bool unlocked;
  final String group;
  final bool isReplay;

  @override
  Widget build(BuildContext context) {
    final label = isReplay
        ? 'Back to Levels →'
        : (unlocked ? 'Pick a Level →' : 'Watch the lesson first');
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
