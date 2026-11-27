import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/error_mapper.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../providers/dashboard_provider.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({
    super.key,
    this.onNavigateToTab,
    this.onOpenVerifyQueue,
    this.onOpenOverdueBills,
    this.onOpenCustomers,
  });

  final ValueChanged<int>? onNavigateToTab;
  final VoidCallback? onOpenVerifyQueue;
  final VoidCallback? onOpenOverdueBills;
  final VoidCallback? onOpenCustomers;

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  bool _isGenerating = false;

  Future<void> _handleGenerateBills() async {
    if (_isGenerating) return;
    setState(() {
      _isGenerating = true;
    });
    try {
      final count = await ref.read(dashboardProvider.notifier).generateMissingBills();
      if (!mounted) return;
      if (count > 0) {
        AppToast.showSuccess(context, 'Generated $count new bills');
      } else {
        AppToast.showSuccess(context, 'All active subscribers already billed (0 duplicates)');
      }
    } catch (e) {
      if (!mounted) return;
      AppToast.showError(context, e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dashboardAsync = ref.watch(dashboardProvider);

    final now = DateTime.now();
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    final monthName = '${months[now.month - 1]} ${now.year}';

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Text(
          'ISP Billing Hub',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          ),
        ),
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(dashboardProvider.notifier).refresh();
        },
        child: dashboardAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (error, stack) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SizedBox(height: 100),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: isDark ? AppColors.darkError : AppColors.lightError,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Failed to load dashboard',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ErrorMapper.map(error),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    AppButton(
                      text: 'Retry',
                      onPressed: () {
                        ref.invalidate(dashboardProvider);
                      },
                      isFullWidth: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
          data: (kpis) {
            final collectedStr = 'PKR ${kpis.collectedPkr}';
            final pendingStr = 'PKR ${kpis.pendingPkr}';

            return ListView(
              padding: const EdgeInsets.all(16),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                // Header / Month Overview
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '$monthName Overview',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isDark ? AppColors.darkPrimarySurface : AppColors.lightPrimarySurface,
                          borderRadius: BorderRadius.circular(9999),
                        ),
                        child: Text(
                          monthName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2-column KPI grid
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.6,
                  children: [
                    _KpiCard(
                      label: 'Active Customers',
                      value: kpis.activeCustomers.toString(),
                      icon: Icons.check_circle_outline,
                      iconColor: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                      onTap: widget.onOpenCustomers,
                    ),
                    _KpiCard(
                      label: 'Suspended Customers',
                      value: kpis.suspendedCustomers.toString(),
                      icon: Icons.block_outlined,
                      iconColor: isDark ? AppColors.darkError : AppColors.lightError,
                      onTap: widget.onOpenCustomers,
                    ),
                    _KpiCard(
                      label: 'Collected (PKR)',
                      value: collectedStr,
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                    ),
                    _KpiCard(
                      label: 'Pending (PKR)',
                      value: pendingStr,
                      icon: Icons.pending_actions_outlined,
                      iconColor: isDark ? AppColors.darkWarning : AppColors.lightWarning,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Action Queues Section Header
                Text(
                  'Action Queues',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                const SizedBox(height: 12),

                // Pending Verifications Queue Card
                _QueueCard(
                  title: 'Pending Verifications',
                  count: kpis.pendingVerificationsCount,
                  surfaceColor: isDark ? AppColors.darkPrimarySurface : AppColors.lightPrimarySurface,
                  textColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  icon: Icons.hourglass_top_rounded,
                  onTap: widget.onOpenVerifyQueue,
                ),
                const SizedBox(height: 12),

                // Due for Disconnection Queue Card
                _QueueCard(
                  title: 'Due for Disconnection',
                  count: kpis.dueForDisconnectionCount,
                  surfaceColor: isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface,
                  textColor: isDark ? AppColors.darkError : AppColors.lightError,
                  icon: Icons.warning_amber_rounded,
                  onTap: () => context.push('/disconnections'),
                ),
                const SizedBox(height: 24),

                // Generate Missing Bills Button
                AppButton(
                  text: 'Generate Missing Bills',
                  icon: Icons.playlist_add_rounded,
                  variant: AppButtonVariant.tonal,
                  isLoading: _isGenerating,
                  onPressed: _handleGenerateBills,
                  semanticsLabel: 'Generate missing bills for active subscribers',
                ),
                const SizedBox(height: 32),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Icon(icon, size: 18, color: iconColor),
                ],
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.title,
    required this.count,
    required this.surfaceColor,
    required this.textColor,
    required this.icon,
    this.onTap,
  });

  final String title;
  final int count;
  final Color surfaceColor;
  final Color textColor;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: surfaceColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: textColor.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: textColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: textColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  count.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: textColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
