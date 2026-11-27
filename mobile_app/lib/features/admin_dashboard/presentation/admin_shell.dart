import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/route_names.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../features/auth/providers/auth_provider.dart';
import '../../../features/settings/providers/theme_provider.dart';
import '../../billing/presentation/bills_list_screen.dart';
import '../../billing/presentation/pending_verifications_screen.dart';
import '../../billing/providers/billing_provider.dart';
import '../../customers/presentation/customers_directory_screen.dart';
import '../../packages/presentation/packages_screen.dart';
import '../../reminders/presentation/reminders_queue_screen.dart';
import '../../reminders/providers/reminders_provider.dart';
import 'admin_dashboard_screen.dart';

class AdminShell extends ConsumerWidget {
  const AdminShell({required this.child, super.key});

  final Widget child;

  int _calculateSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    if (location.startsWith(RouteNames.adminCustomers)) return 1;
    if (location.startsWith(RouteNames.adminBilling)) return 2;
    if (location.startsWith(RouteNames.adminVerify)) return 3;
    if (location.startsWith(RouteNames.adminSettings)) return 4;
    return 0; // Dashboard
  }

  void _onItemTapped(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go(RouteNames.adminDashboard);
        break;
      case 1:
        context.go(RouteNames.adminCustomers);
        break;
      case 2:
        context.go(RouteNames.adminBilling);
        break;
      case 3:
        context.go(RouteNames.adminVerify);
        break;
      case 4:
        context.go(RouteNames.adminSettings);
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeMode = ref.watch(themeModeProvider);
    final selectedIndex = _calculateSelectedIndex(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'NexGen Telecommunication',
          style: theme.textTheme.titleLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        foregroundColor: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
        elevation: 0,
        actions: [
          Consumer(
            builder: (context, ref, child) {
              final dueSoon = ref.watch(dueSoonBillsProvider);
              final dueToday = ref.watch(dueTodayBillsProvider);
              final overdue = ref.watch(overdueBillsProvider);
              final totalReminders = dueSoon.length + dueToday.length + overdue.length;

              return Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chat),
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RemindersQueueScreen(),
                        ),
                      );
                    },
                    tooltip: 'Reminders & WhatsApp Queue',
                  ),
                  if (totalReminders > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          '$totalReminders',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          IconButton(
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : themeMode == ThemeMode.light
                      ? Icons.light_mode
                      : Icons.brightness_auto,
            ),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () {
              final nextMode = themeMode == ThemeMode.system
                  ? ThemeMode.light
                  : themeMode == ThemeMode.light
                      ? ThemeMode.dark
                      : ThemeMode.system;
              ref.read(themeModeProvider.notifier).setThemeMode(nextMode);
            },
            tooltip: 'Toggle Theme',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => ref.read(authProvider.notifier).signOut(),
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) => _onItemTapped(context, index),
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        indicatorColor: isDark ? AppColors.darkPrimarySurface : AppColors.lightPrimarySurface,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Customers',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Billing',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_outlined),
            selectedIcon: Icon(Icons.verified),
            label: 'Verify',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class AdminDashboardTab extends ConsumerWidget {
  const AdminDashboardTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminDashboardScreen(
      onOpenCustomers: () => context.go(RouteNames.adminCustomers),
      onOpenVerifyQueue: () => context.go(RouteNames.adminVerify),
      onOpenOverdueBills: () {
        ref.read(billStatusFilterProvider.notifier).state = 'overdue';
        context.go(RouteNames.adminBilling);
      },
    );
}

class AdminCustomersTab extends StatelessWidget {
  const AdminCustomersTab({super.key});

  @override
  Widget build(BuildContext context) => const CustomersDirectoryScreen();
}

class AdminBillingTab extends StatelessWidget {
  const AdminBillingTab({super.key});

  @override
  Widget build(BuildContext context) => const BillsListScreen();
}

class AdminVerifyTab extends StatelessWidget {
  const AdminVerifyTab({super.key});

  @override
  Widget build(BuildContext context) => const PendingVerificationsScreen();
}

class AdminSettingsTab extends StatelessWidget {
  const AdminSettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Admin Settings & Management',
          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 0,
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1,
            ),
          ),
          child: ListTile(
            leading: Icon(
              Icons.wifi_tethering,
              color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            ),
            title: const Text(
              'Internet Packages',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: const Text(
              'Manage speed tiers, pricing, and active packages',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PackagesScreen()),
              );
            },
          ),
        ),
      ],
    );
  }
}
