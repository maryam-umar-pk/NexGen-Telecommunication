import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../data/client_repository.dart';
import '../providers/client_portal_provider.dart';

class SimulatedCheckoutScreen extends ConsumerStatefulWidget {
  const SimulatedCheckoutScreen({
    super.key,
    required this.billId,
    this.initialBill,
  });

  final String billId;
  final ClientBillItem? initialBill;

  @override
  ConsumerState<SimulatedCheckoutScreen> createState() =>
      _SimulatedCheckoutScreenState();
}

class _SimulatedCheckoutScreenState
    extends ConsumerState<SimulatedCheckoutScreen> {
  String? _selectedMethodId; // saved method id or fallback method type ('jazzcash', 'easypaisa', 'bank_transfer', 'card')
  String _selectedMethodType = 'jazzcash';
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final portalAsync = ref.watch(clientPortalProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return portalAsync.when(
      loading: () => Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        appBar: AppBar(title: const Text('Simulated Checkout')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (err, st) => Scaffold(
        backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        appBar: AppBar(title: const Text('Simulated Checkout')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error loading portal: $err',
                style: TextStyle(
                    color: isDark ? AppColors.darkError : AppColors.lightError)),
          ),
        ),
      ),
      data: (portalData) {
        final bill = widget.initialBill ??
            portalData.bills.firstWhere(
              (b) => b.id == widget.billId,
              orElse: () => ClientBillItem(
                id: widget.billId,
                billingMonth: DateTime.now(),
                dueDate: DateTime.now(),
                amountPkr: 0,
                status: 'unpaid',
                packageName: 'Internet Package',
                packageSpeedLabel: '',
              ),
            );

        final savedMethods = portalData.savedPaymentMethods;
        final hasSavedMethods = savedMethods.isNotEmpty;

        // Default selection if none selected yet
        if (_selectedMethodId == null) {
          if (hasSavedMethods) {
            _selectedMethodId = savedMethods.first.id;
            _selectedMethodType = savedMethods.first.methodType;
          } else {
            _selectedMethodId = 'jazzcash';
            _selectedMethodType = 'jazzcash';
          }
        }

        return Scaffold(
          backgroundColor:
              isDark ? AppColors.darkBackground : AppColors.lightBackground,
          appBar: AppBar(
            title: const Text('Simulated Checkout'),
            backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
            elevation: 0,
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top badge pill explicitly labeled SIMULATED CHECKOUT MODE
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkWarningSurface
                          : AppColors.lightWarningSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkWarning
                            : AppColors.lightWarning,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'SIMULATED CHECKOUT MODE',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkWarning
                            : AppColors.lightWarning,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Bill Summary Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Billing Month: ${bill.billingMonth.year}-${bill.billingMonth.month.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkPrimarySurface
                                  : AppColors.lightPrimarySurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              bill.status.toUpperCase(),
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        bill.packageName,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Amount'),
                          Text(
                            'PKR ${bill.amountPkr}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? AppColors.darkPrimary
                                  : AppColors.lightPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Header Row for payment methods
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Select Payment Method',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? AppColors.darkTextPrimary
                              : AppColors.lightTextPrimary,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Method'),
                      onPressed: () => _showAddEditMethodSheet(
                        context,
                        portalData.profile.id,
                        null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // List of Saved Methods or Fallback Options
                if (hasSavedMethods) ...[
                  ...savedMethods.map((m) {
                    final isSelected = _selectedMethodId == m.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color:
                            isDark ? AppColors.darkCard : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? (isDark
                                  ? AppColors.darkPrimary
                                  : AppColors.lightPrimary)
                              : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: RadioListTile<String>(
                        value: m.id,
                        groupValue: _selectedMethodId,
                        onChanged: (val) {
                          setState(() {
                            _selectedMethodId = val;
                            _selectedMethodType = m.methodType;
                          });
                        },
                        title: Text(
                          m.accountTitle.isNotEmpty
                              ? m.accountTitle
                              : m.methodType.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        subtitle: Text(
                          '${m.methodType.toUpperCase()} — ${m.accountNumberMasked}',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        secondary: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 20),
                              onPressed: () => _showAddEditMethodSheet(
                                context,
                                portalData.profile.id,
                                m,
                              ),
                              tooltip: 'Edit Method',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 20, color: Colors.red),
                              onPressed: () async {
                                await ref
                                    .read(clientPortalProvider.notifier)
                                    .removeSavedMethod(m.id);
                                AppToast.showSuccess(
                                    context, 'Payment method removed');
                              },
                              tooltip: 'Delete Method',
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ] else ...[
                  // Fallback options when no saved methods exist
                  ...['jazzcash', 'easypaisa', 'bank_transfer', 'card']
                      .map((methodType) {
                    final isSelected = _selectedMethodId == methodType;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color:
                            isDark ? AppColors.darkCard : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isSelected
                              ? (isDark
                                  ? AppColors.darkPrimary
                                  : AppColors.lightPrimary)
                              : (isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: RadioListTile<String>(
                        value: methodType,
                        groupValue: _selectedMethodId,
                        onChanged: (val) {
                          setState(() {
                            _selectedMethodId = val;
                            _selectedMethodType = methodType;
                          });
                        },
                        title: Text(
                          methodType.toUpperCase().replaceAll('_', ' '),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'Simulated 1-time payment via $methodType',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                      ),
                    );
                  }),
                ],

                const SizedBox(height: 32),

                // Confirm Payment AppButton
                AppButton(
                  text: 'Confirm Payment',
                  isLoading: _isProcessing,
                  onPressed: () async {
                    setState(() => _isProcessing = true);
                    try {
                      await ref
                          .read(clientPortalProvider.notifier)
                          .payViaSimulatedCheckout(
                            billId: bill.id,
                            method: _selectedMethodType,
                            transactionRef:
                                'SIM-${DateTime.now().millisecondsSinceEpoch}',
                          );
                      if (context.mounted) {
                        AppToast.showSuccess(
                            context, 'Payment simulated successfully!');
                        context.pushReplacement('/receipt/${bill.id}');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        AppToast.showError(
                            context, 'Checkout failed: ${e.toString()}');
                      }
                    } finally {
                      if (mounted) {
                        setState(() => _isProcessing = false);
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddEditMethodSheet(
    BuildContext context,
    String customerId,
    SavedPaymentMethodItem? methodToEdit,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddEditMethodBottomSheet(
        customerId: customerId,
        methodToEdit: methodToEdit,
      ),
    );
  }
}

class _AddEditMethodBottomSheet extends ConsumerStatefulWidget {
  const _AddEditMethodBottomSheet({
    required this.customerId,
    this.methodToEdit,
  });

  final String customerId;
  final SavedPaymentMethodItem? methodToEdit;

  @override
  ConsumerState<_AddEditMethodBottomSheet> createState() =>
      _AddEditMethodBottomSheetState();
}

class _AddEditMethodBottomSheetState
    extends ConsumerState<_AddEditMethodBottomSheet> {
  late String _methodType;
  final _accountTitleController = TextEditingController();
  final _accountNumberController = TextEditingController(); // mobile number / account number / card number
  final _expiryController = TextEditingController();
  final _cvcController = TextEditingController();
  String _selectedBank = 'Meezan Bank';
  String? _errorMessage;
  bool _isLoading = false;

  final List<String> _banks = [
    'Meezan Bank',
    'HBL',
    'UBL',
    'Allied Bank',
    'MCB',
    'Bank Alfalah',
    'Faysal Bank',
    'SadaPay',
    'NayaPay',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _methodType = widget.methodToEdit?.methodType ?? 'jazzcash';
    if (widget.methodToEdit != null) {
      _accountTitleController.text = widget.methodToEdit!.accountTitle;
      _accountNumberController.text = widget.methodToEdit!.accountNumberMasked;
      if (_methodType == 'bank_transfer' &&
          widget.methodToEdit!.accountTitle.contains(' — ')) {
        final parts = widget.methodToEdit!.accountTitle.split(' — ');
        if (parts.length == 2 && _banks.contains(parts[0])) {
          _selectedBank = parts[0];
          _accountTitleController.text = parts[1];
        }
      }
    }
  }

  @override
  void dispose() {
    _accountTitleController.dispose();
    _accountNumberController.dispose();
    _expiryController.dispose();
    _cvcController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.methodToEdit == null
                      ? 'Add Payment Method'
                      : 'Edit Payment Method',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Error banner inside bottom sheet if any
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkErrorSurface
                      : AppColors.lightErrorSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(
                    color: isDark ? AppColors.darkError : AppColors.lightError,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Method Type Selector
            DropdownButtonFormField<String>(
              value: _methodType,
              decoration: InputDecoration(
                labelText: 'Payment Provider / Type',
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              items: const [
                DropdownMenuItem(value: 'jazzcash', child: Text('JazzCash')),
                DropdownMenuItem(value: 'easypaisa', child: Text('EasyPaisa')),
                DropdownMenuItem(value: 'bank_transfer', child: Text('Bank Transfer')),
                DropdownMenuItem(value: 'card', child: Text('Debit / Credit Card')),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _methodType = val;
                    _errorMessage = null;
                  });
                }
              },
            ),
            const SizedBox(height: 16),

            // Dynamic fields per method type
            if (_methodType == 'jazzcash' || _methodType == 'easypaisa') ...[
              TextField(
                controller: _accountTitleController,
                decoration: const InputDecoration(
                  labelText: 'Account Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _accountNumberController,
                keyboardType: TextInputType.phone,
                maxLength: 11,
                decoration: const InputDecoration(
                  labelText: 'Mobile Number (11 digits)',
                  hintText: '03001234567',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
            ] else if (_methodType == 'bank_transfer') ...[
              DropdownButtonFormField<String>(
                value: _selectedBank,
                decoration: const InputDecoration(
                  labelText: 'Bank Name',
                  border: OutlineInputBorder(),
                ),
                items: _banks
                    .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedBank = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _accountTitleController,
                decoration: const InputDecoration(
                  labelText: 'Account Title',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _accountNumberController,
                decoration: const InputDecoration(
                  labelText: 'Account Number / IBAN',
                  border: OutlineInputBorder(),
                ),
              ),
            ] else if (_methodType == 'card') ...[
              TextField(
                controller: _accountTitleController,
                decoration: const InputDecoration(
                  labelText: 'Cardholder Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _accountNumberController,
                keyboardType: TextInputType.number,
                maxLength: 16,
                decoration: const InputDecoration(
                  labelText: '16-Digit Card Number',
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _expiryController,
                      maxLength: 5,
                      decoration: const InputDecoration(
                        labelText: 'Expiry (MM/YY)',
                        hintText: '12/28',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _cvcController,
                      maxLength: 3,
                      obscureText: true,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'CVC',
                        hintText: '123',
                        border: OutlineInputBorder(),
                        counterText: '',
                      ),
                    ),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 24),

            AppButton(
              text: widget.methodToEdit == null ? 'Save Method' : 'Update Method',
              isLoading: _isLoading,
              onPressed: () async {
                // Validation
                final title = _accountTitleController.text.trim();
                final number = _accountNumberController.text.trim();

                if (title.isEmpty) {
                  setState(() => _errorMessage = 'Please enter account title / name.');
                  return;
                }
                if (number.isEmpty) {
                  setState(() => _errorMessage = 'Please enter account/card number.');
                  return;
                }

                if ((_methodType == 'jazzcash' || _methodType == 'easypaisa') &&
                    number.length != 11) {
                  setState(() => _errorMessage = 'Mobile number must be exactly 11 digits.');
                  return;
                }

                if (_methodType == 'card') {
                  if (number.length != 16) {
                    setState(() => _errorMessage = 'Card number must be exactly 16 digits.');
                    return;
                  }
                  if (_expiryController.text.trim().length < 5) {
                    setState(() => _errorMessage = 'Please enter valid expiry (MM/YY).');
                    return;
                  }
                  if (_cvcController.text.trim().length < 3) {
                    setState(() => _errorMessage = 'Please enter valid 3-digit CVC.');
                    return;
                  }
                }

                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });

                try {
                  var finalAccountTitle = title;
                  var finalMaskedLabel = number;

                  if (_methodType == 'bank_transfer') {
                    finalAccountTitle = '$_selectedBank — $title';
                    finalMaskedLabel = number.length > 4
                        ? '•••• ${number.substring(number.length - 4)}'
                        : number;
                  } else if (_methodType == 'card') {
                    finalMaskedLabel = number.length >= 16
                        ? '•••• ${number.substring(12)}'
                        : '•••• $number';
                  } else {
                    finalMaskedLabel = number.length >= 4
                        ? '•••• ${number.substring(number.length - 4)}'
                        : number;
                  }

                  if (widget.methodToEdit == null) {
                    await ref
                        .read(clientPortalProvider.notifier)
                        .addSavedMethod(
                          customerId: widget.customerId,
                          methodType: _methodType,
                          accountTitle: finalAccountTitle,
                          accountNumberMasked: finalMaskedLabel,
                        );
                    if (context.mounted) {
                      AppToast.showSuccess(context, 'Payment method added successfully');
                      Navigator.pop(context);
                    }
                  } else {
                    await ref
                        .read(clientPortalProvider.notifier)
                        .editSavedMethod(
                          id: widget.methodToEdit!.id,
                          methodType: _methodType,
                          accountTitle: finalAccountTitle,
                          accountNumberMasked: finalMaskedLabel,
                        );
                    if (context.mounted) {
                      AppToast.showSuccess(context, 'Payment method updated successfully');
                      Navigator.pop(context);
                    }
                  }
                } catch (e) {
                  setState(() => _errorMessage = 'Failed to save: ${e.toString()}');
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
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
