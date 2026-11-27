import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/supabase_client.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../data/auth_repository.dart';

sealed class AuthState {
  const AuthState();
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({
    required this.userId,
    required this.role,
    required this.fullName,
    required this.phoneOrEmail,
  });

  final String userId;
  final String role;
  final String fullName;
  final String phoneOrEmail;
}

class AuthError extends AuthState {
  const AuthError(this.message);
  final String message;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    final repo = ref.read(authRepositoryProvider);
    final initialSession = repo.getCurrentSession();

    if (initialSession == null) {
      return const AuthUnauthenticated();
    }

    final session = initialSession;
    Future.microtask(() async {
      try {
        final client = ref.read(supabaseClientProvider);
        final profileRes = await client
            .from('profiles')
            .select('role, full_name, phone')
            .eq('id', session.userId)
            .maybeSingle()
            .timeout(const Duration(seconds: 8));

        final role = profileRes != null && profileRes['role'] != null
            ? profileRes['role'].toString()
            : session.role;
        final fullName = profileRes != null && profileRes['full_name'] != null
            ? profileRes['full_name'].toString()
            : session.fullName;
        final phoneOrEmail = profileRes != null && profileRes['phone'] != null
            ? profileRes['phone'].toString()
            : session.phoneOrEmail;

        state = AuthAuthenticated(
          userId: session.userId,
          role: role,
          fullName: fullName,
          phoneOrEmail: phoneOrEmail,
        );
        await PushNotificationService.syncTokenForUser(session.userId);
      } catch (_) {
        state = const AuthUnauthenticated();
      }
    });

    return const AuthLoading();
  }

  Future<void> signIn({required String phoneOrEmail, required String pin}) async {
    state = const AuthLoading();
    try {
      final repo = ref.read(authRepositoryProvider);
      final session = await repo.signIn(phoneOrEmail: phoneOrEmail, pin: pin);
      state = AuthAuthenticated(
        userId: session.userId,
        role: session.role,
        fullName: session.fullName,
        phoneOrEmail: session.phoneOrEmail,
      );
      await PushNotificationService.syncTokenForUser(session.userId);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> signOut() async {
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.signOut();
    } catch (_) {}
    state = const AuthUnauthenticated();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);