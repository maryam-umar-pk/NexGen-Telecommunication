import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

enum AppButtonVariant {
  primary,
  secondary,
  tonal,
  outlined,
  warning,
  destructive,
  outlinedDestructive,
  ghost,
}

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.minHeight = 48.0,
    this.semanticsLabel,
    this.isFullWidth = true,
  });

  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final double minHeight;
  final String? semanticsLabel;
  final bool isFullWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor;
    Color foregroundColor;
    BorderSide borderSide;

    switch (variant) {
      case AppButtonVariant.primary:
        backgroundColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
        foregroundColor = isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent;
        borderSide = BorderSide.none;
        break;
      case AppButtonVariant.secondary:
        backgroundColor = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
        foregroundColor = isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent;
        borderSide = BorderSide.none;
        break;
      case AppButtonVariant.tonal:
        backgroundColor = isDark ? AppColors.darkPrimarySurface : AppColors.lightPrimarySurface;
        foregroundColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
        borderSide = BorderSide.none;
        break;
      case AppButtonVariant.outlined:
        backgroundColor = Colors.transparent;
        foregroundColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        borderSide = BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1.5,
        );
        break;
      case AppButtonVariant.warning:
        backgroundColor = isDark ? AppColors.darkWarning : AppColors.lightWarning;
        foregroundColor = isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent;
        borderSide = BorderSide.none;
        break;
      case AppButtonVariant.destructive:
        backgroundColor = isDark ? AppColors.darkError : AppColors.lightError;
        foregroundColor = isDark ? AppColors.darkTextOnAccent : AppColors.lightTextOnAccent;
        borderSide = BorderSide.none;
        break;
      case AppButtonVariant.outlinedDestructive:
        final errorColor = isDark ? AppColors.darkError : AppColors.lightError;
        backgroundColor = Colors.transparent;
        foregroundColor = errorColor;
        borderSide = BorderSide(
          color: errorColor,
          width: 1.5,
        );
        break;
      case AppButtonVariant.ghost:
        backgroundColor = Colors.transparent;
        foregroundColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
        borderSide = BorderSide.none;
        break;
    }

    final isDisabled = onPressed == null || isLoading;
    final disabledBg = isDark ? AppColors.darkDisabledSurface : AppColors.lightDisabledSurface;
    final disabledFg = isDark ? AppColors.darkDisabledText : AppColors.lightDisabledText;

    return Semantics(
      button: true,
      enabled: !isDisabled,
      label: semanticsLabel ?? text,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: SizedBox(
          width: isFullWidth ? double.infinity : null,
          child: ElevatedButton(
            onPressed: isDisabled ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: isDisabled ? disabledBg : backgroundColor,
              foregroundColor: isDisabled ? disabledFg : foregroundColor,
              disabledBackgroundColor: disabledBg,
              disabledForegroundColor: disabledFg,
              elevation: 0,
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: isDisabled ? BorderSide.none : borderSide,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: isLoading
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDisabled ? disabledFg : foregroundColor,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 18),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(
                          text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: isDisabled ? disabledFg : foregroundColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
