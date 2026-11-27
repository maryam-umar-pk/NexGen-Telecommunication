import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/env.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../data/client_repository.dart';

class PaymentMethodSheet extends StatelessWidget {
  const PaymentMethodSheet({
    super.key,
    required this.bill,
  });

  final ClientBillItem bill;

  static Future<void> show(BuildContext context, ClientBillItem bill) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PaymentMethodSheet(bill: bill),
    );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        24,
        24,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Select Payment Method',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Choose how you would like to pay PKR ${bill.amountPkr}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 24),
            if (Env.enableSimulatedCheckout) ...[
              AppButton(
                text: 'Instant Pay (Simulated Checkout)',
                icon: Icons.flash_on,
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/client/checkout/${bill.id}', extra: bill);
                },
              ),
              const SizedBox(height: 12),
            ],
            AppButton(
              text: 'Upload Payment Screenshot',
              icon: Icons.upload_file,
              variant: Env.enableSimulatedCheckout ? AppButtonVariant.outlined : AppButtonVariant.primary,
              onPressed: () {
                Navigator.of(context).pop();
                context.push('/client/upload-proof/${bill.id}', extra: bill);
              },
            ),
          ],
        ),
      ),
    );
  }
}
