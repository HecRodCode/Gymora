/// Build-time configuration, passed with `--dart-define-from-file`.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// Empty until Google sign-in is configured.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  static void validate() {
    if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
      throw StateError(
        'Missing Supabase config. Copy env/example.json to env/dev.json, fill '
        'it in, and run with --dart-define-from-file=env/dev.json',
      );
    }
  }
}
