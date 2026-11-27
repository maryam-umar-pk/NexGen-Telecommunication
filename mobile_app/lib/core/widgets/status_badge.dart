import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';

enum StatusBadgeType {
  paid,
  unpaid,
  pendingVerification,
  overdue,
  active,
  suspended,
  inactive,
  remindedToday,
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.type,
    this.customText,
    this.onTap,
  });

  final StatusBadgeType type;
  final String? customText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color bgColor;
    Color textColor;
    String defaultText;
    IconData iconData;

    switch (type) {
      case StatusBadgeType.paid:
        bgColor = isDark ? AppColors.darkSuccessSurface : AppColors.lightSuccessSurface;
        textColor = isDark ? AppColors.darkSuccess : AppColors.lightSuccess;
        defaultText = 'Paid';
        iconData = Icons.check_circle_outline;
        break;
      case StatusBadgeType.unpaid:
        bgColor = isDark ? AppColors.darkWarningSurface : AppColors.lightWarningSurface;
        textColor = isDark ? AppColors.darkWarning : AppColors.lightWarning;
        defaultText = 'Unpaid';
        iconData = Icons.access_time;
        break;
      case StatusBadgeType.pendingVerification:
        bgColor = isDark ? AppColors.darkPrimarySurface : AppColors.lightPrimarySurface;
        textColor = isDark ? AppColors.darkPrimary : AppColors.lightPrimary;
        defaultText = 'Pending Verification';
        iconData = Icons.hourglass_empty;
        break;
      case StatusBadgeType.overdue:
        bgColor = isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface;
        textColor = isDark ? AppColors.darkError : AppColors.lightError;
        defaultText = 'Overdue';
        iconData = Icons.error_outline;
        break;
      case StatusBadgeType.active:
        bgColor = isDark ? AppColors.darkSuccessSurface : AppColors.lightSuccessSurface;
        textColor = isDark ? AppColors.darkSuccess : AppColors.lightSuccess;
        defaultText = 'Active';
        iconData = Icons.check;
        break;
      case StatusBadgeType.suspended:
        bgColor = isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface;
        textColor = isDark ? AppColors.darkError : AppColors.lightError;
        defaultText = 'Suspended';
        iconData = Icons.block;
        break;
      case StatusBadgeType.inactive:
        bgColor = isDark ? AppColors.darkDisabledSurface : AppColors.lightDisabledSurface;
        textColor = isDark ? AppColors.darkDisabledText : AppColors.lightDisabledText;
        defaultText = 'Inactive';
        iconData = Icons.remove_circle_outline;
        break;
      case StatusBadgeType.remindedToday:
        bgColor = isDark ? AppColors.darkSecondarySurface : AppColors.lightSecondarySurface;
        textColor = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
        defaultText = 'Reminded Today';
        iconData = Icons.notifications_active_outlined;
        break;
    }

    final displayText = customText ?? defaultText;
    final badgeWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            iconData,
            size: 12,
            color: textColor,
          ),
          const SizedBox(width: 4),
          Text(
            displayText,
            style: theme.textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Semantics(
        button: true,
        enabled: true,
        label: 'Status: $displayText',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9999),
            child: Center(
              child: badgeWidget,
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: 'Status: $displayText',
      child: badgeWidget,
    );
  }
}
