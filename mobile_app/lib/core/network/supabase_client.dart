import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://jmvfzsjznhvalyhksdim.supabase.co');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: 'sb_publishable_mj2Tdn0FsneEa_N5277vNQ_CTqS-f0H');

/// Helper checking if Supabase credentials are configured.
bool get isSupabaseConfigured =>
    _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

/// Shared Supabase client accessor.
SupabaseClient get supabase {
  if (!isSupabaseConfigured) {
    throw StateError(
      'Supabase is not initialized. Pass --dart-define=SUPABASE_URL=... and --dart-define=SUPABASE_ANON_KEY=...',
    );
  }
  return Supabase.instance.client;
}

/// Riverpod provider for the SupabaseClient instance.
final supabaseClientProvider = Provider<SupabaseClient>((ref) => supabase);
