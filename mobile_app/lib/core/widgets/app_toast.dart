import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

enum AppToastType { info, success, warning, error }

class AppToast {
  static void show({
    required BuildContext context,
    required String message,
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor;
    Color textColor;
    IconData iconData;

    switch (type) {
      case AppToastType.success:
        backgroundColor = isDark ? AppColors.darkSuccessSurface : AppColors.lightSuccessSurface;
        textColor = isDark ? AppColors.darkSuccess : AppColors.lightSuccess;
        iconData = Icons.check_circle_outline;
        break;
      case AppToastType.warning:
        backgroundColor = isDark ? AppColors.darkWarningSurface : AppColors.lightWarningSurface;
        textColor = isDark ? AppColors.darkWarning : AppColors.lightWarning;
        iconData = Icons.warning_amber_outlined;
        break;
      case AppToastType.error:
        backgroundColor = isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface;
        textColor = isDark ? AppColors.darkError : AppColors.lightError;
        iconData = Icons.error_outline;
        break;
      case AppToastType.info:
        backgroundColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
        textColor = isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary;
        iconData = Icons.info_outline;
        break;
    }

    final snackBar = SnackBar(
      content: Row(
        children: [
          Icon(iconData, color: textColor, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: textColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: textColor.withOpacity(0.3), width: 1),
      ),
      margin: const EdgeInsets.all(16),
      duration: duration,
      elevation: 6,
    );

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(snackBar);
  }

  static void showInfo(BuildContext context, String message) {
    show(context: context, message: message, type: AppToastType.info);
  }

  static void showSuccess(BuildContext context, String message) {
    show(context: context, message: message, type: AppToastType.success);
  }

  static void showWarning(BuildContext context, String message) {
    show(context: context, message: message, type: AppToastType.warning);
  }

  static void showError(BuildContext context, String message) {
    show(context: context, message: message, type: AppToastType.error);
  }
}
