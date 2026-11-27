import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/billing/data/billing_repository.dart';
import '../theme/app_tokens.dart';
import '../utils/whatsapp_launcher.dart';

final digitalReceiptProvider = FutureProvider.family
    .autoDispose<DigitalReceiptData, String>((ref, billId) async => ref.read(billingRepositoryProvider).fetchReceiptByBillId(billId));

class DigitalReceiptScreen extends ConsumerWidget {
  const DigitalReceiptScreen({
    super.key,
    required this.billId,
  });

  final String billId;

  String _formatBillingMonth(DateTime date) {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    if (date.month >= 1 && date.month <= 12) {
      return '${monthNames[date.month - 1]} ${date.year}';
    }
    return '${date.year}-${date.month}';
  }

  String _formatPaidAt(DateTime dt) {
    const monthNames = [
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
    final month = monthNames[dt.month - 1];
    final day = dt.day;
    final hour = dt.hour;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final hour12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '$day $month, $hour12:$minute $period';
  }

  String _buildReceiptText(DigitalReceiptData receipt) {
    final monthLabel = _formatBillingMonth(receipt.billingMonth);
    final paidAtStr = _formatPaidAt(receipt.paidAt);
    final transactionLine = (receipt.transactionRef != null && receipt.transactionRef!.isNotEmpty)
        ? 'Transaction Ref: ${receipt.transactionRef}\n'
        : '';
    return 'NexGen Telecommunication - Payment Receipt\n'
        'Receipt #: ${receipt.receiptNumber}\n'
        '-----------------------------------\n'
        'Customer: ${receipt.customerName}\n'
        'Phone: ${receipt.customerPhone}\n'
        'Area: ${receipt.customerAddressArea}\n'
        'Package: ${receipt.packageName} (${receipt.packageSpeedLabel})\n'
        'Billing Month: $monthLabel\n'
        '-----------------------------------\n'
        'Amount Paid: PKR ${receipt.amountPkr}\n'
        'Payment Method: ${receipt.method}\n'
        '$transactionLine'
        'Paid On: $paidAtStr\n'
        '-----------------------------------\n'
        'Status: PAID âœ“';
  }

  Future<void> _shareViaWhatsApp(BuildContext context, DigitalReceiptData receipt) async {
    final message = _buildReceiptText(receipt);
    final formattedPhone = WhatsAppLauncher.formatPakistanPhone(receipt.customerPhone);
    final uri = Uri.parse(
      'https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp is unavailable or could not be launched'),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('WhatsApp is unavailable or could not be launched'),
          ),
        );
      }
    }
  }

  Future<void> _copyDetails(BuildContext context, DigitalReceiptData receipt) async {
    final message = _buildReceiptText(receipt);
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Receipt details copied to clipboard'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final background = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final cardColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final textPrimary = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondary = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.lightSuccess;
    final successSurface = isDark ? AppColors.darkSuccessSurface : AppColors.lightSuccessSurface;
    final secondaryColor = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
    final textOnAccent = isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent;

    final receiptAsync = ref.watch(digitalReceiptProvider(billId));

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text('Payment Receipt'),
        backgroundColor: background,
        elevation: 0,
      ),
      body: receiptAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Failed to load receipt:\n$err',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: textPrimary),
            ),
          ),
        ),
        data: (receipt) {
          final monthLabel = _formatBillingMonth(receipt.billingMonth);
          final paidAtStr = _formatPaidAt(receipt.paidAt);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Success Header Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    children: [
                      // PAID Pill Badge
                      Semantics(
                        label: 'Status: Paid',
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: successSurface,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: successColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'PAID',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: successColor,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Display KPI Amount
                      Text(
                        'PKR ${receipt.amountPkr}',
                        style: theme.textTheme.displayLarge?.copyWith(
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Receipt #${receipt.receiptNumber}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Customer & Package Summary Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Details',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(context, 'Customer', receipt.customerName, textPrimary, textSecondary),
                      const Divider(height: 24),
                      _buildDetailRow(context, 'Phone', receipt.customerPhone, textPrimary, textSecondary),
                      const Divider(height: 24),
                      _buildDetailRow(context, 'Area', receipt.customerAddressArea, textPrimary, textSecondary),
                      const Divider(height: 24),
                      _buildDetailRow(context, 'Package', '${receipt.packageName} (${receipt.packageSpeedLabel})', textPrimary, textSecondary),
                      const Divider(height: 24),
                      _buildDetailRow(context, 'Bill Month', monthLabel, textPrimary, textSecondary),
                      const Divider(height: 24),
                      _buildDetailRow(context, 'Payment Method', receipt.method, textPrimary, textSecondary),
                      if (receipt.transactionRef != null && receipt.transactionRef!.isNotEmpty) ...[
                        const Divider(height: 24),
                        _buildDetailRow(context, 'Transaction Ref', receipt.transactionRef!, textPrimary, textSecondary),
                      ],
                      const Divider(height: 24),
                      _buildDetailRow(context, 'Paid On', paidAtStr, textPrimary, textSecondary),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Share Receipt (WhatsApp) Button
                Semantics(
                  button: true,
                  label: 'Share receipt via WhatsApp',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: ElevatedButton.icon(
                      onPressed: () => _shareViaWhatsApp(context, receipt),
                      icon: const Icon(Icons.share_rounded),
                      label: const Text('Share Receipt (WhatsApp)'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: secondaryColor,
                        foregroundColor: textOnAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          color: textOnAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Copy Receipt Details Button
                Semantics(
                  button: true,
                  label: 'Copy receipt details to clipboard',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: OutlinedButton.icon(
                      onPressed: () => _copyDetails(context, receipt),
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy Receipt Details'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: textPrimary,
                        side: BorderSide(color: borderColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        textStyle: theme.textTheme.labelLarge?.copyWith(
                          color: textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(
      BuildContext context, String label, String value, Color textPrimary, Color textSecondary) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: textSecondary,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
