import 'dart:io';
import 'package:flutter/material.dart';
import '../theme/app_tokens.dart';
import '../network/error_mapper.dart';
import 'app_button.dart';

class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionButtonText,
    this.onActionPressed,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionButtonText;
  final VoidCallback? onActionPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 48,
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                fontWeight: FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
            if (actionButtonText != null && onActionPressed != null) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                child: AppButton(
                  text: actionButtonText!,
                  onPressed: onActionPressed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    required this.onRetry,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.error_outline,
                size: 48,
                color: isDark ? AppColors.darkError : AppColors.lightError,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                fontWeight: FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Semantics(
              button: true,
              enabled: true,
              label: 'Retry',
              hint: 'Double tap to try again',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: SizedBox(
                  width: 200,
                  height: 48,
                  child: AppButton(
                    text: 'Try Again',
                    icon: Icons.refresh,
                    onPressed: onRetry,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppErrorView extends StatelessWidget {
  const AppErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.title,
  });

  final Object error;
  final VoidCallback onRetry;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final errorMessage = ErrorMapper.map(error);
    final isSocketError = error is SocketException ||
        error.toString().contains('SocketException') ||
        errorMessage.toLowerCase().contains('internet') ||
        errorMessage.toLowerCase().contains('offline');

    final displayTitle = title ?? (isSocketError ? 'No Internet Connection' : 'Something went wrong');
    final displayIcon = isSocketError ? Icons.wifi_off : Icons.error_outline;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkErrorSurface : AppColors.lightErrorSurface,
                shape: BoxShape.circle,
              ),
              child: Icon(
                displayIcon,
                size: 48,
                color: isDark ? AppColors.darkError : AppColors.lightError,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              displayTitle,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                fontWeight: FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Semantics(
              button: true,
              enabled: true,
              label: 'Retry',
              hint: 'Double tap to try again',
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: SizedBox(
                  width: 200,
                  height: 48,
                  child: AppButton(
                    text: 'Try Again',
                    icon: Icons.refresh,
                    onPressed: onRetry,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OfflineBanner extends StatelessWidget {
  const OfflineBanner({
    super.key,
    this.isOffline = true,
  });

  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    if (!isOffline) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Semantics(
      liveRegion: true,
      label: 'Offline alert: You are currently offline. Showing cached data.',
      child: Container(
        width: double.infinity,
        color: isDark ? AppColors.darkWarningSurface : AppColors.lightWarningSurface,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off,
              size: 18,
              color: isDark ? AppColors.darkWarning : AppColors.lightWarning,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'You are currently offline. Showing cached data.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark ? AppColors.darkWarning : AppColors.lightWarning,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OfflineErrorView extends StatelessWidget {
  const OfflineErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.isOffline = false,
  });

  final Object error;
  final VoidCallback onRetry;
  final bool isOffline;

  @override
  Widget build(BuildContext context) {
    final errorMessage = ErrorMapper.map(error);
    final isSocketError = error is SocketException ||
        error.toString().contains('SocketException') ||
        errorMessage.toLowerCase().contains('internet');

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isOffline || isSocketError) const OfflineBanner(isOffline: true),
        Expanded(
          child: AppErrorView(
            error: error,
            onRetry: onRetry,
            title: isOffline || isSocketError ? 'No Internet Connection' : 'Connection Failed',
          ),
        ),
      ],
    );
  }
}
