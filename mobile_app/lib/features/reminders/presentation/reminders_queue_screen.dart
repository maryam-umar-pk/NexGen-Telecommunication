import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/whatsapp_launcher.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../billing/domain/bill_model.dart';
import '../../billing/providers/billing_provider.dart';
import '../providers/reminders_provider.dart';

final remindersProvider = remindersNotifierProvider;

class RemindersQueueScreen extends ConsumerWidget {
  const RemindersQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueSoon = ref.watch(dueSoonBillsProvider);
    final dueToday = ref.watch(dueTodayBillsProvider);
    final overdue = ref.watch(overdueBillsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reminders Queue'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Due Soon (${dueSoon.length})'),
              Tab(text: 'Due Today (${dueToday.length})'),
              Tab(text: 'Overdue (${overdue.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ReminderBillList(
              bills: dueSoon,
              stage: ReminderStage.dueSoon,
            ),
            _ReminderBillList(
              bills: dueToday,
              stage: ReminderStage.dueToday,
            ),
            _ReminderBillList(
              bills: overdue,
              stage: ReminderStage.overdue,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReminderBillList extends ConsumerWidget {
  const _ReminderBillList({
    required this.bills,
    required this.stage,
  });

  final List<BillModel> bills;
  final ReminderStage stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (bills.isEmpty) {
      String title;
      String message;
      switch (stage) {
        case ReminderStage.dueSoon:
          title = 'No Bills Due Soon';
          message = 'There are no bills due in 1 to 3 days.';
          break;
        case ReminderStage.dueToday:
          title = 'No Bills Due Today';
          message = 'There are no bills due today.';
          break;
        case ReminderStage.overdue:
          title = 'No Overdue Bills';
          message = 'All customer bills are up to date!';
          break;
      }
      return RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(billingProvider);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.6,
              child: EmptyStateView(
                title: title,
                message: message,
                icon: Icons.check_circle_outline,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(billingProvider);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: bills.length,
        itemBuilder: (context, index) {
          final bill = bills[index];
          return _BillReminderCard(
            bill: bill,
            stage: stage,
          );
        },
      ),
    );
  }
}

class _BillReminderCard extends ConsumerWidget {
  const _BillReminderCard({
    required this.bill,
    required this.stage,
  });

  final BillModel bill;
  final ReminderStage stage;

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'N/A';
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  String _formatMonth(DateTime? dt) {
    if (dt == null) return 'Current Month';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec'
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final customerName = bill.customerName ?? 'Customer';
    final phone = bill.customerPhone ?? '';
    final area = bill.customerAddressArea ?? '';
    final packageName = bill.packageName ?? 'Internet Package';
    final amountPkr = bill.amountPkr;
    final dueDateLabel = _formatDate(bill.dueDate);
    final billingMonthLabel = _formatMonth(bill.billingMonth);
    final wasRemindedToday = bill.wasRemindedToday;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    customerName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (wasRemindedToday)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSuccessSurface
                          : AppColors.lightSuccessSurface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 14,
                          color: isDark
                              ? AppColors.darkSuccess
                              : AppColors.lightSuccess,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Reminded Today',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isDark
                                ? AppColors.darkSuccess
                                : AppColors.lightSuccess,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.phone_outlined,
                    size: 14, color: theme.colorScheme.secondary),
                const SizedBox(width: 6),
                Text(
                  phone,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary,
                  ),
                ),
                if (area.isNotEmpty) ...[
                  const Text(' • '),
                  Icon(Icons.location_on_outlined,
                      size: 14, color: theme.colorScheme.secondary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      area,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      packageName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Due: $dueDateLabel',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  'PKR $amountPkr',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(
              text: 'Send via WhatsApp',
              icon: Icons.chat,
              variant: AppButtonVariant.primary,
              onPressed: () async {
                final launched = await WhatsAppLauncher.openWhatsAppReminder(
                  phone: phone,
                  stage: stage,
                  customerName: customerName,
                  packageName: packageName,
                  amountPkr: amountPkr,
                  billingMonthLabel: billingMonthLabel,
                  dueDateLabel: dueDateLabel,
                );

                if (launched) {
                  await ref
                      .read(remindersProvider.notifier)
                      .recordReminderSent(bill.id);
                } else {
                  if (context.mounted) {
                    AppToast.showWarning(
                        context, 'WhatsApp is not installed on this device');
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
