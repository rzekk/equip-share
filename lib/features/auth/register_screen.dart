import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../state/auth_notifier.dart';

/// Екран реєстрації (ФВ-8). Form із валідацією: ім'я обов'язкове, email має
/// коректний формат, пароль ≥ 8 символів із 1 спецсимволом, паролі збігаються.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthNotifier>().clearError();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthNotifier>();
    if (auth.isBusy) return;
    if (!_formKey.currentState!.validate()) return;

    final navigator = Navigator.of(context);
    final ok = await auth.signUp(
      fullName: _nameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );
    // Користувач уже авторизований: AuthGate покаже головний екран,
    // а цей маршрут потрібно прибрати зі стека.
    if (ok) navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    final loading = auth.isBusy;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const BrandLogo(),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Create an account', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text('Register to book shared equipment', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: AppSpacing.medium),
                  AppTextField(
                    label: 'Full Name',
                    hint: 'Dr. Sarah Jenkins',
                    prefixIcon: Icons.person_outline,
                    controller: _nameController,
                    validator: (v) => Validators.required(v, message: 'Введіть повне ім’я'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.normal),
                  AppTextField(
                    label: 'Email Address',
                    hint: 'researcher@lab-ops.com',
                    prefixIcon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    controller: _emailController,
                    validator: Validators.email,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.normal),
                  AppTextField(
                    label: 'Password',
                    hint: 'At least 8 characters with 1 symbol',
                    prefixIcon: Icons.shield_outlined,
                    isPassword: true,
                    controller: _passwordController,
                    validator: Validators.newPassword,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: AppSpacing.normal),
                  AppTextField(
                    label: 'Confirm Password',
                    hint: 'Repeat password',
                    prefixIcon: Icons.shield_outlined,
                    isPassword: true,
                    controller: _confirmController,
                    validator: Validators.matches(() => _passwordController.text),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                  if (auth.error != null) ...[
                    const SizedBox(height: AppSpacing.normal),
                    StatusBanner(message: auth.error!),
                  ],
                  const SizedBox(height: AppSpacing.medium),
                  LoadingButton(
                    label: 'Create Account',
                    isLoading: loading,
                    expanded: true,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Center(
                    child: TextButton(
                      onPressed: loading ? null : () => Navigator.of(context).pop(),
                      child: const Text('Already have an account? Sign in'),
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
