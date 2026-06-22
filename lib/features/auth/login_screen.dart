import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/auth/supabase_config.dart';
import '../../design/colors.dart';
import '../../design/motion.dart';
import '../../design/typography.dart';
import '../../state/auth_provider.dart';
import '../../ui/painters/paper_texture.dart';
import '../../ui/widgets/brass_button.dart';
import '../../ui/widgets/numi_mascot.dart';

/// Sign-in screen. The router redirects every non-public route here until
/// `authProvider.hasSession` is true.
///
/// Two options:
/// - **Sign in with Google** — opens the browser, completes OAuth via
///   Supabase, comes back to the app with a session.
/// - **Continue as Guest** — local-only session. Progress saves to Hive as
///   usual but nothing syncs.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with WidgetsBindingObserver {
  bool _busy = false;
  String? _error;

  // Debug-only: track lifecycle resumes (a deep-link return from the OAuth
  // browser shows up as a resume event) so we can see at a glance whether
  // the browser is actually re-entering the app.
  int _resumeCount = 0;
  DateTime? _lastResumeAt;

  @override
  void initState() {
    super.initState();
    // Register the lifecycle observer in all builds — the on-resume refresh
    // is a release-mode safety net for the "stuck on /login after Google"
    // bug, not just a debug crutch.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[LoginScreen] lifecycle → $state');
    if (state == AppLifecycleState.resumed) {
      // Safety net for the "stuck on /login after Google" bug. If the SDK
      // processed the OAuth deep link but the Riverpod listener missed the
      // event, this catches it: read the SDK's currentUser directly and
      // sync our AuthState. No-op when nothing changed.
      ref.read(authProvider.notifier).refresh();
      if (kDebugMode) {
        setState(() {
          _resumeCount++;
          _lastResumeAt = DateTime.now();
        });
      }
    }
  }

  Future<void> _googleSignIn() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authProvider.notifier).signInWithGoogle();
      if (!SupabaseConfig.isConfigured) {
        // In guest mode the signInWithGoogle call is a no-op; surface this
        // so the player isn't left staring at a spinning button.
        setState(() {
          _error = 'Google sign-in is not configured yet. '
              'Use "Continue as Guest" for now.';
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Sign-in failed: $e';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _guestSignIn() {
    ref.read(authProvider.notifier).continueAsGuest();
  }

  @override
  Widget build(BuildContext context) {
    final configured = SupabaseConfig.isConfigured;
    // Subscribe to the auth provider so the diagnostic panel rebuilds on
    // every state change.
    final auth = ref.watch(authProvider);
    return Container(
      color: AppColors.canvas,
      child: Stack(
        children: <Widget>[
          const Positioned.fill(child: PaperTexture()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 28,
                vertical: 36,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(height: 12),
                  Text(
                    'NUMETRAIL · SIGN IN',
                    style: AppText.monoLabel,
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(duration: 400.ms),
                  const SizedBox(height: 14),
                  Center(
                    child: const NumiMascot(size: 110)
                        .animate()
                        .fadeIn(delay: 80.ms, duration: 500.ms)
                        .scale(
                          begin: const Offset(0.5, 0.5),
                          end: const Offset(1, 1),
                          delay: 80.ms,
                          duration: 600.ms,
                          curve: Curves.elasticOut,
                        ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome.',
                    style: AppText.headline,
                    textAlign: TextAlign.center,
                  )
                      .animate()
                      .fadeIn(delay: 200.ms, duration: 500.ms)
                      .moveY(begin: 6, end: 0, duration: 500.ms),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in to save your progress across devices.',
                    style: AppText.body.copyWith(
                      color: AppColors.textOnCanvasDim,
                    ),
                    textAlign: TextAlign.center,
                  ).animate().fadeIn(delay: 280.ms, duration: 500.ms),
                  const SizedBox(height: 36),
                  _GoogleButton(
                    onPressed: _busy ? null : _googleSignIn,
                    busy: _busy,
                  ).animate().fadeIn(delay: 360.ms, duration: 500.ms),
                  const SizedBox(height: 12),
                  Center(
                    child: BrassButton(
                      label: 'Continue as Guest',
                      onPressed: _busy ? null : _guestSignIn,
                    ),
                  ).animate().fadeIn(delay: 440.ms, duration: 500.ms),
                  if (_error != null) ...<Widget>[
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      style: AppText.body.copyWith(
                        color: AppColors.error,
                        fontSize: 14,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  // Surface OAuth-round-trip errors from the auth stream
                  // (e.g. "redirect URL not in allowlist", "Google provider
                  // disabled"). These come back via the deep link rather
                  // than the signInWithOAuth Future, so the `_error`
                  // try/catch above never sees them.
                  if ((auth.lastError ?? '').isNotEmpty) ...<Widget>[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.paperMuted,
                        border: Border(
                          left: BorderSide(
                            color: AppColors.error,
                            width: 4,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'SIGN-IN ERROR',
                            style: AppText.monoLabel.copyWith(
                              color: AppColors.error,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            auth.lastError!,
                            style: AppText.body.copyWith(
                              color: AppColors.textOnPaper,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (!configured) ...<Widget>[
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.paperMuted,
                        border: Border(
                          left: BorderSide(
                            color: AppColors.saffronDeep,
                            width: 4,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'DEV NOTE',
                            style: AppText.monoLabel.copyWith(
                              color: AppColors.saffronDeep,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Supabase URL & anon key are still placeholders. '
                            'Fill them in lib/core/auth/supabase_config.dart '
                            'and add Google as a provider in your Supabase '
                            'dashboard to enable Google login.',
                            style: AppText.body.copyWith(
                              color: AppColors.textOnPaper,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (kDebugMode && configured) ...<Widget>[
                    const SizedBox(height: 24),
                    _AuthDebugPanel(
                      auth: auth,
                      resumeCount: _resumeCount,
                      lastResumeAt: _lastResumeAt,
                      onForceRefresh: () =>
                          ref.read(authProvider.notifier).refresh(),
                    ),
                  ],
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

class _GoogleButton extends StatefulWidget {
  const _GoogleButton({required this.onPressed, required this.busy});

  final VoidCallback? onPressed;
  final bool busy;

  @override
  State<_GoogleButton> createState() => _GoogleButtonState();
}

class _GoogleButtonState extends State<_GoogleButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final canPress = widget.onPressed != null && !widget.busy;
    return Semantics(
      button: true,
      enabled: canPress,
      label: 'Sign in with Google',
      child: GestureDetector(
        onTapDown: canPress ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: canPress ? () => setState(() => _pressed = false) : null,
        onTap: canPress
            ? () {
                HapticFeedback.selectionClick();
                setState(() => _pressed = false);
                widget.onPressed!();
              }
            : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: Motion.press,
          curve: Motion.ease,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          decoration: BoxDecoration(
            color: _pressed ? AppColors.paperPressed : AppColors.paper,
            border: Border.all(
              color: AppColors.textOnPaper.withValues(alpha: 0.15),
              width: 1,
            ),
            boxShadow: _pressed
                ? const <BoxShadow>[]
                : const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.shadowSubtle,
                      offset: Offset(0, 3),
                      blurRadius: 6,
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              widget.busy ? _SpinningDot() : const _GoogleGlyph(size: 22),
              const SizedBox(width: 12),
              Text(
                widget.busy ? 'OPENING…' : 'SIGN IN WITH GOOGLE',
                style: AppText.buttonMono.copyWith(
                  color: AppColors.textOnPaper,
                  letterSpacing: 1.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleGlyphPainter(),
    );
  }
}

class _GoogleGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    // Stylised "G" — three coral arcs + a notch. Not the official Google
    // logo (intentional — avoids trademark issues), but unmistakable as a
    // sign-in glyph.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.42
      ..strokeCap = StrokeCap.butt
      ..color = AppColors.coral;
    final rect = Rect.fromCenter(
      center: center,
      width: size.width * 0.92,
      height: size.height * 0.92,
    );
    // Three quarter-arcs in different colors so it reads as the four-color
    // Google mark without literally being it.
    ring.color = const Color(0xFFE55B3C); // coral
    canvas.drawArc(rect, -1.57, 1.57, false, ring);
    ring.color = const Color(0xFFF2C66B); // saffron
    canvas.drawArc(rect, 0.0, 1.57, false, ring);
    ring.color = const Color(0xFF4FA3B6); // wave
    canvas.drawArc(rect, 1.57, 1.57, false, ring);
    ring.color = const Color(0xFF5C8E55); // success
    canvas.drawArc(rect, 3.14, 1.57, false, ring);

    // Inner notch — a horizontal line crossing into the right side of the G.
    final notch = Paint()
      ..color = AppColors.paper
      ..strokeWidth = r * 0.30
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(
      Offset(center.dx + r * 0.05, center.dy),
      Offset(center.dx + r * 0.55, center.dy),
      notch,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SpinningDot extends StatefulWidget {
  @override
  State<_SpinningDot> createState() => _SpinningDotState();
}

class _SpinningDotState extends State<_SpinningDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          painter: _SpinnerPainter(t: _ctrl.value),
        ),
      ),
    );
  }
}

class _SpinnerPainter extends CustomPainter {
  _SpinnerPainter({required this.t});
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = AppColors.coral;
    final start = t * 2 * 3.14159;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r - 2),
      start,
      2.0,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _SpinnerPainter old) => old.t != t;
}

/// Debug-only panel showing the live auth state and lifecycle telemetry so
/// we can diagnose "stuck on /login after Google" without needing adb logs.
///
/// Reads from three sources:
/// - `auth` — the Riverpod-managed `AuthState` (hasSession, userId, …)
/// - `Supabase.instance.client.auth.currentUser` — the raw SDK view, useful
///   if the Riverpod listener silently stopped firing
/// - resume telemetry from the host `_LoginScreenState` — proves whether the
///   browser deep-link is bringing the app to the foreground
class _AuthDebugPanel extends StatelessWidget {
  const _AuthDebugPanel({
    required this.auth,
    required this.resumeCount,
    required this.lastResumeAt,
    required this.onForceRefresh,
  });

  final AuthState auth;
  final int resumeCount;
  final DateTime? lastResumeAt;
  final VoidCallback onForceRefresh;

  @override
  Widget build(BuildContext context) {
    String currentUser;
    try {
      currentUser = sb.Supabase.instance.client.auth.currentUser?.id ?? 'null';
    } catch (e) {
      currentUser = 'SDK not init: $e';
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.paperMuted,
        border: Border.all(
          color: AppColors.textOnPaper.withValues(alpha: 0.15),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'AUTH · DEBUG',
            style: AppText.monoLabel.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 6),
          _debugRow('isReady', '${auth.isReady}'),
          _debugRow('hasSession', '${auth.hasSession}'),
          _debugRow('isGuest', '${auth.isGuest}'),
          _debugRow('userId (Riverpod)', auth.userId ?? 'null'),
          _debugRow('userId (SDK direct)', currentUser),
          _debugRow('displayName', auth.displayName ?? 'null'),
          _debugRow('resume count', '$resumeCount'),
          _debugRow(
            'last resume',
            lastResumeAt == null ? 'never' : _hhmmss(lastResumeAt!),
          ),
          const SizedBox(height: 4),
          Text(
            'After "Sign in with Google":\n'
            '• resume count should tick when the browser closes\n'
            '• userId (SDK) should go non-null once Supabase exchanges the code\n'
            '• if SDK userId is set but Riverpod hasSession=false → '
            'AuthNotifier listener bug (tap "Force refresh" to recover)\n'
            '• if neither flips → deep link not received OR code exchange '
            'failed (check adb logcat for "[main] auth event", '
            '"[main] deep link", or "[AuthNotifier]")',
            style: AppText.body.copyWith(
              color: AppColors.textOnPaper,
              fontSize: 11,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onForceRefresh,
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: AppColors.paper,
                border: Border.all(
                  color: AppColors.textOnPaper.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                'FORCE REFRESH AUTH STATE',
                style: AppText.monoLabel.copyWith(
                  fontSize: 10,
                  color: AppColors.textOnPaper,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _debugRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 130,
            child: Text(
              k,
              style: AppText.monoLabel.copyWith(
                fontSize: 10,
                color: AppColors.textOnPaper,
              ),
            ),
          ),
          Expanded(
            child: Text(
              v,
              style: AppText.body.copyWith(
                fontFamily: 'DMMono',
                fontSize: 11,
                color: AppColors.textOnPaper,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  String _hhmmss(DateTime t) {
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(t.hour)}:${p(t.minute)}:${p(t.second)}';
  }
}
