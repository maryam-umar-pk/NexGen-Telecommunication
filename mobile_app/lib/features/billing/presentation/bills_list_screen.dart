import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../domain/bill_model.dart';
import '../providers/billing_provider.dart';
import 'bill_mark_paid_sheet.dart';

class BillsListScreen extends ConsumerWidget {
  const BillsListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedMonth = ref.watch(selectedBillingMonthProvider);
    final statusFilter = ref.watch(billStatusFilterProvider);
    final searchQuery = ref.watch(billSearchQueryProvider);
    final billsAsync = ref.watch(billingProvider);
    final filteredBills = ref.watch(filteredBillsProvider);

    // Generate list of months: 6 months in past, current month, 1 month in future
    final now = DateTime.now();
    final months = <DateTime>[];
    for (var i = -6; i <= 1; i++) {
      final m = DateTime(now.year, now.month + i, 1);
      months.add(m);
    }

    if (!months.any((m) => m.year == selectedMonth.year && m.month == selectedMonth.month)) {
      months.add(selectedMonth);
      months.sort((a, b) => a.compareTo(b));
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: const Text('Monthly Bills'),
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        foregroundColor: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Generate Bills for Month',
            onPressed: () async {
              try {
                final count = await ref.read(billingProvider.notifier).generateBillsForSelectedMonth();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Successfully generated $count bills for ${DateFormat('MMMM yyyy').format(selectedMonth)}')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error generating bills: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_month,
                      size: 20,
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Billing Month:',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                          ),
                          color: isDark ? AppColors.darkCard : AppColors.lightCard,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<DateTime>(
                            value: months.any((m) => m.year == selectedMonth.year && m.month == selectedMonth.month)
                                ? months.firstWhere((m) => m.year == selectedMonth.year && m.month == selectedMonth.month)
                                : selectedMonth,
                            isDense: true,
                            dropdownColor: isDark ? AppColors.darkCard : AppColors.lightCard,
                            items: months.map((m) => DropdownMenuItem<DateTime>(
                                value: m,
                                child: Text(
                                  DateFormat('MMMM yyyy').format(m),
                                  style: theme.textTheme.bodyMedium,
                                ),
                              )).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                ref.read(selectedBillingMonthProvider.notifier).state = val;
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search customer name, phone, or area...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => ref.read(billSearchQueryProvider.notifier).state = '',
                          )
                        : null,
                    filled: true,
                    fillColor: isDark ? AppColors.darkCard : AppColors.lightCard,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onChanged: (val) => ref.read(billSearchQueryProvider.notifier).state = val,
                ),
                const SizedBox(height: 12),
                billsAsync.maybeWhen(
                  data: (allBills) {
                    final countAll = allBills.length;
                    final countUnpaid = allBills.where((b) => b.status == 'unpaid').length;
                    final countPending = allBills.where((b) => b.status == 'pending_verification').length;
                    final countPaid = allBills.where((b) => b.status == 'paid').length;
                    final countOverdue = allBills.where((b) => b.status == 'overdue').length;

                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChipItem(
                            label: 'All ($countAll)',
                            isSelected: statusFilter == 'all',
                            onSelected: () => ref.read(billStatusFilterProvider.notifier).state = 'all',
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: 'Unpaid ($countUnpaid)',
                            isSelected: statusFilter == 'unpaid',
                            onSelected: () => ref.read(billStatusFilterProvider.notifier).state = 'unpaid',
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: 'Pending ($countPending)',
                            isSelected: statusFilter == 'pending_verification',
                            onSelected: () => ref.read(billStatusFilterProvider.notifier).state = 'pending_verification',
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: 'Paid ($countPaid)',
                            isSelected: statusFilter == 'paid',
                            onSelected: () => ref.read(billStatusFilterProvider.notifier).state = 'paid',
                          ),
                          const SizedBox(width: 8),
                          _FilterChipItem(
                            label: 'Overdue ($countOverdue)',
                            isSelected: statusFilter == 'overdue',
                            onSelected: () => ref.read(billStatusFilterProvider.notifier).state = 'overdue',
                          ),
                        ],
                      ),
                    );
                  },
                  orElse: () => const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: billsAsync.when(
              data: (_) {
                if (filteredBills.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () => ref.read(billingProvider.notifier).refresh(),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.5,
                          child: EmptyStateView(
                            title: 'No Bills Found',
                            message: searchQuery.isNotEmpty || statusFilter != 'all'
                                ? 'No bills match your current filters or search query.'
                                : 'No bills generated for ${DateFormat('MMMM yyyy').format(selectedMonth)}. Tap the generate button above to create bills.',
                            icon: Icons.receipt_long_outlined,
                            actionButtonText: searchQuery.isNotEmpty || statusFilter != 'all' ? null : 'Generate Bills',
                            onActionPressed: searchQuery.isNotEmpty || statusFilter != 'all'
                                ? null
                                : () async {
                                    await ref.read(billingProvider.notifier).generateBillsForSelectedMonth();
                                  },
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(billingProvider.notifier).refresh(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredBills.length,
                    itemBuilder: (context, index) {
                      final bill = filteredBills[index];
                      return _BillCard(bill: bill);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => ErrorStateView(
                message: error.toString(),
                onRetry: () => ref.read(billingProvider.notifier).refresh(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChipItem extends StatelessWidget {
  const _FilterChipItem({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      selectedColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
      labelStyle: TextStyle(
        color: isSelected
            ? (isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent)
            : (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary),
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
      side: BorderSide(
        color: isSelected
            ? Colors.transparent
            : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  const _BillCard({required this.bill});

  final BillModel bill;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    StatusBadgeType badgeType;
    String statusText;
    switch (bill.status) {
      case 'paid':
        badgeType = StatusBadgeType.active;
        statusText = 'Paid';
        break;
      case 'unpaid':
        badgeType = StatusBadgeType.inactive;
        statusText = 'Unpaid';
        break;
      case 'pending_verification':
        badgeType = StatusBadgeType.pendingVerification;
        statusText = 'Pending Verification';
        break;
      case 'overdue':
        badgeType = StatusBadgeType.inactive;
        statusText = 'Overdue';
        break;
      default:
        badgeType = StatusBadgeType.inactive;
        statusText = bill.status;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: bill.isPaid
            ? () => context.push('/receipt/${bill.id}')
            : () => BillMarkPaidSheet.show(context, bill),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bill.customerName ?? 'Unknown Customer',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (bill.customerAddressArea != null && bill.customerAddressArea!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          bill.customerAddressArea!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                StatusBadge(
                  type: badgeType,
                  customText: statusText,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (bill.packageSpeedLabel != null || bill.packageName != null) ...[
              Row(
                children: [
                  Icon(
                    Icons.speed,
                    size: 14,
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    bill.packageSpeedLabel ?? bill.packageName ?? '',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            const Divider(height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Amount',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rs. ${bill.amountPkr}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      ),
                    ),
                  ],
                ),
                if (bill.dueDate != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Due Date',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('dd MMM yyyy').format(bill.dueDate!),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            if (!bill.isPaid) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => BillMarkPaidSheet.show(context, bill),
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Mark Paid'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    foregroundColor: isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ));
  }
}
