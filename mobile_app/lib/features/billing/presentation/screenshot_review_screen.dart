import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_toast.dart';
import '../data/billing_repository.dart';
import '../providers/billing_provider.dart';

final paymentScreenshotSignedUrlProvider =
    FutureProvider.family.autoDispose<String, String>((ref, path) async => ref.read(billingRepositoryProvider).createPaymentScreenshotSignedUrl(path));

class ScreenshotReviewScreen extends ConsumerStatefulWidget {
  const ScreenshotReviewScreen({
    super.key,
    required this.paymentId,
    this.initialProof,
  });

  final String paymentId;
  final PendingPaymentProof? initialProof;

  @override
  ConsumerState<ScreenshotReviewScreen> createState() =>
      _ScreenshotReviewScreenState();
}

class _ScreenshotReviewScreenState
    extends ConsumerState<ScreenshotReviewScreen> {
  bool _isApproving = false;
  bool _isRejecting = false;

  String _formatMonth(DateTime dt) {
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

  void _showRejectBottomSheet(
    BuildContext context,
    WidgetRef ref,
    PendingPaymentProof proof,
  ) {
    final reasonController = TextEditingController();
    final chips = [
      'Blurry / unreadable screenshot',
      'Amount mismatch',
      'Duplicate / fake receipt',
      'Wrong account number',
    ];
    var isSubmitting = false;
    String? errorMessage;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (modalContext) => StatefulBuilder(
          builder: (context, setStateModal) {
            final theme = Theme.of(context);
            final isDark = theme.brightness == Brightness.dark;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
                left: 16,
                right: 16,
                top: 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Reject Payment Proof',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Select a reason or type custom feedback:',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: chips.map((chip) {
                      final isSelected = reasonController.text == chip;
                      return ChoiceChip(
                        label: Text(chip),
                        selected: isSelected,
                        onSelected: (selected) {
                          setStateModal(() {
                            reasonController.text = selected ? chip : '';
                            errorMessage = null;
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      labelText: 'Rejection Reason',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                    onChanged: (_) => setStateModal(() {
                      errorMessage = null;
                    }),
                  ),
                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkError
                            : AppColors.lightError,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  AppButton(
                    text: 'Confirm Rejection',
                    variant: AppButtonVariant.destructive,
                    isLoading: isSubmitting,
                    onPressed: (isSubmitting ||
                            reasonController.text.trim().isEmpty)
                        ? null
                        : () async {
                            setStateModal(() {
                              isSubmitting = true;
                              errorMessage = null;
                            });
                            setState(() {
                              _isRejecting = true;
                            });
                            try {
                              await ref
                                  .read(pendingVerificationsProvider.notifier)
                                  .verifyPayment(
                                    paymentId: proof.paymentId,
                                    decision: 'rejected',
                                    rejectionReason:
                                        reasonController.text.trim(),
                                  );
                              if (context.mounted) {
                                Navigator.of(modalContext).pop();
                                AppToast.showError(
                                  context,
                                  'Payment proof rejected',
                                );
                                if (context.mounted) {
                                  context.pop();
                                }
                              }
                            } catch (e) {
                              if (context.mounted) {
                                setStateModal(() {
                                  isSubmitting = false;
                                  errorMessage = e.toString();
                                });
                                setState(() {
                                  _isRejecting = false;
                                });
                              }
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    var proof = widget.initialProof;
    if (proof == null) {
      final pendingAsync = ref.watch(pendingVerificationsProvider);
      proof = pendingAsync.valueOrNull?.firstWhere(
        (p) => p.paymentId == widget.paymentId,
        orElse: () => throw Exception('Payment proof not found'),
      );
    }

    if (proof == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Review Screenshot')),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final currentProof = proof;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Review Payment Proof'),
      ),
      body: Column(
        children: [
          // Screenshot Viewer Area
          Expanded(
            flex: 3,
            child: Container(
              width: double.infinity,
              color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              child: currentProof.screenshotPath == null ||
                      currentProof.screenshotPath!.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.image_not_supported_outlined,
                            size: 64,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No receipt screenshot attached',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Consumer(
                      builder: (context, ref, child) {
                        final signedUrlAsync = ref.watch(
                          paymentScreenshotSignedUrlProvider(
                            currentProof.screenshotPath!,
                          ),
                        );
                        return signedUrlAsync.when(
                          data: (signedUrl) => InteractiveViewer(
                            minScale: 0.8,
                            maxScale: 4,
                            child: Image.network(
                              signedUrl,
                              fit: BoxFit.contain,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.broken_image_outlined,
                                      size: 48,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Failed to load screenshot image',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          loading: () => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          error: (err, st) => Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Error loading image: $err',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkError
                                      : AppColors.lightError,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          // Details Card Area
          Expanded(
            flex: 2,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            currentProof.customerName,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'PKR ${currentProof.amountPkr}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppColors.darkPrimary
                                : AppColors.lightPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Phone: ${currentProof.customerPhone}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Package: ${currentProof.packageName}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Billing Month: ${_formatMonth(currentProof.billingMonth)}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Method: ${currentProof.method.toUpperCase()}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                    if (currentProof.transactionRef != null &&
                        currentProof.transactionRef!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Transaction Ref: ${currentProof.transactionRef}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        child: SafeArea(
          child: Row(
            children: [
              Expanded(
                child: AppButton(
                  text: 'Reject',
                  variant: AppButtonVariant.outlinedDestructive,
                  onPressed: (_isApproving || _isRejecting)
                      ? null
                      : () => _showRejectBottomSheet(context, ref, currentProof),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: AppButton(
                  text: 'Approve',
                  variant: AppButtonVariant.primary,
                  isLoading: _isApproving,
                  onPressed: (_isApproving || _isRejecting)
                      ? null
                      : () async {
                          setState(() {
                            _isApproving = true;
                          });
                          try {
                            await ref
                                .read(pendingVerificationsProvider.notifier)
                                .verifyPayment(
                                  paymentId: currentProof.paymentId,
                                  decision: 'approved',
                                );
                            if (mounted) {
                              setState(() {
                                _isApproving = false;
                              });
                              AppToast.showSuccess(
                                context,
                                'Payment proof successfully approved',
                              );
                              context.pushReplacement(
                                  '/receipt/${currentProof.billId}');
                            }
                          } catch (e) {
                            if (mounted) {
                              setState(() {
                                _isApproving = false;
                              });
                              AppToast.showError(context, e.toString());
                            }
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
