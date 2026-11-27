import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_input.dart';
import '../../../core/widgets/app_toast.dart';
import '../domain/package_model.dart';
import '../providers/packages_provider.dart';

class PackageFormSheet extends ConsumerStatefulWidget {
  const PackageFormSheet({
    super.key,
    this.package,
  });

  final PackageModel? package;

  static Future<void> show(BuildContext context, {PackageModel? package}) => AppBottomSheet.show(
      context: context,
      title: package == null ? 'Add Package' : 'Edit Package',
      child: PackageFormSheet(package: package),
    );

  @override
  ConsumerState<PackageFormSheet> createState() => _PackageFormSheetState();
}

class _PackageFormSheetState extends ConsumerState<PackageFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _speedController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;

  bool _isLoading = false;

  bool get _isEditMode => widget.package != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.package?.name ?? '');
    _speedController = TextEditingController(text: widget.package?.speedLabel ?? '');
    _priceController = TextEditingController(
      text: widget.package != null ? widget.package!.monthlyPricePkr.toString() : '',
    );
    _descriptionController = TextEditingController(text: widget.package?.description ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _speedController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final name = _nameController.text.trim();
    final speedLabel = _speedController.text.trim();
    final priceStr = _priceController.text.trim();
    final description = _descriptionController.text.trim();

    final price = int.tryParse(priceStr);
    if (price == null || price < 0) {
      AppToast.showError(context, 'Please enter a valid monthly price');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final notifier = ref.read(packagesProvider.notifier);
      if (_isEditMode) {
        await notifier.updatePackage(
          id: widget.package!.id,
          name: name,
          speedLabel: speedLabel,
          monthlyPricePkr: price,
          description: description.isEmpty ? null : description,
        );
        if (mounted) {
          Navigator.of(context).pop();
          AppToast.showSuccess(context, 'Package updated successfully');
        }
      } else {
        await notifier.createPackage(
          name: name,
          speedLabel: speedLabel,
          monthlyPricePkr: price,
          description: description.isEmpty ? null : description,
        );
        if (mounted) {
          Navigator.of(context).pop();
          AppToast.showSuccess(context, 'Package created successfully');
        }
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleArchiveToggle() async {
    if (!_isEditMode) return;

    final pkg = widget.package!;
    setState(() => _isLoading = true);
    try {
      await ref.read(packagesProvider.notifier).toggleArchive(pkg);
      if (mounted) {
        Navigator.of(context).pop();
        AppToast.showSuccess(
          context,
          'Package ${pkg.isArchived ? 'restored' : 'archived'} successfully',
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleDelete() async {
    if (!_isEditMode) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Package?'),
        content: const Text(
          'This will remove the package permanently if it has no subscribers or bills.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkError
                  : AppColors.lightError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await ref.read(packagesProvider.notifier).deletePackage(widget.package!.id);
      if (mounted) {
        Navigator.of(context).pop();
        AppToast.showSuccess(context, 'Package deleted successfully');
      }
    } catch (e) {
      if (mounted) {
        AppToast.showError(context, e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppTextInput(
            label: 'Package Name *',
            hint: 'e.g. 20 Mbps Fiber Unlimited',
            controller: _nameController,
            enabled: !_isLoading,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Package name is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextInput(
            label: 'Speed Label *',
            hint: 'e.g. 20 Mbps',
            controller: _speedController,
            enabled: !_isLoading,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Speed label is required';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextInput(
            label: 'Monthly Price (PKR) *',
            hint: 'e.g. 1500',
            controller: _priceController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            enabled: !_isLoading,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Monthly price is required';
              }
              final price = int.tryParse(val.trim());
              if (price == null || price < 0) {
                return 'Please enter a valid amount';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          AppTextInput(
            label: 'Description (Optional)',
            hint: 'e.g. Unlimited data, ideal for small households',
            controller: _descriptionController,
            maxLines: 3,
            enabled: !_isLoading,
          ),
          const SizedBox(height: 24),
          AppButton(
            text: _isEditMode ? 'Save Changes' : 'Create Package',
            onPressed: _isLoading ? null : _handleSubmit,
            isLoading: _isLoading,
            variant: AppButtonVariant.primary,
          ),
          if (_isEditMode) ...[
            const SizedBox(height: 12),
            AppButton(
              text: widget.package!.isArchived ? 'Restore Package' : 'Archive Package',
              icon: widget.package!.isArchived
                  ? Icons.unarchive_outlined
                  : Icons.archive_outlined,
              onPressed: _isLoading ? null : _handleArchiveToggle,
              variant: widget.package!.isArchived
                  ? AppButtonVariant.tonal
                  : AppButtonVariant.warning,
            ),
            const SizedBox(height: 12),
            AppButton(
              text: 'Delete Package',
              icon: Icons.delete_outline,
              onPressed: _isLoading ? null : _handleDelete,
              variant: AppButtonVariant.outlinedDestructive,
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
}