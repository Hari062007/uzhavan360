/// Supabase Backend Configuration for UZHAVAN360.
///
/// SECURITY RULES:
/// 1. Use ONLY the Project URL and Anon (Public) Key in this client application.
/// 2. NEVER put the service_role secret key in this or any mobile source file.
///
/// HOW TO CONFIGURE:
/// Option A: Provide credentials directly in this file by updating [projectUrl] and [anonKey].
/// Option B: Pass credentials at build time via --dart-define:
///   flutter build apk --dart-define=SUPABASE_URL=https://<your-id>.supabase.co --dart-define=SUPABASE_ANON_KEY=<your-key>
class SupabaseConfig {
  // ---------------------------------------------------------------------------
  // PLACEHOLDER VALUES (Used to detect unconfigured state)
  // ---------------------------------------------------------------------------
  static const String _placeholderUrl = 'https://xyzcompanyuzhavan360.supabase.co';
  static const String _placeholderKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.e30.dummy_public_key_for_setup';

  // ---------------------------------------------------------------------------
  // CONFIGURED VALUES
  // Replace these with your genuine Supabase credentials or supply them via --dart-define.
  // ---------------------------------------------------------------------------
  static const String projectUrl = 'https://yyzzhapvxusvquiolach.supabase.co';
  static const String anonKey = 'sb_publishable_lX5_PP7V4BArAAqu01AbQw_vnYWYEPz';

  /// Active Supabase Project URL (environment variable takes precedence if provided)
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: projectUrl,
  );

  /// Active Supabase Anon / Publishable Public Key (environment variable takes precedence if provided)
  /// NEVER place the service_role key here. Only the public anon key is safe in client apps.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: anonKey,
  );

  /// Test override hook for isolated unit test verification.
  /// Strictly null in production and normal runtime.
  static bool? mockIsConfiguredForTesting;

  /// Returns true only if genuine Supabase credentials have been configured.
  static bool get isConfigured {
    if (mockIsConfiguredForTesting != null) {
      return mockIsConfiguredForTesting!;
    }
    if (supabaseUrl.trim().isEmpty || supabaseAnonKey.trim().isEmpty) {
      return false;
    }
    if (supabaseUrl == _placeholderUrl || supabaseAnonKey == _placeholderKey) {
      return false;
    }
    final uri = Uri.tryParse(supabaseUrl);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      return false;
    }
    return true;
  }
}

