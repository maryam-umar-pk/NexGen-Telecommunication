import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../domain/bill_model.dart';
import '../providers/billing_provider.dart';

class BillMarkPaidSheet extends ConsumerStatefulWidget {
  const BillMarkPaidSheet({
    super.key,
    required this.bill,
  });

  final BillModel bill;

  static Future<bool?> show(BuildContext context, BillModel bill) => showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: BillMarkPaidSheet(bill: bill),
      ),
    );

  @override
  ConsumerState<BillMarkPaidSheet> createState() => _BillMarkPaidSheetState();
}

class _BillMarkPaidSheetState extends ConsumerState<BillMarkPaidSheet> {
  String _selectedMethod = 'cash';
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = false;

  final List<Map<String, String>> _paymentMethods = [
    {'value': 'cash', 'label': 'Cash'},
    {'value': 'jazzcash', 'label': 'JazzCash'},
    {'value': 'easypaisa', 'label': 'EasyPaisa'},
    {'value': 'bank_transfer', 'label': 'Bank Transfer'},
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
    });

    try {
      await ref.read(billingProvider.notifier).markBillAsPaid(
            billId: widget.bill.id,
            method: _selectedMethod,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );

      if (!mounted) return;
      Navigator.of(context).pop(true);
      AppToast.showSuccess(context, 'Payment recorded successfully');
      context.push('/receipt/${widget.bill.id}');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
      final errorStr = e.toString();
      if (errorStr.contains('23505') || errorStr.contains('already paid') || errorStr.contains('unique')) {
        AppToast.showError(context, 'This bill has already been marked as paid.');
      } else {
        AppToast.showError(context, 'Failed to mark bill as paid: $errorStr');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final backgroundColor = isDark ? AppColors.darkCard : AppColors.lightCard;
    final textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
    final textSecondaryColor = isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: borderColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Mark Bill as Paid',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: textColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: textSecondaryColor),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.bill.customerName ?? 'Customer',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.bill.packageName ?? 'Internet Package',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: textSecondaryColor,
                      ),
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Amount Due',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: textSecondaryColor,
                          ),
                        ),
                        Text(
                          'PKR ${widget.bill.amountPkr}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: isDark ? AppColors.darkSuccess : AppColors.lightSuccess,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Payment Method',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _paymentMethods.map((method) {
                  final isSelected = _selectedMethod == method['value'];
                  return ChoiceChip(
                    label: Text(method['label']!),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedMethod = method['value']!;
                        });
                      }
                    },
                    selectedColor: isDark ? AppColors.darkPrimarySurface : AppColors.lightPrimarySurface,
                    backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                    labelStyle: TextStyle(
                      color: isSelected
                          ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                          : textSecondaryColor,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(
                        color: isSelected
                            ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                            : borderColor,
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text(
                'Transaction Reference / Notes (Optional)',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'e.g. Transaction ID, receipt number, or notes',
                  hintStyle: TextStyle(color: textSecondaryColor),
                  filled: true,
                  fillColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      width: 2,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AppButton(
                text: 'Confirm Payment',
                isLoading: _isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
