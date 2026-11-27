import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_input.dart';
import '../../packages/providers/packages_provider.dart';
import '../domain/customer_model.dart';
import '../providers/customers_provider.dart';

class CustomerFormScreen extends ConsumerStatefulWidget {
  const CustomerFormScreen({
    super.key,
    this.customer,
  });

  final CustomerModel? customer;

  @override
  ConsumerState<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends ConsumerState<CustomerFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _fullNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _emailController;
  late final TextEditingController _cnicController;
  late final TextEditingController _notesController;
  late final TextEditingController _pinController;

  String? _selectedPackageId;
  String _connectionStatus = 'active';
  int _billingDay = 5;
  bool _createAppLogin = false;
  bool _isLoading = false;

  bool get isEditMode => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _fullNameController = TextEditingController(text: c?.fullName ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _addressController = TextEditingController(text: c?.addressArea ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _cnicController = TextEditingController(text: c?.cnic ?? '');
    _notesController = TextEditingController(text: c?.notes ?? '');
    _pinController = TextEditingController();

    _selectedPackageId = c?.packageId;
    _connectionStatus = c?.connectionStatus ?? 'active';
    _billingDay = c?.billingDay ?? 5;
    _createAppLogin = c?.hasAppLogin ?? false;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    _cnicController.dispose();
    _notesController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _generatePin() {
    final pin = (1000 + Random().nextInt(9000)).toString();
    _pinController.text = pin;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedPackageId == null || _selectedPackageId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an active package')),
      );
      return;
    }

    final trimmedPin = _pinController.text.trim();
    final wasAppUser = widget.customer?.hasAppLogin ?? false;

    if (!isEditMode && _createAppLogin && trimmedPin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter or generate a valid 4-digit PIN')),
      );
      return;
    }

