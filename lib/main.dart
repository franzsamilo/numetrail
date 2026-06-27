import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'app/router.dart';
import 'app/theme.dart';
import 'core/audio/audio_service.dart';
import 'core/auth/supabase_config.dart';
import 'core/storage/hive_setup.dart';
import 'design/colors.dart';
import 'design/motion.dart';
import 'state/auth_provider.dart';
import 'state/player_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // flutter_animate defaults entrances to a flat linear curve; ease every
  // reveal app-wide so motion settles instead of marching. Effects that set
  // their own curve (Numi's elasticOut, etc.) still win.
  Animate.defaultCurve = Motion.ease;
  await initHive();
  // Kick the AudioService early so the lobby track is queued by the time
  // the home screen mounts. Failures here are non-fatal — the service
  // logs once in debug and silently no-ops afterwards.
  await AudioService.instance.init();

  // Initialize Supabase only when real credentials are configured. Without
  // creds the app runs in guest mode (see AuthNotifier.build).
  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
        debug: kDebugMode,
        // Make the auth flow explicit so the OAuth deep-link round-trip
        // can't silently fall into the wrong code path. PKCE is the
        // supabase_flutter default — re-stating it here documents intent
        // and pins behavior against future SDK default changes.
        // `detectSessionInUri` keeps the package's automatic deep-link
        // handler turned on (it is on by default, but we have been chasing
        // a "stuck on /login after Google" bug, so we set it explicitly).
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
          detectSessionInUri: true,
        ),
      );
      debugPrint('[main] Supabase.initialize OK '
          'url=${SupabaseConfig.url} '
          'currentUser=${Supabase.instance.client.auth.currentUser?.id ?? 'null'}');
      // Top-level auth listener — fires for every onAuthStateChange event,
      // independent of AuthNotifier. Useful when the AuthNotifier has been
      // disposed or hasn't yet been built when the deep link lands.
      Supabase.instance.client.auth.onAuthStateChange.listen(
        (event) {
          debugPrint('[main] auth event=${event.event} '
              'hasSession=${event.session != null} '
              'userId=${event.session?.user.id}');
        },
        onError: (Object e, StackTrace st) {
          debugPrint('[main] auth stream error: $e\n$st');
        },
      );
      // Top-level deep-link OBSERVER. Strictly log-only — supabase_flutter
      // already listens to the same stream internally and processes
      // matching URIs. We do NOT call `getSessionFromUrl` ourselves; that
      // would double-consume the PKCE code. We just need visibility into
      // what URIs Android delivers, since the "stuck on /login after
      // Google" symptom could mean: (a) no URI delivered at all, or (b)
      // URI delivered but supabase_flutter ignored it (wrong scheme/host
      // or missing code/access_token).
      try {
        final links = AppLinks();
        final initial = await links.getInitialLink();
        if (initial != null) {
          debugPrint('[main] deep link (initial) → $initial');
        }
        links.uriLinkStream.listen(
          (uri) => debugPrint('[main] deep link (stream) → $uri'),
          onError: (Object e, StackTrace st) =>
              debugPrint('[main] deep link stream error: $e\n$st'),
        );
      } catch (e, st) {
        debugPrint('[main] AppLinks setup failed (non-fatal): $e\n$st');
      }
    } catch (e, st) {
      // Don't crash on init failure (e.g. no internet). The auth provider
      // gracefully degrades to signed-out so the user lands on /login.
      debugPrint('[main] Supabase.initialize failed: $e\n$st');
    }
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.parchment100,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ProviderScope(child: NumetrailApp()));
}

class NumetrailApp extends ConsumerStatefulWidget {
  const NumetrailApp({super.key});

  @override
  ConsumerState<NumetrailApp> createState() => _NumetrailAppState();
}

class _NumetrailAppState extends ConsumerState<NumetrailApp> {
  bool _audioSyncDone = false;

  @override
  Widget build(BuildContext context) {
    // Auto-seed the player name on real (non-guest) sign-in. We always
    // overwrite when transitioning into a Google session — otherwise a
    // player who tapped "Continue as Guest" first ends up permanently
    // named "Guest" because `setName('Guest')` ran on the guest
    // transition. The user can still edit the name any time on /profile.
    ref.listen<AuthState>(authProvider, (prev, next) {
      final justSignedInReal = next.hasSession &&
          !next.isGuest &&
          (prev == null ||
              !prev.hasSession ||
              prev.userId != next.userId ||
              prev.isGuest);
      if (!justSignedInReal) return;
      final seed = _firstNameFromAuth(next);
      if (seed.isEmpty) return;
      final player = ref.read(playerProvider);
      if (player.name == seed) return;
      ref.read(playerProvider.notifier).setName(seed);
    });

    // One-shot migration for players who installed an earlier build:
    // they tapped "Continue as Guest" first (which persisted
    // `name = 'Guest'` in Hive), then signed in with Google but never got
    // their first name copied over because the listener above only fires
    // on transitions, not on initial state. Run once after first frame.
    final initialAuth = ref.read(authProvider);
    final initialPlayer = ref.read(playerProvider);
    if (initialAuth.hasSession &&
        !initialAuth.isGuest &&
        initialPlayer.name == 'Guest') {
      final seed = _firstNameFromAuth(initialAuth);
      if (seed.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(playerProvider.notifier).setName(seed);
        });
      }
    }

    // One-shot: apply persisted music/sfx toggles to the AudioService and
    // start the lobby loop.
    if (!_audioSyncDone) {
      _audioSyncDone = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final p = ref.read(playerProvider);
        await AudioService.instance.setMusicEnabled(p.audioMusic);
        await AudioService.instance.setSfxEnabled(p.audioSfx);
        await AudioService.instance.playMusic(MusicTrack.lobby);
      });
    }

    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'Numetrail',
      debugShowCheckedModeBanner: false,
      theme: buildCodexTheme(),
      routerConfig: router,
      // Wrap every route in a transparent Material so Text widgets inherit
      // a complete style — without this they render with yellow debug
      // underlines on a non-Material ancestor.
      builder: (context, child) => Material(
        type: MaterialType.transparency,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}

/// Pick a default display name from the auth state. Prefers the first
/// whitespace-separated token of Google's `displayName` ("Franz Samilo"
/// → "Franz") so players see their familiar first name instead of their
/// full legal name. Falls back to the email's local part with the first
/// letter capitalized.
String _firstNameFromAuth(AuthState auth) {
  final dn = auth.displayName?.trim();
  if (dn != null && dn.isNotEmpty) {
    final first = dn.split(RegExp(r'\s+')).first.trim();
    if (first.isNotEmpty) return first;
  }
  final email = auth.email?.trim();
  if (email != null && email.isNotEmpty) {
    final at = email.indexOf('@');
    final local = at > 0 ? email.substring(0, at) : email;
    return _humanize(local);
  }
  return '';
}

/// `sssamilofranz` → `Sssamilofranz`. Doesn't try to be clever about
/// camel-case or separators — the user can edit it on /profile.
String _humanize(String s) {
  if (s.isEmpty) return s;
  return s[0].toUpperCase() + s.substring(1);
}
