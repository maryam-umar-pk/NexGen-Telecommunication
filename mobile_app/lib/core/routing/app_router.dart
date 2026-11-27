import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app.dart';
import '../../features/admin_dashboard/presentation/admin_shell.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/billing/data/billing_repository.dart';
import '../../features/billing/presentation/disconnection_list_screen.dart';
import '../../features/billing/presentation/screenshot_review_screen.dart';
import '../../features/client_portal/data/client_repository.dart';
import '../../features/client_portal/presentation/client_shell.dart';
import '../../features/client_portal/presentation/simulated_checkout_screen.dart';
import '../../features/client_portal/presentation/upload_proof_screen.dart';
import '../widgets/digital_receipt_screen.dart';
import 'route_names.dart';

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Ref ref, ProviderListenable<AuthState> provider) {
    _subscription = ref.listen(provider, (previous, next) {
      notifyListeners();
    });
  }

  late final ProviderSubscription _subscription;

  @override
  void dispose() {
    _subscription.close();
    super.dispose();
  }
}

final initialLocationProvider = Provider<String>((ref) => '/');

final routerProvider = Provider<GoRouter>((ref) {
  final refreshStream = GoRouterRefreshStream(ref, authProvider);
  ref.onDispose(refreshStream.dispose);
  final initialLocation = ref.watch(initialLocationProvider);

  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshStream,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;

      // 1. Wait until AuthLoading is finished
      if (auth is AuthLoading) return null;

      // 2. Public / Preview route handling
      if (location == RouteNames.preview) return null;

      // 3. Handle Unauthenticated (or Error) states
      final isAuthenticated = auth is AuthAuthenticated;
      if (!isAuthenticated) {
        return location == RouteNames.login ? null : RouteNames.login;
      }

      // 4. Handle Authenticated states (Admins vs Clients)
      final authData = auth;
      final role = authData.role.toLowerCase();
      final isAdmin = role == 'admin';

      // Redirect from root or login to respective home dashboards
      if (location == '/' || location == RouteNames.login) {
        return isAdmin ? RouteNames.adminDashboard : RouteNames.clientHome;
      }

      // Role-based access control (RBAC) guards
      if (isAdmin && !location.startsWith('/admin') && !location.startsWith('/receipt') && !location.startsWith('/verify') && !location.startsWith('/disconnections')) {
        return RouteNames.adminDashboard;
      }

      if (!isAdmin && !location.startsWith('/client') && !location.startsWith('/receipt') && !location.startsWith('/verify')) {
        return RouteNames.clientHome;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.preview,
        builder: (context, state) => const ComponentPreviewScreen(),
      ),
      GoRoute(
        path: '/receipt/:billId',
        builder: (context, state) {
          final billId = state.pathParameters['billId']!;
          return DigitalReceiptScreen(billId: billId);
        },
      ),
      GoRoute(
        path: '/client/checkout/:billId',
        builder: (context, state) {
          final billId = state.pathParameters['billId']!;
          final initialBill = state.extra as ClientBillItem?;
          return SimulatedCheckoutScreen(
            billId: billId,
            initialBill: initialBill,
          );
        },
      ),
      GoRoute(
        path: '/client/upload-proof/:billId',
        builder: (context, state) {
          final billId = state.pathParameters['billId']!;
          final initialBill = state.extra as ClientBillItem?;
          return UploadProofScreen(
            billId: billId,
            initialBill: initialBill,
          );
        },
      ),
      GoRoute(
        path: '/verify/:paymentId',
        builder: (context, state) {
          final paymentId = state.pathParameters['paymentId']!;
          final initialProof = state.extra as PendingPaymentProof?;
          return ScreenshotReviewScreen(
            paymentId: paymentId,
            initialProof: initialProof,
          );
        },
      ),
      GoRoute(
        path: '/disconnections',
        builder: (context, state) => const DisconnectionListScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AdminShell(child: child),
        routes: [
          GoRoute(
            path: RouteNames.admin,
            redirect: (context, state) => RouteNames.adminDashboard,
          ),
          GoRoute(
            path: RouteNames.adminDashboard,
            builder: (context, state) => const AdminDashboardTab(),
          ),
          GoRoute(
            path: RouteNames.adminCustomers,
            builder: (context, state) => const AdminCustomersTab(),
          ),
          GoRoute(
            path: RouteNames.adminBilling,
            builder: (context, state) => const AdminBillingTab(),
          ),
          GoRoute(
            path: RouteNames.adminVerify,
            builder: (context, state) => const AdminVerifyTab(),
          ),
          GoRoute(
            path: RouteNames.adminSettings,
            builder: (context, state) => const AdminSettingsTab(),
          ),
        ],
      ),
      ShellRoute(
        builder: (context, state, child) => ClientShell(child: child),
        routes: [
          GoRoute(
            path: RouteNames.client,
            redirect: (context, state) => RouteNames.clientHome,
          ),
          GoRoute(
            path: RouteNames.clientHome,
            builder: (context, state) => const ClientHomeTab(),
          ),
          GoRoute(
            path: RouteNames.clientHistory,
            builder: (context, state) => const ClientHistoryTab(),
          ),
          GoRoute(
            path: RouteNames.clientProfile,
            builder: (context, state) => const ClientProfileTab(),
          ),
        ],
      ),
    ],
  );
});
