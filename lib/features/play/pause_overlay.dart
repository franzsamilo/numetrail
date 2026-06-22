import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/audio_provider.dart';
import '../../state/player_provider.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/codex_card.dart';

/// Paused overlay — dim background + a CodexCard with Resume / Restart /
/// Exit, plus toggles for music and SFX. While open, the play screen's
/// `_canPickCorridor` returns false so the game underneath is frozen.
class PauseOverlay extends ConsumerWidget {
  const PauseOverlay({
    super.key,
    required this.onResume,
    required this.onRestart,
    required this.onExit,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final music = ref.watch(playerProvider.select((p) => p.audioMusic));
    final sfx = ref.watch(playerProvider.select((p) => p.audioSfx));
    final audio = ref.read(audioServiceProvider);

    return Container(
      color: AppColors.canvas.withValues(alpha: 0.86),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: SingleChildScrollView(
        child: CodexCard(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                'PAUSED',
                style: AppText.monoLabel.copyWith(color: AppColors.coral),
              ),
              const SizedBox(height: 8),
              Text(
                'Take a breath.',
                style: AppText.headlineSmall
                    .copyWith(color: AppColors.textOnPaper),
              ),
              const SizedBox(height: 18),
              BrassButton(label: 'Resume', onPressed: onResume),
              const SizedBox(height: 10),
              BrassButton(label: 'Restart Level', onPressed: onRestart),
              const SizedBox(height: 10),
              BrassButton(label: 'Exit to Levels', onPressed: onExit),
              const SizedBox(height: 18),
              _ToggleRow(
                label: 'Music',
                value: music,
                onChanged: (on) {
                  HapticFeedback.selectionClick();
                  ref.read(playerProvider.notifier).setAudioMusic(on);
                  audio.setMusicEnabled(on);
                },
              ),
              const SizedBox(height: 8),
              _ToggleRow(
                label: 'Sounds',
                value: sfx,
                onChanged: (on) {
                  HapticFeedback.selectionClick();
                  ref.read(playerProvider.notifier).setAudioSfx(on);
                  audio.setSfxEnabled(on);
                },
              ),
            ],
          ),
        ).animate().fadeIn(duration: 220.ms).scale(
              begin: const Offset(0.94, 0.94),
              end: const Offset(1, 1),
              duration: 240.ms,
              curve: Curves.easeOutCubic,
            ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: '$label ${value ? "on" : "off"}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  label,
                  style: AppText.body
                      .copyWith(color: AppColors.textOnPaper, fontSize: 16),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                curve: Curves.easeOut,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: value ? AppColors.success : AppColors.canvasMuted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.canvasLine, width: 2),
                ),
                child: Text(
                  value ? 'ON' : 'OFF',
                  style: AppText.monoLabel.copyWith(
                    color: value ? AppColors.paper : AppColors.textOnPaper,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
