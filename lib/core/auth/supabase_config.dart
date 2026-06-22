/// Supabase project configuration.
///
/// ----------------------------------------------------------------------------
/// HOW TO WIRE THIS UP
/// ----------------------------------------------------------------------------
/// 1. In Supabase Studio, create a project (free tier is fine).
/// 2. Settings → API: copy the **Project URL** and the **anon public** key.
/// 3. Paste them into the two constants below, replacing the placeholders.
/// 4. Auth → Providers → Google: enable, paste your Google OAuth Web Client
///    ID and secret (from Google Cloud Console → APIs & Services →
///    Credentials → OAuth 2.0 Client IDs of type "Web application").
/// 5. Auth → URL Configuration: add the redirect URL below
///    (`io.supabase.numetrail://login-callback/`).
/// 6. Google Cloud Console → OAuth client → Authorized redirect URIs: add
///    `https://<your-project>.supabase.co/auth/v1/callback`.
/// 7. On Android: AndroidManifest.xml already declares an intent filter for
///    the `io.supabase.numetrail` scheme (see android/app/src/main/...).
///
/// Until both URL and anonKey contain real values, the app runs in
/// **GUEST MODE** — sign-in auto-succeeds and the rest of the app works
/// without ever talking to Supabase. This is how I tested the rest of the
/// build before you supplied creds.
class SupabaseConfig {
  SupabaseConfig._();

  /// Project URL from Supabase Studio → Settings → API.
  static const String url = 'https://tvtwfgyajysmxwojsnbe.supabase.co';

  /// Anon (public) key from Supabase Studio → Settings → API.
  static const String anonKey =
      'sb_publishable_y2Z15t1XFZOwF4DM7BYlcg_MoYZEryJ';

  /// Deep-link URL Supabase redirects to after Google OAuth completes. The
  /// scheme must be registered as a custom scheme in AndroidManifest.xml.
  static const String redirectUrl = 'io.supabase.numetrail://login-callback/';

  /// True when both URL and anonKey contain non-placeholder values.
  static bool get isConfigured =>
      url != 'https://YOUR-PROJECT.supabase.co' &&
      anonKey != 'YOUR-ANON-KEY' &&
      url.isNotEmpty &&
      anonKey.isNotEmpty;
}
