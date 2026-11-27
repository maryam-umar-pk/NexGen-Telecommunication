import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_input.dart';
import '../../../core/widgets/app_toast.dart';
import '../providers/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _pinController = TextEditingController();

  String? _identifierError;
  String? _pinError;

  @override
  void dispose() {
    _identifierController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  void _handleSubmit() async {
    setState(() {
      _identifierError = _identifierController.text.trim().isEmpty
          ? 'Please enter phone number or email'
          : null;
      _pinError = _pinController.text.trim().isEmpty
          ? 'Please enter your PIN'
          : _pinController.text.trim().length != 4
              ? 'PIN must be exactly 4 digits'
              : null;
    });

    if (_identifierError != null || _pinError != null) {
      return;
    }

    await ref.read(authProvider.notifier).signIn(
          phoneOrEmail: _identifierController.text.trim(),
          pin: _pinController.text.trim(),
        );

    final currentState = ref.read(authProvider);
    if (currentState is AuthError && mounted) {
      AppToast.showError(context, currentState.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authProvider);
    final isLoading = authState is AuthLoading;

    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next is AuthError && mounted) {
        AppToast.showError(context, next.message);
      }
    });

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.wifi_rounded,
                      size: 64,
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'NexGen Telecommunication',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sign in with your phone number or email and PIN',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 32),
                    AppTextInput(
                      label: 'Phone Number or Email',
                      hint: 'e.g. 03014445566 or user@example.com',
                      controller: _identifierController,
                      keyboardType: TextInputType.text,
                      prefixIcon: Icons.person_outline,
                      errorText: _identifierError,
                      onChanged: (_) {
                        if (_identifierError != null) {
                          setState(() => _identifierError = null);
                        }
                      },
                      enabled: !isLoading,
                    ),
                    const SizedBox(height: 20),
                    AppTextInput(
                      label: 'PIN / Password',
                      hint: 'Enter your 4-digit PIN',
                      controller: _pinController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      obscureText: true,
                      isPinField: true,
                      prefixIcon: Icons.lock_outline,
                      errorText: _pinError,
                      onChanged: (_) {
                        if (_pinError != null) {
                          setState(() => _pinError = null);
                        }
                      },
                      enabled: !isLoading,
                    ),
                    const SizedBox(height: 32),
                    AppButton(
                      text: 'Sign In',
                      onPressed: isLoading ? null : _handleSubmit,
                      isLoading: isLoading,
                      semanticsLabel: 'Sign in button',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
