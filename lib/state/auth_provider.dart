import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../core/auth/supabase_config.dart';

/// Auth state slice exposed to the UI.
///
/// `hasSession` is the only field the router cares about. `userId`,
/// `displayName`, `email`, `avatarUrl` are surfaced for screens that want
/// to show "Signed in as …".
class AuthState {
  final bool isReady;
  final bool hasSession;
  final String? userId;
  final String? email;
  final String? displayName;
  final String? avatarUrl;
  final bool isGuest;
  // Diagnostic fields, surfaced on the LoginScreen so OAuth failures are
  // visible without adb logcat. `lastEvent` is the name of the most recent
  // gotrue `AuthChangeEvent` (signedIn / signedOut / tokenRefreshed / …).
  // `lastError` holds the most recent `AuthException.message` (typically
  // `error_description` returned in the OAuth redirect URL).
  final String? lastEvent;
  final String? lastError;

  const AuthState({
    required this.isReady,
    required this.hasSession,
    this.userId,
    this.email,
    this.displayName,
    this.avatarUrl,
    this.isGuest = false,
    this.lastEvent,
    this.lastError,
  });

  factory AuthState.initial() => const AuthState(
        isReady: false,
        hasSession: false,
      );

  factory AuthState.signedOut() => const AuthState(
        isReady: true,
        hasSession: false,
      );

  factory AuthState.guest() => const AuthState(
        isReady: true,
        hasSession: true,
        userId: 'guest',
        displayName: 'Guest',
        isGuest: true,
      );

  AuthState copyWith({
    bool? isReady,
    bool? hasSession,
    String? userId,
    String? email,
    String? displayName,
    String? avatarUrl,
    bool? isGuest,
    String? lastEvent,
    String? lastError,
  }) {
    return AuthState(
      isReady: isReady ?? this.isReady,
      hasSession: hasSession ?? this.hasSession,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isGuest: isGuest ?? this.isGuest,
      lastEvent: lastEvent ?? this.lastEvent,
      lastError: lastError ?? this.lastError,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  StreamSubscription<sb.AuthState>? _sub;

  @override
  AuthState build() {
    ref.onDispose(() {
      _sub?.cancel();
    });

    if (!SupabaseConfig.isConfigured) {
      // No Supabase creds → guest mode. Anything that depends on `hasSession`
      // works as if the user is signed in.
      return AuthState.guest();
    }

    // Configured, but the Supabase singleton may not be initialized yet
    // (tests skip `Supabase.initialize`, or `main.dart`'s init failed). Wrap
    // the first read so the app gracefully degrades to guest instead of
    // throwing on app boot.
    try {
      final currentUser = sb.Supabase.instance.client.auth.currentUser;
      debugPrint(
          '[AuthNotifier] build() — currentUser=${currentUser?.id ?? 'null'}');
      final initial = _stateFromUser(currentUser);
      _sub = sb.Supabase.instance.client.auth.onAuthStateChange.listen(
        (event) {
          debugPrint('[AuthNotifier] onAuthStateChange event=${event.event} '
              'hasSession=${event.session != null} '
              'userId=${event.session?.user.id}');
          final next = _stateFromUser(event.session?.user);
          // Carry the event name forward so /login can show "what just
          // happened" even on release builds. Clear any stale error on
          // successful sign-in.
          state = next.copyWith(
            lastEvent: event.event.name,
            lastError: event.session != null ? '' : state.lastError,
          );
        },
        onError: (Object e, StackTrace st) {
          debugPrint('[AuthNotifier] auth stream error: $e\n$st');
          // Surface the error on /login (visible in all build modes).
          // Common shape: `AuthException(message: 'OAuth provider not …')`
          // — we just stringify it; the LoginScreen renders it verbatim.
          state = state.copyWith(lastError: e.toString());
        },
      );
      return initial;
    } catch (e, st) {
      debugPrint('[AuthNotifier] Supabase not initialized — falling back to '
          'guest. $e\n$st');
      return AuthState.guest();
    }
  }

  AuthState _stateFromUser(sb.User? user) {
    if (user == null) return AuthState.signedOut();
    final meta = user.userMetadata ?? <String, dynamic>{};
    return AuthState(
      isReady: true,
      hasSession: true,
      userId: user.id,
      email: user.email,
      displayName: (meta['full_name'] ?? meta['name'] ?? user.email) as String?,
      avatarUrl: meta['avatar_url'] as String?,
    );
  }

  /// Sign in with Google via Supabase OAuth (browser flow).
  ///
  /// When Supabase is unconfigured, this is a no-op — the user is already in
  /// guest mode.
  Future<void> signInWithGoogle() async {
    if (!SupabaseConfig.isConfigured) return;
    debugPrint('[AuthNotifier] signInWithGoogle → opening browser, '
        'redirectTo=${SupabaseConfig.redirectUrl}');
    try {
      final launched = await sb.Supabase.instance.client.auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: SupabaseConfig.redirectUrl,
      );
      debugPrint('[AuthNotifier] signInWithOAuth launched=$launched');
    } catch (e, st) {
      debugPrint('[AuthNotifier] signInWithOAuth threw: $e\n$st');
      rethrow;
    }
    // The actual session lands via onAuthStateChange after the browser
    // round-trip completes — no need to set state here.
  }

  /// Continue without Google. Useful in dev / when there's no internet at the
  /// venue. The session is local-only — progress saves to Hive as usual but
  /// nothing syncs anywhere.
  void continueAsGuest() {
    state = AuthState.guest();
  }

  /// Manually re-sync our Riverpod state with the Supabase SDK's view of
  /// `currentUser`. Safety net for the "stuck on /login after Google" bug:
  /// if supabase_flutter processed the OAuth deep link (so the SDK has a
  /// session) but our `onAuthStateChange` listener missed the event for any
  /// reason, calling this on app resume catches it.
  ///
  /// No-op in guest mode / when the SDK isn't initialized.
  void refresh() {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final user = sb.Supabase.instance.client.auth.currentUser;
      final next = _stateFromUser(user);
      debugPrint('[AuthNotifier] refresh() — SDK currentUser='
          '${user?.id ?? 'null'} '
          'currentHasSession=${state.hasSession} '
          'nextHasSession=${next.hasSession}');
      if (next.hasSession != state.hasSession || next.userId != state.userId) {
        state = next;
      }
    } catch (e, st) {
      debugPrint('[AuthNotifier] refresh() threw (SDK probably not '
          'initialized): $e\n$st');
    }
  }

  /// Sign out — clears the Supabase session and drops the player into
  /// `signedOut` state. The router redirect kicks them to /login.
  Future<void> signOut() async {
    if (!SupabaseConfig.isConfigured) {
      // Toggling back to signed-out in guest mode is useful for testing the
      // login flow locally.
      state = AuthState.signedOut();
      return;
    }
    await sb.Supabase.instance.client.auth.signOut();
  }
}

final authProvider =
    NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);
