import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/auth_provider.dart';
import '../../state/player_provider.dart';

/// Small avatar + name chip used in screen headers. Tap → /profile.
///
/// Falls back to a coral disc with the first letter of the name when no
/// Google avatar URL is available (or it fails to load).
class ProfileChip extends ConsumerWidget {
  const ProfileChip({super.key, this.compact = false});

  /// When true, hides the name label and only shows the avatar disc. Use in
  /// tight headers.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final name = ref.watch(playerProvider.select((p) => p.name));
    if (!auth.hasSession) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: 'Profile, ${name.isEmpty ? "set name" : name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          context.go('/profile');
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _Avatar(auth: auth, name: name),
            if (!compact) ...<Widget>[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  name.isEmpty ? 'set name' : name,
                  style: AppText.numeral.copyWith(
                    color: AppColors.textOnCanvas,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.auth, required this.name});

  final AuthState auth;
  final String name;

  String get _initial {
    final source =
        name.isNotEmpty ? name : (auth.displayName ?? auth.email ?? '?');
    final trimmed = source.trim();
    if (trimmed.isEmpty) return '?';
    return trimmed.substring(0, 1).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = auth.avatarUrl;
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          url,
          width: 32,
          height: 32,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _FallbackInitial(initial: _initial),
        ),
      );
    }
    return _FallbackInitial(initial: _initial);
  }
}

class _FallbackInitial extends StatelessWidget {
  const _FallbackInitial({required this.initial});

  final String initial;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.coral,
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: AppText.numeral.copyWith(
          color: AppColors.paper,
          fontWeight: FontWeight.w700,
          fontSize: 14,
          height: 1.0,
        ),
      ),
    );
  }
}
