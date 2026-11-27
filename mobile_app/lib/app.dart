import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_bottom_sheet.dart';
import 'core/widgets/app_button.dart';
import 'core/widgets/app_dropdown_sheet.dart';
import 'core/widgets/app_text_input.dart';
import 'core/widgets/app_toast.dart';
import 'core/widgets/empty_state_view.dart';
import 'core/widgets/kpi_summary_card.dart';
import 'core/widgets/status_badge.dart';
import 'features/settings/providers/theme_provider.dart';

class NexGenApp extends ConsumerWidget {
  const NexGenApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'NexGen Telecommunication Billing Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}

class ComponentPreviewScreen extends ConsumerStatefulWidget {
  const ComponentPreviewScreen({super.key});

  @override
  ConsumerState<ComponentPreviewScreen> createState() => _ComponentPreviewScreenState();
}

class _ComponentPreviewScreenState extends ConsumerState<ComponentPreviewScreen> {
  bool _isOffline = true;
  bool _showEmptyState = false;
  bool _showErrorState = false;
  bool _isKpiLoading = false;
  bool _isKpiError = false;

  final TextEditingController _textController = TextEditingController();
  final TextEditingController _pinController = TextEditingController();
  String? _selectedPackage;
  final List<String> _packages = ['Basic 10Mbps', 'Standard 20Mbps', 'Premium 50Mbps', 'Ultra 100Mbps'];

