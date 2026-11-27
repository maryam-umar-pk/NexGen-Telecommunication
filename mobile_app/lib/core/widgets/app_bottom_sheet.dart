import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import 'app_button.dart';

class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    super.key,
    required this.title,
    required this.child,
    this.ctaFooterText,
    this.onCtaPressed,
    this.ctaVariant = AppButtonVariant.primary,
    this.isCtaLoading = false,
    this.isCtaEnabled = true,
  });

  final String title;
  final Widget child;
  final String? ctaFooterText;
  final VoidCallback? onCtaPressed;
  final AppButtonVariant ctaVariant;
  final bool isCtaLoading;
  final bool isCtaEnabled;

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    String? ctaFooterText,
    VoidCallback? onCtaPressed,
    AppButtonVariant ctaVariant = AppButtonVariant.primary,
    bool isCtaLoading = false,
    bool isCtaEnabled = true,
    bool isDismissible = true,
    bool enableDrag = true,
  }) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      builder: (context) => AppBottomSheet(
        title: title,
        ctaFooterText: ctaFooterText,
        onCtaPressed: onCtaPressed,
        ctaVariant: ctaVariant,
        isCtaLoading: isCtaLoading,
        isCtaEnabled: isCtaEnabled,
        child: child,
      ),
    );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mediaQuery = MediaQuery.of(context);

    return Container(
      constraints: BoxConstraints(
        maxHeight: mediaQuery.size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(24),
        ),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Drag Handle & Header
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Scrollable Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Material(
                  color: Colors.transparent,
                  child: child,
                ),
              ),
            ),
            // Sticky CTA Footer
            if (ctaFooterText != null) ...[
              const Divider(height: 1),
              Container(
                padding: const EdgeInsets.all(16),
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                child: AppButton(
                  text: ctaFooterText!,
                  onPressed: isCtaEnabled ? onCtaPressed : null,
                  variant: ctaVariant,
                  isLoading: isCtaLoading,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
