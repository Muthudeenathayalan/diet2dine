import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/google_sign_in_button.dart';
import '../../../../core/widgets/nourish_button.dart';
import '../../../../core/widgets/nourish_card.dart';
import '../../../../core/widgets/nourish_text_field.dart';
import '../../controllers/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _errorMessage = null);

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final success = await ref
        .read(authControllerProvider.notifier)
        .signIn(email, password);

    if (!success && mounted) {
      final state = ref.read(authControllerProvider);
      final rawErr = state.error?.toString() ?? '';
      String friendly;
      if (rawErr.contains('invalid-credential') ||
          rawErr.contains('INVALID_LOGIN_CREDENTIALS') ||
          rawErr.contains('user-not-found') ||
          rawErr.contains('wrong-password')) {
        friendly =
            'Incorrect email or password. Please check your credentials.\n• Note: Passwords are case-sensitive (e.g. Dietitian password is Admin@12345 with a capital "A").';
      } else if (rawErr.contains('too-many-requests')) {
        friendly =
            'Too many unsuccessful sign-in attempts. Please wait a few moments and try again.';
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

    final success = await ref
        .read(authControllerProvider.notifier)
        .signInWithGoogle();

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
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand Header
                  Semantics(
                    header: true,
                    child: Column(
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFDFBA63),
                              width: 2.5,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x30060A12),
                                blurRadius: 16,
                                offset: Offset(0, 6),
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
                        const SizedBox(height: 16),
                        Text(
                          AppConstants.appName,
                          textAlign: TextAlign.center,
                          style: AppTypography.serifHeading(
                            fontSize: 40,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          AppConstants.tagline,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(
                            fontSize: 16,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Login Form Card
                  NourishCard(
                    padding: const EdgeInsets.all(28),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Welcome back',
                            style: AppTypography.serifHeading(fontSize: 24),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Sign in with your email to access your daily nourishment plan.',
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
                                return 'Please enter your email address.';
                              }
                              if (!val.contains('@') || !val.contains('.')) {
                                return 'Please enter a valid email address.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 18),

                          NourishTextField(
                            label: 'Password',
                            hint: 'Enter your password',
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
                              if (val == null || val.isEmpty) {
                                return 'Please enter your password.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 8),

                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () => context.push('/forgot-password'),
                              child: const Text('Forgot password?'),
                            ),
                          ),
                          const SizedBox(height: 16),

                          NourishButton(
                            text: 'Sign In',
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
                                  'or continue with',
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

                          // Google Sign-In Button
                          GoogleSignInButton(
                            onPressed: _signInWithGoogle,
                            isLoading: isLoading,
                          ),
                          const SizedBox(height: 20),

                          OutlinedButton.icon(
                            onPressed: () => context.push('/register'),
                            icon: const Icon(Icons.person_add_outlined, size: 18),
                            label: const Text(
                              "Don't have an account? Create Account",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary, width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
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
