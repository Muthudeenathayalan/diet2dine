import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:diet2dine/core/theme/app_colors.dart';
import 'package:diet2dine/core/theme/app_typography.dart';
import 'package:diet2dine/core/widgets/google_sign_in_button.dart';
import 'package:diet2dine/core/widgets/nourish_button.dart';
import 'package:diet2dine/core/widgets/nourish_card.dart';
import 'package:diet2dine/core/widgets/nourish_text_field.dart';
import 'package:diet2dine/features/auth/controllers/auth_controller.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _errorMessage = null);

    final age = int.tryParse(_ageController.text.trim());
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final name = _nameController.text.trim();

    final success = await ref
        .read(authControllerProvider.notifier)
        .register(
          email: email,
          password: password,
          displayName: name,
          age: age,
        );

    if (!success && mounted) {
      final state = ref.read(authControllerProvider);
      final rawErr = state.error?.toString() ?? '';
      String friendly;
      if (rawErr.contains('email-already-in-use')) {
        friendly = 'An account with this email already exists. Please go back and sign in.';
      } else if (rawErr.contains('weak-password')) {
        friendly = 'Password is too weak. Please use at least 6 characters.';
      } else {
        friendly = rawErr.replaceAll('Exception: ', '');
      }
      setState(() {
        _errorMessage = friendly;
      });
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _errorMessage = null);

    final age = int.tryParse(_ageController.text.trim());
    final name = _nameController.text.trim();

    final success = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle(
          displayName: name.isNotEmpty ? name : null,
          age: age,
        );

    if (!success && mounted) {
      final state = ref.read(authControllerProvider);
      if (state.hasError) {
        final rawErr = state.error?.toString() ?? '';
        String friendly;
        if (rawErr.contains('unauthorized-domain')) {
          friendly =
              'Google Sign-In is authorized for diet2dine.web.app and http://localhost:8085. If testing locally, please run flutter with --web-port=8085.';
        } else if (rawErr.contains('popup_closed_by_user')) {
          friendly = 'Sign-in window was closed. Please select your Google account to proceed.';
        } else if (rawErr.contains('popup-blocked') ||
            rawErr.contains('popup_blocked')) {
          friendly =
              'Popup was blocked by your browser. Please allow popups for diet2dine and try again.';
        } else {
          friendly = rawErr.replaceAll('Exception: ', '');
        }
        setState(() {
          _errorMessage = friendly;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Create Account'),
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
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFDFBA63),
                        width: 2.0,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x25060A12),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/images/diet2dine_logo.png',
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  NourishCard(
                    padding: const EdgeInsets.all(28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Begin your care journey',
                            style: AppTypography.serifHeading(fontSize: 24),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Create your account to receive personalized daily meal guidance tailored by your dietitian.',
                            style: AppTypography.caption(fontSize: 15),
                          ),
                          const SizedBox(height: 24),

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
                                    size: 22,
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
                            const SizedBox(height: 18),
                          ],

                          NourishTextField(
                            label: 'Full Name',
                            hint: 'e.g. Martha Jenkins',
                            controller: _nameController,
                            prefixIcon: const Icon(
                              Icons.person_outline,
                              color: AppColors.primary,
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter your full name.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

                          NourishTextField(
                            label: 'Age',
                            hint: 'e.g. 35',
                            controller: _ageController,
                            keyboardType: TextInputType.number,
                            prefixIcon: const Icon(
                              Icons.cake_outlined,
                              color: AppColors.primary,
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'Please enter your age.';
                              }
                              final n = int.tryParse(val.trim());
                              if (n == null || n < 1 || n > 120) {
                                return 'Please enter a valid age (1-120).';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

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
                          const SizedBox(height: 18),

                          NourishTextField(
                            label: 'Password (min. 6 characters)',
                            hint: 'Create a secure password',
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              color: AppColors.primary,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                            ),
                            validator: (val) {
                              if (val == null || val.length < 6) {
                                return 'Password must be at least 6 characters.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

                          NourishTextField(
                            label: 'Confirm Password',
                            hint: 'Re-enter your password',
                            controller: _confirmPasswordController,
                            obscureText: _obscureConfirmPassword,
                            prefixIcon: const Icon(
                              Icons.lock_reset_outlined,
                              color: AppColors.primary,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureConfirmPassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscureConfirmPassword =
                                      !_obscureConfirmPassword,
                                );
                              },
                              tooltip: _obscureConfirmPassword
                                  ? 'Show password'
                                  : 'Hide password',
                            ),
                            validator: (val) {
                              if (val == null || val.isEmpty) {
                                return 'Please confirm your password.';
                              }
                              if (val != _passwordController.text) {
                                return 'Passwords do not match.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 28),

                          NourishButton(
                            text: 'Create My Account',
                            onPressed: _submit,
                            isLoading: isLoading,
                          ),
                          const SizedBox(height: 18),

                          // Divider
                          Row(
                            children: [
                              const Expanded(
                                child: Divider(
                                  color: AppColors.border,
                                  thickness: 1,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: Text(
                                  'or register with',
                                  style: AppTypography.caption(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const Expanded(
                                child: Divider(
                                  color: AppColors.border,
                                  thickness: 1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          GoogleSignInButton(
                            onPressed: _signInWithGoogle,
                            isLoading: isLoading,
                            text: 'Continue with Google',
                          ),
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Already registered? ',
                                style: AppTypography.bodyText(fontSize: 16),
                              ),
                              TextButton(
                                onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/login');
            }
          },
                                child: const Text('Sign in'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
