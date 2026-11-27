import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/empty_state_view.dart';
import '../../../core/widgets/status_badge.dart';
import '../../admin_dashboard/providers/dashboard_provider.dart';
import '../../billing/presentation/bill_mark_paid_sheet.dart';
import '../../billing/providers/billing_provider.dart';
import '../domain/customer_model.dart';
import '../providers/customers_provider.dart';
import 'customer_form_screen.dart';

class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customerId,
  });

  final String customerId;

  @override
  ConsumerState<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> {
  bool _isUpdatingStatus = false;

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _updateStatus(String newStatus) async {
    setState(() => _isUpdatingStatus = true);
    try {
      await ref.read(customersProvider.notifier).updateStatus(widget.customerId, newStatus);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Customer status updated to ${newStatus.toUpperCase()}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUpdatingStatus = false);
      }
    }
  }

  Future<void> _launchWhatsApp(String phone) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty) return;
    final waPhone = cleanPhone.startsWith('0') ? '92${cleanPhone.substring(1)}' : cleanPhone;
    final uri = Uri.parse('https://wa.me/$waPhone');
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp is unavailable on this device')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('WhatsApp is unavailable on this device')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final customersAsync = ref.watch(customersProvider);
    final billingAsync = ref.watch(billingProvider);

    CustomerModel? customer;
    final customers = customersAsync.valueOrNull;
    if (customers != null) {
      for (final c in customers) {
        if (c.id == widget.customerId) {
          customer = c;
          break;
        }
      }
    }

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        title: Text(customer?.fullName ?? 'Customer Details'),
        actions: [
          if (customer != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Customer',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CustomerFormScreen(customer: customer),
                  ),
                );
              },
            ),
        ],
      ),
      body: customersAsync.when(
        data: (_) {
          if (customer == null) {
            return const Center(
              child: EmptyStateView(
                title: 'Customer Not Found',
                message: 'This subscriber may have been deleted or does not exist.',
                icon: Icons.person_off_outlined,
              ),
            );
          }

          StatusBadgeType statusType;
          switch (customer.connectionStatus.toLowerCase()) {
            case 'active':
              statusType = StatusBadgeType.active;
              break;
            case 'suspended':
              statusType = StatusBadgeType.suspended;
              break;
            case 'inactive':
            default:
              statusType = StatusBadgeType.inactive;
              break;
          }

          final packageName = customer.packageName ?? 'No Package Assigned';
          final speedLabel = customer.packageSpeedLabel ?? '';
          final monthlyPrice = customer.monthlyPricePkr != null ? 'PKR ${customer.monthlyPricePkr}' : '—';

          final isSuspended = customer.connectionStatus.toLowerCase() == 'suspended';
          final customerBills = billingAsync.valueOrNull?.where((b) => b.customerId == widget.customerId || b.customerName == customer?.fullName).toList() ?? [];
          final hasZeroUnpaidOrOverdue = customerBills.every((b) => b.status.toLowerCase() == 'paid');
          final showReactivateBanner = isSuspended && hasZeroUnpaidOrOverdue;

          return RefreshIndicator(
            onRefresh: () => ref.read(customersProvider.notifier).refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (showReactivateBanner) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkSuccessSurface : AppColors.lightSuccessSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          color: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ready to Reactivate',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'All bills are paid. Customer can be reactivated.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          onPressed: _isUpdatingStatus ? null : () async {
                            setState(() => _isUpdatingStatus = true);
                            try {
                              await ref.read(customersProvider.notifier).updateConnectionStatus(
                                customerId: customer!.id,
                                status: 'active',
                              );
                              ref.invalidate(customersProvider);
                              ref.invalidate(dashboardProvider);
                              if (mounted) {
                                AppToast.showSuccess(context, 'Customer reactivated successfully');
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Failed to reactivate: $e'), backgroundColor: Colors.red),
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _isUpdatingStatus = false);
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text('Reactivate (Active)'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                // 1. Profile Card
                Card(
                  elevation: 0,
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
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
                                customer.fullName,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            StatusBadge(type: statusType),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(context, Icons.phone_outlined, 'Phone', customer.phone),
                        const SizedBox(height: 8),
                        _buildInfoRow(context, Icons.location_on_outlined, 'Area / Address', customer.addressArea),
                        if (customer.email != null && customer.email!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildInfoRow(context, Icons.email_outlined, 'Email', customer.email!),
                        ],
                        if (customer.cnic != null && customer.cnic!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildInfoRow(context, Icons.badge_outlined, 'CNIC', customer.cnic!),
                        ],
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Account Type',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: customer.hasAppLogin
                                    ? (isDark ? AppColors.darkSuccessSurface : AppColors.lightSuccessSurface)
                                    : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: customer.hasAppLogin
                                      ? (isDark ? AppColors.darkSuccess : AppColors.lightSuccess)
                                      : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    customer.hasAppLogin ? Icons.phone_android : Icons.money,
                                    size: 14,
                                    color: customer.hasAppLogin
                                        ? (isDark ? AppColors.darkSuccess : AppColors.lightSuccess)
                                        : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    customer.hasAppLogin ? 'App User' : 'Cash Only',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: customer.hasAppLogin
                                          ? (isDark ? AppColors.darkSuccess : AppColors.lightSuccess)
                                          : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 2. Package & Billing Card
                Card(
                  elevation: 0,
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Package & Billing',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildInfoRow(context, Icons.wifi, 'Package', packageName),
                        if (speedLabel.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          _buildInfoRow(context, Icons.speed, 'Speed', speedLabel),
                        ],
                        const SizedBox(height: 8),
                        _buildInfoRow(context, Icons.payments_outlined, 'Monthly Price', monthlyPrice),
                        const SizedBox(height: 8),
                        _buildInfoRow(context, Icons.calendar_today_outlined, 'Billing Day', 'Day ${customer.billingDay} of every month'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Quick Actions Section
                Card(
                  elevation: 0,
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quick Actions',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Status Toggle Dropdown
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Connection Status',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                ),
                              ),
                            ),
                            if (_isUpdatingStatus)
                              const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              DropdownButton<String>(
                                value: customer.connectionStatus.toLowerCase(),
                                underline: const SizedBox.shrink(),
                                items: const [
                                  DropdownMenuItem(value: 'active', child: Text('Active')),
                                  DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                                  DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                                ],
                                onChanged: (val) {
                                  if (val != null && val != customer!.connectionStatus.toLowerCase()) {
                                    _updateStatus(val);
                                  }
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        // WhatsApp Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _launchWhatsApp(customer!.phone),
                            icon: const Icon(Icons.chat, color: Colors.white),
                            label: const Text('Open WhatsApp Reminder (`wa.me`)', style: TextStyle(color: Colors.white)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF25D366),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Billing History Section Card
                Card(
                  elevation: 0,
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Billing History',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            billingAsync.maybeWhen(
                              data: (bills) {
                                final customerBills = bills.where((b) => b.customerId == widget.customerId || b.customerName == customer?.fullName).toList();
                                return Text(
                                  '${customerBills.length} bills',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                  ),
                                );
                              },
                              orElse: () => const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        billingAsync.when(
                          data: (bills) {
                            final customerBills = bills.where((b) => b.customerId == widget.customerId || b.customerName == customer?.fullName).toList();
                            if (customerBills.isEmpty) {
                              return Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.receipt_long_outlined,
                                        size: 40,
                                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'No invoices generated for this customer yet.',
                                        textAlign: TextAlign.center,
                                        style: theme.textTheme.bodyMedium?.copyWith(
                                          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: customerBills.length,
                              separatorBuilder: (_, _) => const Divider(height: 16),
                              itemBuilder: (context, index) {
                                final bill = customerBills[index];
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

                                return InkWell(
                                  onTap: bill.isPaid
                                      ? () => context.push('/receipt/${bill.id}')
                                      : () => BillMarkPaidSheet.show(context, bill),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                bill.packageName ?? 'Monthly Bill',
                                                style: theme.textTheme.bodyMedium?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                bill.dueDate != null
                                                    ? 'Due: ${_formatDate(bill.dueDate!)}'
                                                    : 'Rs. ${bill.amountPkr}',
                                                style: theme.textTheme.bodySmall?.copyWith(
                                                  color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              'Rs. ${bill.amountPkr}',
                                              style: theme.textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.bold,
                                                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                StatusBadge(
                                                  type: badgeType,
                                                  customText: statusText,
                                                ),
                                                if (!bill.isPaid) ...[
                                                  const SizedBox(width: 8),
                                                  TextButton(
                                                    onPressed: () => BillMarkPaidSheet.show(context, bill),
                                                    style: TextButton.styleFrom(
                                                      padding: EdgeInsets.zero,
                                                      minimumSize: const Size(50, 24),
                                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                    ),
                                                    child: const Text('Mark Paid', style: TextStyle(fontSize: 12)),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                          loading: () => const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
                          error: (err, _) => Text('Error loading bills: $err'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