  @override
  void dispose() {
    _textController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('NexGen Telecommunication Component Preview'),
        actions: [
          IconButton(
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.dark_mode
                  : themeMode == ThemeMode.light
                      ? Icons.light_mode
                      : Icons.brightness_auto,
            ),
            onPressed: () {
              final nextMode = themeMode == ThemeMode.system
                  ? ThemeMode.light
                  : themeMode == ThemeMode.light
                      ? ThemeMode.dark
                      : ThemeMode.system;
              ref.read(themeModeProvider.notifier).setThemeMode(nextMode);
            },
            tooltip: 'Toggle Theme (Current: ${themeMode.name})',
          ),
        ],
      ),
      body: Column(
        children: [
          OfflineBanner(isOffline: _isOffline),
          Expanded(
            child: _showEmptyState
                ? EmptyStateView(
                    title: 'No Subscribers Found',
                    message: 'Get started by adding your first active subscriber package or record.',
                    icon: Icons.people_outline,
                    actionButtonText: 'Reset Preview',
                    onActionPressed: () => setState(() => _showEmptyState = false),
                  )
                : _showErrorState
                    ? ErrorStateView(
                        title: 'Failed to Load Preview',
                        message: 'Could not connect to Supabase backend service.',
                        onRetry: () => setState(() => _showErrorState = false),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          // Section: Theme & Controls
                          Text('Theme & Status Controls', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              AppButton(
                                text: _isOffline ? 'Hide Offline' : 'Show Offline',
                                variant: AppButtonVariant.secondary,
                                icon: _isOffline ? Icons.wifi : Icons.wifi_off,
                                onPressed: () => setState(() => _isOffline = !_isOffline),
                                isFullWidth: false,
                              ),
                              AppButton(
                                text: 'Empty State',
                                variant: AppButtonVariant.secondary,
                                icon: Icons.inbox,
                                onPressed: () => setState(() => _showEmptyState = true),
                                isFullWidth: false,
                              ),
                              AppButton(
                                text: 'Error State',
                                variant: AppButtonVariant.secondary,
                                icon: Icons.error_outline,
                                onPressed: () => setState(() => _showErrorState = true),
                                isFullWidth: false,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Section: Toasts & Bottom Sheets
                          Text('Toasts & Bottom Sheets', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              AppButton(
                                text: 'Show Success',
                                variant: AppButtonVariant.tonal,
                                icon: Icons.check,
                                onPressed: () => AppToast.showSuccess(context, 'Operation completed successfully!'),
                                isFullWidth: false,
                              ),
                              AppButton(
                                text: 'Show Warning',
                                variant: AppButtonVariant.tonal,
                                icon: Icons.warning,
                                onPressed: () => AppToast.showWarning(context, 'Device storage is running low.'),
                                isFullWidth: false,
                              ),
                              AppButton(
                                text: 'Show Error',
                                variant: AppButtonVariant.destructive,
                                icon: Icons.error,
                                onPressed: () => AppToast.showError(context, 'Failed to save billing record.'),
                                isFullWidth: false,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            text: 'Open Bottom Sheet Preview',
                            variant: AppButtonVariant.primary,
                            icon: Icons.vertical_align_top,
                            onPressed: () {
                              AppBottomSheet.show<void>(
                                context: context,
                                title: 'Configure Payment Method',
                                ctaFooterText: 'Confirm & Save',
                                onCtaPressed: () {
                                  Navigator.pop(context);
                                  AppToast.showSuccess(context, 'Payment method saved!');
                                },
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Select your preferred simulated checkout method for recurring subscriber billing.',
                                    ),
                                    const SizedBox(height: 16),
                                    ListTile(
                                      leading: const Icon(Icons.account_balance_wallet, color: Colors.green),
                                      title: const Text('JazzCash Wallet'),
                                      subtitle: const Text('0300-1234567'),
                                      trailing: const Icon(Icons.check_circle, color: Colors.green),
                                      onTap: () {},
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.payment, color: Colors.orange),
                                      title: const Text('EasyPaisa Wallet'),
                                      subtitle: const Text('0345-7654321'),
                                      onTap: () {},
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 24),

                          // Section: Status Badges
                          Text('Status Badges (8 Types)', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 12),
                          const Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              StatusBadge(type: StatusBadgeType.paid),
                              StatusBadge(type: StatusBadgeType.unpaid),
                              StatusBadge(type: StatusBadgeType.pendingVerification),
                              StatusBadge(type: StatusBadgeType.overdue),
                              StatusBadge(type: StatusBadgeType.active),
                              StatusBadge(type: StatusBadgeType.suspended),
                              StatusBadge(type: StatusBadgeType.inactive),
                              StatusBadge(type: StatusBadgeType.remindedToday),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Section: KPI Summary Cards
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('KPI Summary Cards', style: theme.textTheme.titleLarge),
                              Wrap(
                                spacing: 8,
                                children: [
                                  AppButton(
                                    text: _isKpiLoading ? 'Stop Loading' : 'Simulate Loading',
                                    variant: AppButtonVariant.secondary,
                                    onPressed: () => setState(() => _isKpiLoading = !_isKpiLoading),
                                  ),
                                  AppButton(
                                    text: _isKpiError ? 'Clear Error' : 'Simulate Error',
                                    variant: AppButtonVariant.secondary,
                                    onPressed: () => setState(() => _isKpiError = !_isKpiError),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            childAspectRatio: 1.6,
                            children: [
                              KpiSummaryCard(
                                title: 'Total Subscribers',
                                value: '560',
                                subtitle: '+12 this month',
                                icon: Icons.people_outline,
                                isLoading: _isKpiLoading,
                                isError: _isKpiError,
                                onRetry: () => setState(() => _isKpiError = false),
                              ),
                              const KpiSummaryCard(
                                title: 'Total Collected',
                                value: 'PKR 1.24M',
                                subtitle: '94% collection rate',
                                icon: Icons.account_balance_wallet_outlined,
                              ),
                              const KpiSummaryCard(
                                title: 'Pending Verifications',
                                value: '14',
                                subtitle: 'Action required',
                                icon: Icons.hourglass_top_outlined,
                              ),
                              const KpiSummaryCard(
                                title: 'Overdue Accounts',
                                value: '18',
                                subtitle: 'Requires follow-up',
                                icon: Icons.warning_amber_outlined,
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // Section: Inputs & Dropdown Pickers
                          Text('Form Inputs & Pickers', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 12),
                          AppTextInput(
                            label: 'Subscriber Phone Number',
                            hint: 'Enter 11-digit mobile number',
                            controller: _textController,
                            keyboardType: TextInputType.phone,
                            prefixIcon: Icons.phone,
                          ),
                          const SizedBox(height: 16),
                          AppTextInput(
                            label: 'Secure PIN / Password',
                            hint: 'Enter 4-digit PIN',
                            controller: _pinController,
                            obscureText: true,
                            isPinField: true,
                            prefixIcon: Icons.lock,
                          ),
                          const SizedBox(height: 16),
                          AppDropdownSheet<String>(
                            label: 'Select Internet Package',
                            hint: 'Choose speed tier...',
                            selectedValue: _selectedPackage,
                            items: _packages,
                            itemLabelBuilder: (pkg) => pkg,
                            onChanged: (pkg) => setState(() => _selectedPackage = pkg),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}
