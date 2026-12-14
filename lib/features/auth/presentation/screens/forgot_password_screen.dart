import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/nourish_button.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../../core/widgets/nourish_text_field.dart';
import '../../controllers/auth_controller.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _sent = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _errorMessage = null);
    final email = _emailController.text.trim();
    final ok = await ref
        .read(authControllerProvider.notifier)
        .sendPasswordReset(email);
    if (!mounted) return;
    if (ok) {
      setState(() => _sent = true);
    } else {
      final rawErr = ref.read(authControllerProvider).error?.toString() ?? '';
      String friendly;
      if (rawErr.contains('invalid-email')) {
        friendly = 'Please enter a valid email address.';
      } else if (rawErr.contains('user-not-found')) {
        friendly = 'No account was found with that email address.';
      } else if (rawErr.contains('too-many-requests')) {
        friendly =
            'Too many reset attempts. Please wait a few moments and try again.';
      } else if (rawErr.contains('network-request-failed')) {
        friendly =
            'Network error. Please check your internet connection and try again.';
      } else if (rawErr.isNotEmpty) {
        friendly = rawErr.replaceAll('Exception: ', '');
      } else {
        friendly =
            'Unable to send reset email. Please check the address and try again.';
      }
      setState(() => _errorMessage = friendly);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Reset Password'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back to Sign In',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/login');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: NourishCard(
                padding: const EdgeInsets.all(28),
                child: _sent
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Icon(
                            Icons.mark_email_read_outlined,
                            size: 54,
                            color: AppColors.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Password Reset Sent',
                            textAlign: TextAlign.center,
                            style: AppTypography.serifHeading(fontSize: 24),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'We sent password recovery instructions to ${_emailController.text.trim()}. Please check your inbox and spam/junk folder.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodyText(fontSize: 16),
                          ),
                          const SizedBox(height: 28),
                          NourishButton(
                            text: 'Back to Sign In',
                            onPressed: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/login');
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => setState(() {
                                      _sent = false;
                                      _errorMessage = null;
                                    }),
                            child: const Text('Try another email or resend'),
                          ),
                        ],
                      )
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Reset your password',
                              style: AppTypography.serifHeading(fontSize: 24),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Enter your account email and we will send you a link to reset your password.',
                              style: AppTypography.caption(fontSize: 15),
                            ),
                            const SizedBox(height: 20),
                            if (_errorMessage != null) ...[
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.errorLight,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.error),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.info_outline,
                                      color: AppColors.error,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: AppTypography.caption(
                                          fontSize: 14,
                                          color: AppColors.error,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                            NourishTextField(
                              label: 'Email address',
                              hint: 'your.name@example.com',
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              prefixIcon: const Icon(
                                Icons.email_outlined,
                                color: AppColors.primary,
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Please enter your email.';
                                }
                                if (!val.contains('@') || !val.contains('.')) {
                                  return 'Please enter a valid email address.';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),
                            NourishButton(
                              text: 'Send Reset Link',
                              onPressed: _submit,
                              isLoading: isLoading,
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
