import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../data/repositories/auth_repository.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'widgets/auth_promo_panel.dart';

/// Екран авторизації (ФВ-1…ФВ-6): Form з валідацією, вхід через Firebase Auth,
/// стан завантаження та зрозумілі повідомлення про помилки.
/// Після успішного входу AuthGate (app.dart) сам показує головний екран.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    // Локальна валідація до звернення до Firebase.
    if (!_formKey.currentState!.validate()) return;

    final scope = AppScope.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await scope.authRepository.signIn(
        email: _emailController.text,
        password: _passwordController.text,
        rememberMe: _rememberMe,
      );
      scope.analytics.logLogin();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(String name, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: name),
        builder: (_) => screen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= kWideBreakpoint;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          Expanded(
            child: SafeArea(
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.all(AppSpacing.medium),
                    child: Align(alignment: Alignment.centerLeft, child: BrandLogo()),
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 400),
                          child: _buildForm(context),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          "Don't have an account?",
                          style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () => _open('/register', const RegisterScreen()),
                          child: const Text('Register'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isWide) const Expanded(child: AuthPromoPanel()),
        ],
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sign in to EquipShare', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text('Manage and reserve shared equipment', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.medium),
          AppTextField(
            label: 'Email Address',
            hint: 'researcher@lab-ops.com',
            prefixIcon: Icons.mail_outline,
            keyboardType: TextInputType.emailAddress,
            controller: _emailController,
            validator: Validators.email,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
          ),
          const SizedBox(height: AppSpacing.normal),
          AppTextField(
            label: 'Password',
            hint: 'Enter your password',
            prefixIcon: Icons.shield_outlined,
            isPassword: true,
            controller: _passwordController,
            validator: Validators.passwordRequired,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            autofillHints: const [AutofillHints.password],
          ),
          const SizedBox(height: AppSpacing.small),
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _rememberMe,
                  onChanged: _loading ? null : (v) => setState(() => _rememberMe = v ?? false),
                ),
              ),
              const SizedBox(width: AppSpacing.small),
              const Text('Remember me', style: TextStyle(fontSize: 12)),
              const Spacer(),
              TextButton(
                onPressed: _loading
                    ? null
                    : () => _open('/forgot-password', const ForgotPasswordScreen()),
                child: const Text('Forgot password?'),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.small),
            StatusBanner(message: _error!),
          ],
          const SizedBox(height: AppSpacing.normal),
          LoadingButton(
            label: 'Sign In',
            isLoading: _loading,
            expanded: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
