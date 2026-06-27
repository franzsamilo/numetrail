import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design/colors.dart';
import '../../design/typography.dart';
import '../../state/auth_provider.dart';
import '../../state/player_provider.dart';
import '../../ui/painters/cartoon_backdrop.dart';
import '../../ui/widgets/back_link.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/numi_mascot.dart';

/// Profile screen — shows the signed-in account info and lets the player
/// pick the display name used throughout the game.
///
/// Auto-seeded on first sign-in by the listener in `main.dart`:
/// - Google `full_name` if present, else
/// - the part of the email before `@`, else
/// - empty (player must type one)
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _nameCtrl;
  final FocusNode _focus = FocusNode();
  String _initialName = '';

  @override
  void initState() {
    super.initState();
    _initialName = ref.read(playerProvider).name;
    _nameCtrl = TextEditingController(text: _initialName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  bool get _dirty => _nameCtrl.text.trim() != _initialName.trim();

  void _save() {
    final n = _nameCtrl.text.trim();
    if (n.isEmpty) return;
    ref.read(playerProvider.notifier).setName(n);
    setState(() => _initialName = n);
    HapticFeedback.selectionClick();
  }

  Future<void> _signOut() async {
    await ref.read(authProvider.notifier).signOut();
    // The router redirect will kick us to /login automatically.
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: CartoonBackdrop()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  BackLink(
                    label: '←  back to home',
                    onTap: () => context.go('/'),
                  ),
                  const SizedBox(height: 12),
                  Text('PROFILE', style: AppText.monoLabel)
                      .animate()
                      .fadeIn(duration: 400.ms),
                  const SizedBox(height: 8),
                  Text('Your Profile', style: AppText.headline)
                      .animate()
                      .fadeIn(delay: 120.ms, duration: 400.ms),
                  const SizedBox(height: 18),
                  _AccountBlock(auth: auth),
                  const SizedBox(height: 22),
                  _NameField(
                    controller: _nameCtrl,
                    focus: _focus,
                    onChanged: (_) => setState(() {}),
                    onSubmit: _save,
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: BrassButton(
                      label: _dirty ? 'Save changes' : 'Saved ✓',
                      enabled: _dirty && _nameCtrl.text.trim().isNotEmpty,
                      onPressed: _dirty ? _save : null,
                    ),
                  ),
                  const SizedBox(height: 36),
                  const _SectionDivider(label: 'Account'),
                  const SizedBox(height: 14),
                  Center(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _signOut,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 14,
                        ),
                        child: Text(
                          auth.isGuest ? 'Switch account →' : 'Sign out →',
                          style: AppText.body.copyWith(
                            color: AppColors.coral,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Account block — avatar + email/guest indicator
// ---------------------------------------------------------------------------

class _AccountBlock extends StatelessWidget {
  const _AccountBlock({required this.auth});
  final AuthState auth;

  @override
  Widget build(BuildContext context) {
    final email = auth.email ?? (auth.isGuest ? 'Playing as guest' : '—');
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(
          left: BorderSide(color: AppColors.coral, width: 6),
        ),
      ),
      child: Row(
        children: <Widget>[
          _Avatar(auth: auth),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  auth.isGuest ? 'GUEST' : 'SIGNED IN',
                  style: AppText.monoLabel.copyWith(
                    color: AppColors.textOnPaperDim,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  style: AppText.numeral.copyWith(
                    color: AppColors.textOnPaper,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.auth});
  final AuthState auth;

  @override
  Widget build(BuildContext context) {
    final url = auth.avatarUrl;
    if (url == null || url.isEmpty) {
      return const SizedBox(
        width: 52,
        height: 52,
        child: NumiMascot(size: 52, bob: false),
      );
    }
    return ClipOval(
      child: Image.network(
        url,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox(
            width: 52, height: 52, child: NumiMascot(size: 52, bob: false)),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Editable name field
// ---------------------------------------------------------------------------

class _NameField extends StatelessWidget {
  const _NameField({
    required this.controller,
    required this.focus,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(
          left: BorderSide(color: AppColors.saffron, width: 6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'DISPLAY NAME',
            style: AppText.monoLabel.copyWith(color: AppColors.textOnPaperDim),
          ),
          const SizedBox(height: 4),
          EditableText(
            controller: controller,
            focusNode: focus,
            onChanged: onChanged,
            onSubmitted: (_) => onSubmit(),
            style: AppText.numeralLarge.copyWith(
              fontSize: 22,
              color: AppColors.textOnPaper,
              fontWeight: FontWeight.w700,
            ),
            cursorColor: AppColors.coral,
            backgroundCursorColor: AppColors.paperMuted,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: <TextInputFormatter>[
              LengthLimitingTextInputFormatter(40),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'How your name appears in the journal and on stats exports.',
            style: AppText.body.copyWith(
              color: AppColors.textOnPaperDim,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Section divider (matches home screen)
// ---------------------------------------------------------------------------

class _SectionDivider extends StatelessWidget {
  const _SectionDivider({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: AppText.monoLabel.copyWith(color: AppColors.saffron),
    );
  }
}
