class Env {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://jmvfzsjznhvalyhksdim.supabase.co');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: 'sb_publishable_mj2Tdn0FsneEa_N5277vNQ_CTqS-f0H');
  static const bool enableSimulatedCheckout = bool.fromEnvironment('ENABLE_SIMULATED_CHECKOUT', defaultValue: true);
  static const String defaultCountryCode = String.fromEnvironment('DEFAULT_COUNTRY_CODE', defaultValue: '92');
}