    if (isEditMode && !wasAppUser && _createAppLogin && trimmedPin.length != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a 4-digit PIN to enable App Login')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final notifier = ref.read(customersProvider.notifier);
      if (!isEditMode) {
        if (_createAppLogin) {
          await notifier.createAppCustomer(
            fullName: _fullNameController.text.trim(),
            phone: _phoneController.text.trim(),
            pin: trimmedPin,
            packageId: _selectedPackageId!,
            addressArea: _addressController.text.trim(),
            email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
            cnic: _cnicController.text.trim().isEmpty ? null : _cnicController.text.trim(),
            connectionStatus: _connectionStatus,
            billingDay: _billingDay,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );
        } else {
          await notifier.createCashCustomer(
            fullName: _fullNameController.text.trim(),
            phone: _phoneController.text.trim(),
            packageId: _selectedPackageId!,
            addressArea: _addressController.text.trim(),
            email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
            cnic: _cnicController.text.trim().isEmpty ? null : _cnicController.text.trim(),
            connectionStatus: _connectionStatus,
            billingDay: _billingDay,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );
        }
      } else {
        String? appAccessAction;
        if (wasAppUser && !_createAppLogin) {
          appAccessAction = 'disable_app_login';
        } else if (!wasAppUser && _createAppLogin) {
          appAccessAction = 'enable_app_login';
        } else if (wasAppUser && _createAppLogin && trimmedPin.length == 4) {
          appAccessAction = 'reset_pin';
        }

        await notifier.updateCustomer(
          id: widget.customer!.id,
          fullName: _fullNameController.text.trim(),
          phone: _phoneController.text.trim(),
          packageId: _selectedPackageId,
          addressArea: _addressController.text.trim(),
          email: _emailController.text.trim().isEmpty ? null : _emailController.text.trim(),
          cnic: _cnicController.text.trim().isEmpty ? null : _cnicController.text.trim(),
          connectionStatus: _connectionStatus,
          billingDay: _billingDay,
          notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          appAccessAction: appAccessAction,
          pin: trimmedPin.isEmpty ? null : trimmedPin,
        );
      }

      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String? _validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final trimmed = value.trim();
    final phoneRegex = RegExp(r'^03[0-9]{9}$');
    if (!phoneRegex.hasMatch(trimmed)) {
      return 'Phone must be 11 digits starting with 03 (e.g. 03001234567)';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final packagesAsync = ref.watch(packagesProvider);
    final activePackages = ref.watch(packagesProvider.notifier).activePackages;
    final wasAppUser = widget.customer?.hasAppLogin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? 'Edit Customer' : 'Add Customer'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              AppTextInput(
                label: 'Full Name *',
                hint: 'e.g. Muhammad Ali',
                controller: _fullNameController,
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Full name is required'
                    : null,
              ),
              const SizedBox(height: 16),

              AppTextInput(
                label: 'Phone Number *',
                hint: '03001234567',
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(11),
                ],
                validator: _validatePhone,
              ),
              const SizedBox(height: 16),

              AppTextInput(
                label: 'Area / Address *',
                hint: 'e.g. Block A, Satellite Town',
                controller: _addressController,
                validator: (val) => val == null || val.trim().isEmpty
                    ? 'Area / Address is required'
                    : null,
              ),
              const SizedBox(height: 16),

              // Package Dropdown (with safety fallback for archived packages)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Active Package *',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  packagesAsync.when(
                    data: (packages) {
                      final packagesList = activePackages.isNotEmpty
                          ? activePackages
                          : packages;

                      final dropdownItems = packagesList.map((pkg) => DropdownMenuItem<String>(
                          value: pkg.id,
                          child: Text(
                            '${pkg.name} (${pkg.speedLabel}) - PKR ${pkg.monthlyPricePkr}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        )).toList();

                      if (_selectedPackageId != null &&
                          !packagesList.any((p) => p.id == _selectedPackageId)) {
                        if (isEditMode && widget.customer?.packageId == _selectedPackageId) {
                          final fallbackLabel = widget.customer?.packageName != null
                              ? '${widget.customer!.packageName} (Current / Archived)'
                              : 'Current Assigned Package';
                          dropdownItems.insert(
                            0,
                            DropdownMenuItem<String>(
                              value: _selectedPackageId,
                              child: Text(
                                fallbackLabel,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          );
                        } else {
                          _selectedPackageId = null;
                        }
                      }

                      return DropdownButtonFormField<String>(
                        value: _selectedPackageId,
                        hint: const Text('Select internet package'),
                        isExpanded: true,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(
                              color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                            ),
                          ),
                        ),
                        items: dropdownItems,
                        onChanged: (val) {
                          setState(() => _selectedPackageId = val);
                        },
                        validator: (val) =>
                            val == null || val.isEmpty ? 'Please select a package' : null,
                      );
                    },
                    loading: () => const LinearProgressIndicator(),
                    error: (err, _) => Text('Error loading packages: $err'),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Connection Status Dropdown
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Connection Status *',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: _connectionStatus,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                        ),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                      DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _connectionStatus = val);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Billing Day Dropdown (1 - 28)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Billing Day (1 - 28) *',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<int>(
                    value: _billingDay,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                        ),
                      ),
                    ),
                    items: List.generate(28, (index) => index + 1).map((day) => DropdownMenuItem<int>(
                        value: day,
                        child: Text('Day $day of every month'),
                      )).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _billingDay = val);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              AppTextInput(
                label: 'Email (Optional)',
                hint: 'customer@example.com',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),

              AppTextInput(
                label: 'CNIC (Optional)',
                hint: '42101-1234567-1',
                controller: _cnicController,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),

              AppTextInput(
                label: 'Notes (Optional)',
                hint: 'Additional notes or router details...',
                controller: _notesController,
                maxLines: 3,
              ),
              const SizedBox(height: 16),

              // Client App Login Switch & 4-Digit PIN (Both Add & Edit Mode)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF242424) : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade300,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      title: const Text(
                        'Client App Login (4-Digit PIN)',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        _createAppLogin
                            ? 'App User: Can log in to pay bills & upload receipts'
                            : 'Cash Only: No app login (turn ON to set a 4-digit PIN)',
                      ),
                      value: _createAppLogin,
                      onChanged: (val) {
                        setState(() {
                          _createAppLogin = val;
                          if (!val) _pinController.clear();
                        });
                      },
                      contentPadding: EdgeInsets.zero,
                    ),
                    if (_createAppLogin) ...[
                      const Divider(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextInput(
                              label: (isEditMode && wasAppUser)
                                  ? 'New 4-Digit PIN (Optional)'
                                  : '4-Digit PIN *',
                              hint: (isEditMode && wasAppUser)
                                  ? 'Leave blank to keep PIN'
                                  : '1234',
                              controller: _pinController,
                              keyboardType: TextInputType.number,
                              isPinField: true,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(4),
                              ],
                              validator: (val) {
                                if (!_createAppLogin) return null;
                                final v = val?.trim() ?? '';
                                if (isEditMode && wasAppUser) {
                                  if (v.isNotEmpty && v.length != 4) {
                                    return 'Enter 4-digit PIN or leave blank';
                                  }
                                  return null;
                                }
                                if (v.length != 4) {
                                  return 'Enter 4-digit PIN';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Padding(
                            padding: const EdgeInsets.only(top: 22),
                            child: AppButton(
                              text: 'Generate PIN',
                              isFullWidth: false,
                              variant: AppButtonVariant.secondary,
                              onPressed: _generatePin,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              AppButton(
                text: isEditMode ? 'Save Changes' : 'Create Customer',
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