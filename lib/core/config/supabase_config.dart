class SupabaseConfig {
  const SupabaseConfig._();

  /// URL & Publishable Key aman digunakan di client karena keamanan data
  /// ditegakkan oleh Supabase Auth (JWT) + PostgreSQL Row Level Security (RLS).
  /// Dapat di-override saat build/deploy via `--dart-define`.
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://muvcijksqdmfedzyfvou.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_whPwls66CPFHJLYFCVHSFQ_2rbkDz59',
  );
}
