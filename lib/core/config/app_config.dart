class AppConfig {
  static const defaultFirstTable = 1;
  static const defaultLastTable = 6;

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String _anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String _publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: '',
  );

  static String get supabaseAnonKey =>
      _anonKey.isNotEmpty ? _anonKey : _publishableKey;

  static const String defaultTenantId = 'saffron-spice';

  static bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
