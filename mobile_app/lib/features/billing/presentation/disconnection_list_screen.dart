import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/error_mapper.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../admin_dashboard/providers/dashboard_provider.dart';
import '../../customers/data/customers_repository.dart';
import '../../customers/domain/customer_model.dart';
import '../../customers/providers/customers_provider.dart';
import '../domain/bill_model.dart';
import '../providers/billing_provider.dart';

class DisconnectionItem {
  DisconnectionItem({required this.bill, required this.customer});

  final BillModel bill;
  final CustomerModel customer;
}

class DisconnectionListScreen extends ConsumerWidget {
  const DisconnectionListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final billsAsync = ref.watch(billingProvider);
    final customersAsync = ref.watch(customersProvider);

    final isLoading = billsAsync.isLoading || customersAsync.isLoading;
    final hasError = billsAsync.hasError || customersAsync.hasError;

    if (isLoading && !billsAsync.hasValue && !customersAsync.hasValue) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        appBar: AppBar(
          title: const Text(
            'Disconnection List',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (hasError && !billsAsync.hasValue && !customersAsync.hasValue) {
      final err = billsAsync.error ?? customersAsync.error;
      return Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        appBar: AppBar(
          title: const Text(
            'Disconnection List',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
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
                    'Failed to Load Disconnections',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    err != null ? ErrorMapper.map(err) : 'Could not fetch bills or customers.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    text: 'Retry',
                    onPressed: () {
                      ref.invalidate(billingProvider);
                      ref.invalidate(customersProvider);
                    },
                    isFullWidth: false,
                    semanticsLabel: 'Retry loading disconnections',
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final bills = billsAsync.valueOrNull ?? [];
    final customers = customersAsync.valueOrNull ?? [];

    final customerMap = {for (final c in customers) c.id: c};
    final disconnectionList = <DisconnectionItem>[];

    for (final bill in bills) {
      if (bill.status == 'overdue') {
        final customer = customerMap[bill.customerId];
        if (customer != null && customer.connectionStatus == 'active') {
          disconnectionList.add(DisconnectionItem(bill: bill, customer: customer));
        }
      }
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text(
          'Disconnection List',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (disconnectionList.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: AppButton(
                  text: 'Share List to Technician',
                  icon: Icons.share,
                  minHeight: 36,
                  isFullWidth: false,
                  variant: AppButtonVariant.primary,
                  onPressed: () => _shareList(context, disconnectionList),
                ),
              ),
            ),
        ],
      ),
      body: disconnectionList.isEmpty
          ? EmptyStateView(
              title: 'No Disconnections Required',
              message: 'All active customers are up to date on their bills.',
              icon: Icons.check_circle_outline,
              actionButtonText: 'Refresh',
              onActionPressed: () {
                ref.invalidate(billingProvider);
                ref.invalidate(customersProvider);
              },
            )
          : RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(billingProvider);
                ref.invalidate(customersProvider);
              },
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: disconnectionList.length,
                itemBuilder: (context, index) {
                  final item = disconnectionList[index];
                  return _DisconnectionCard(
                    item: item,
                    onMarkDisconnected: () => _showDisconnectConfirmation(context, ref, item.customer),
                  );
                },
              ),
            ),
    );
  }

  Future<void> _shareList(BuildContext context, List<DisconnectionItem> list) async {
    final buffer = StringBuffer();
    buffer.writeln('🚨 OVERDUE DISCONNECTION LIST 🚨');
    buffer.writeln('Total Active Overdue: ${list.length}\n');
    for (var i = 0; i < list.length; i++) {
      final item = list[i];
      final c = item.customer;
      final b = item.bill;
      final dueDateStr = b.dueDate != null
          ? '${b.dueDate!.year}-${b.dueDate!.month.toString().padLeft(2, '0')}-${b.dueDate!.day.toString().padLeft(2, '0')}'
          : 'N/A';
      buffer.writeln('${i + 1}. Name: ${c.fullName}');
      buffer.writeln('   Phone: ${c.phone}');
      buffer.writeln('   Area: ${c.addressArea}');
      buffer.writeln('   Package: ${c.packageName ?? c.packageId}');
      buffer.writeln('   Amount: PKR ${b.amountPkr}');
      buffer.writeln('   Due Date: $dueDateStr');
      buffer.writeln('');
    }
    final message = buffer.toString().trim();
    final url = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');

    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await Clipboard.setData(ClipboardData(text: message));
        if (context.mounted) {
          AppToast.showSuccess(context, 'Copied disconnection list to clipboard');
        }
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: message));
      if (context.mounted) {
        AppToast.showSuccess(context, 'Copied disconnection list to clipboard');
      }
    }
  }

  void _showDisconnectConfirmation(BuildContext context, WidgetRef ref, CustomerModel customer) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        return Container(
          padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Mark Disconnected',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Close dialog',
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Are you sure you want to mark ${customer.fullName} as disconnected?',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkWarningSurface : AppColors.lightWarningSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isDark ? AppColors.darkWarning.withOpacity(0.3) : AppColors.lightWarning.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_outlined,
                      color: isDark ? AppColors.darkWarning : AppColors.lightWarning,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'This will change the customer\'s connection status to suspended.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? AppColors.darkWarning : AppColors.lightWarning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      text: 'Cancel',
                      variant: AppButtonVariant.outlined,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: AppButton(
                      text: 'Confirm Suspend',
                      variant: AppButtonVariant.destructive,
                      onPressed: () async {
                        try {
                          await ref.read(customersRepositoryProvider).updateConnectionStatus(
                                customerId: customer.id,
                                status: 'suspended',
                              );
                          ref.invalidate(customersProvider);
                          ref.invalidate(billingProvider);
                          ref.invalidate(dashboardProvider);

                          if (context.mounted) {
                            Navigator.pop(context);
                            AppToast.showSuccess(
                              context,
                              'Customer ${customer.fullName} marked as suspended',
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            AppToast.showError(context, 'Failed to update status: $e');
                          }
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DisconnectionCard extends StatelessWidget {
  const _DisconnectionCard({
    required this.item,
    required this.onMarkDisconnected,
  });

  final DisconnectionItem item;
  final VoidCallback onMarkDisconnected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final customer = item.customer;
    final bill = item.bill;
    final dueDateStr = bill.dueDate != null
        ? '${bill.dueDate!.year}-${bill.dueDate!.month.toString().padLeft(2, '0')}-${bill.dueDate!.day.toString().padLeft(2, '0')}'
        : 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  customer.fullName,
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
                    color: isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'PKR ${bill.amountPkr}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkError : AppColors.lightError,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.phone_outlined,
                size: 16,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  customer.phone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  customer.addressArea,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Package: ${customer.packageName ?? customer.packageId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Due: $dueDateStr',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark ? AppColors.darkError : AppColors.lightError,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              text: 'Mark Disconnected',
              variant: AppButtonVariant.destructive,
              icon: Icons.power_off,
              onPressed: onMarkDisconnected,
            ),
          ),
        ],
      ),
    );
  }
}
