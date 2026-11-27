import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/error_mapper.dart';
import '../../../core/network/supabase_client.dart';

class AuthUserSession {
  const AuthUserSession({
    required this.userId,
    required this.role,
    required this.fullName,
    required this.phoneOrEmail,
  });

  final String userId;
  final String role; // 'admin' or 'client'
  final String fullName;
  final String phoneOrEmail;
}

class AuthRepository {
  AuthRepository(this._supabase);

  final SupabaseClient _supabase;

  String normalizeIdentifier(String input) {
    final trimmed = input.trim();
    if (trimmed.contains('@')) {
      return trimmed;
    }
    return '$trimmed@nexgen.local';
  }

  String normalizePin(String rawPin) {
    final trimmed = rawPin.trim();
    if (trimmed.length == 4) {
      return '${trimmed}00';
    }
    return trimmed;
  }

  Future<AuthUserSession> signIn({
    required String phoneOrEmail,
    required String pin,
  }) async {
    try {
      final email = normalizeIdentifier(phoneOrEmail);
      final password = normalizePin(pin);
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const AuthException('Authentication failed. Please try again.');
      }

      // Fetch role and full_name from profiles
      final profileData = await _supabase
          .from('profiles')
          .select('role, full_name')
          .eq('id', user.id)
          .maybeSingle();

      final role = profileData != null && profileData['role'] != null
          ? profileData['role'] as String
          : 'client';
      final fullName = profileData != null && profileData['full_name'] != null
          ? profileData['full_name'] as String
          : 'User';

      return AuthUserSession(
        userId: user.id,
        role: role,
        fullName: fullName,
        phoneOrEmail: phoneOrEmail,
      );
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw ErrorMapper.map(e);
    }
  }

  AuthUserSession? getCurrentSession() {
    final session = _supabase.auth.currentSession;
    final user = session?.user;
    if (user == null) return null;

    final metadata = user.userMetadata;
    final role = metadata?['role'] as String? ?? 'client';
    final fullName = metadata?['full_name'] as String? ?? user.email ?? 'User';
    final phoneOrEmail = user.email ?? '';

    return AuthUserSession(
      userId: user.id,
      role: role,
      fullName: fullName,
      phoneOrEmail: phoneOrEmail,
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(ref.watch(supabaseClientProvider)));
