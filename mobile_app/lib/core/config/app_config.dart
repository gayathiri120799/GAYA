/// Compile-time environment configuration.
///
/// Pass values via `--dart-define-from-file=.env.json` or individual
/// `--dart-define=KEY=VALUE` flags. Never commit secrets to source control.
class AppConfig {
  const AppConfig._();

  static const String appName = 'Bank Bridge India';
  static const String tagline = 'Connecting Every Bank, Empowering Every Indian';
  static const String websiteUrl = 'https://gayathiri120799.github.io/GAYA/';
  static const String githubRepoUrl = 'https://github.com/gayathiri120799/GAYA';

  // Supabase (public client credentials ONLY — never put service_role here)
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  // Firebase Authentication (optional compile-time options if not using google-services.json)
  static const String firebaseApiKey =
      String.fromEnvironment('FIREBASE_API_KEY');
  static const String firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String firebaseMessagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String firebaseProjectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID');

  // PostHog Product Analytics
  static const String posthogApiKey = String.fromEnvironment('POSTHOG_API_KEY');
  static const String posthogHost = String.fromEnvironment(
    'POSTHOG_HOST',
    defaultValue: 'https://us.i.posthog.com',
  );

  // RevenueCat Optional Premium Subscriptions
  static const String revenueCatAndroidKey =
      String.fromEnvironment('REVENUECAT_ANDROID_API_KEY');
  static const String revenueCatEntitlementId = String.fromEnvironment(
    'REVENUECAT_ENTITLEMENT_ID',
    defaultValue: 'pro',
  );

  static bool get isSupabaseConfigured =>
      supabaseUrl.startsWith('https://') &&
      !supabaseUrl.contains('YOUR_') &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseAnonKey.contains('YOUR_');

  static bool get hasFirebaseDartDefines =>
      firebaseApiKey.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseMessagingSenderId.isNotEmpty &&
      firebaseProjectId.isNotEmpty;

  static bool get isPosthogConfigured => posthogApiKey.isNotEmpty;

  static bool get isRevenueCatConfigured => revenueCatAndroidKey.isNotEmpty;
}
