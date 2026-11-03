import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../data/repositories/auth_repository.dart';

/// Відновлення пароля (ФВ-7): Firebase надсилає лист із посиланням для скидання.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _loading = false;
  String? _error;
  String? _sentTo;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    final scope = AppScope.of(context);
    final email = _emailController.text.trim();
    setState(() {
      _loading = true;
      _error = null;
      _sentTo = null;
    });
    try {
      await scope.authRepository.sendPasswordResetEmail(email: email);
      scope.analytics.logEvent('password_reset_requested');
      if (mounted) setState(() => _sentTo = email);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  Text('Reset your password', style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    "Enter your corporate email and we'll send you a reset link.",
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  AppTextField(
                    label: 'Email Address',
                    hint: 'researcher@lab-ops.com',
                    prefixIcon: Icons.mail_outline,
                    keyboardType: TextInputType.emailAddress,
                    controller: _emailController,
                    validator: Validators.email,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.normal),
                    StatusBanner(message: _error!),
                  ],
                  if (_sentTo != null) ...[
                    const SizedBox(height: AppSpacing.normal),
                    StatusBanner(
                      kind: BannerKind.success,
                      message: 'Лист для скидання пароля надіслано на $_sentTo. Перевірте пошту (також папку «Спам»).',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.medium),
                  LoadingButton(
                    label: 'Send Reset Link',
                    isLoading: _loading,
                    expanded: true,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back to Sign in'),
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
