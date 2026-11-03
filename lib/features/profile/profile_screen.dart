import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/services/crash_reporter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';
import 'widgets/avatar_picker_dialog.dart';
import 'widgets/profile_photo.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late final _nameController = TextEditingController(text: widget.user.name);
  late final _emailController = TextEditingController(text: widget.user.email);
  final _departmentController = TextEditingController();
  final _phoneController = TextEditingController();
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _savingProfile = false;
  bool _updatingPhoto = false;
  bool _changingPassword = false;
  String? _profileMessage;
  String? _profileError;
  String? _passwordMessage;
  String? _passwordError;
  bool _passwordNeedsRelogin = false;

  @override
  void dispose() {
    for (final c in [
      _nameController,
      _emailController,
      _departmentController,
      _phoneController,
      _currentPassword,
      _newPassword,
      _confirmPassword,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_savingProfile) return;
    if (!_profileFormKey.currentState!.validate()) return;
    final scope = AppScope.of(context);
    setState(() {
      _savingProfile = true;
      _profileMessage = null;
      _profileError = null;
    });
    try {
      await scope.authRepository.updateProfile(displayName: _nameController.text);
      scope.analytics.logEvent('profile_updated');
      if (mounted) setState(() => _profileMessage = 'Зміни збережено.');
    } on AuthException catch (e) {
      if (mounted) setState(() => _profileError = e.message);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  void _cancelProfile() {
    setState(() {
      _nameController.text = widget.user.name;
      _departmentController.clear();
      _phoneController.clear();
      _profileMessage = null;
      _profileError = null;
    });
    _profileFormKey.currentState?.reset();
  }

  Future<void> _changePhoto() async {
    final url = await showDialog<String>(
      context: context,
      builder: (_) => AvatarPickerDialog(currentUrl: widget.user.photoUrl),
    );
    if (url == null || !mounted) return;
    await _runPhotoUpdate(() => AppScope.of(context).authRepository.updateProfile(photoUrl: url), 'avatar_changed');
  }

  Future<void> _removePhoto() => _runPhotoUpdate(
        () => AppScope.of(context).authRepository.updateProfile(clearPhoto: true),
        'avatar_removed',
      );

  Future<void> _runPhotoUpdate(Future<void> Function() action, String event) async {
    final scope = AppScope.of(context);
    setState(() {
      _updatingPhoto = true;
      _profileMessage = null;
      _profileError = null;
    });
    try {
      await action();
      scope.analytics.logEvent(event);
    } on AuthException catch (e) {
      if (mounted) setState(() => _profileError = e.message);
    } finally {
      if (mounted) setState(() => _updatingPhoto = false);
    }
  }

  Future<void> _updatePassword() async {
    if (_changingPassword) return;
    if (!_passwordFormKey.currentState!.validate()) return;
    final scope = AppScope.of(context);
    setState(() {
      _changingPassword = true;
      _passwordMessage = null;
      _passwordError = null;
      _passwordNeedsRelogin = false;
    });
    try {
      await scope.authRepository.changePassword(
        currentPassword: _currentPassword.text,
        newPassword: _newPassword.text,
      );
      scope.analytics.logEvent('password_changed');
      if (!mounted) return;
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      _passwordFormKey.currentState?.reset();
      setState(() => _passwordMessage = 'Пароль успішно оновлено.');
    } on AuthException catch (e) {
      if (!mounted) return;
      final wrongCurrent = e.code == 'wrong-password' || e.code == 'invalid-credential';
      setState(() {
        _passwordError = wrongCurrent ? 'Поточний пароль введено невірно.' : e.message;
        _passwordNeedsRelogin = e.requiresRecentLogin;
      });
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  Future<void> _sendTestError() async {
    await CrashReporter.sendTestError();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Тестову помилку надіслано до Sentry.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= kWideBreakpoint;
    final profileCard = _buildProfileCard();
    final securityCard = _buildSecurityCard();

    return Column(
      children: [
        Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          alignment: Alignment.centerLeft,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: const Text.rich(
            TextSpan(
              style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              children: [
                TextSpan(text: 'EquipShare Portal  /  Settings  /  '),
                TextSpan(
                  text: 'Profile',
                  style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.medium),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Account Settings', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Manage your personal details, corporate workspace profile, and login credentials.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.medium),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: profileCard),
                      const SizedBox(width: AppSpacing.medium),
                      Expanded(flex: 5, child: securityCard),
                    ],
                  )
                else ...[
                  profileCard,
                  const SizedBox(height: AppSpacing.medium),
                  securityCard,
                ],
                if (kDebugMode) ...[
                  const SizedBox(height: AppSpacing.medium),
                  _buildDevTools(),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProfileCard() {
    return AppCard(
      child: Form(
        key: _profileFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profile Information', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('Update your identity details shared within the organization.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.normal),
            ProfilePhoto(
              initials: widget.user.initials,
              imageUrl: widget.user.photoUrl,
              busy: _updatingPhoto,
              onChange: _changePhoto,
              onRemove: _removePhoto,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.normal),
              child: Divider(height: 1),
            ),
            AppTextField(
              label: 'Full Name',
              controller: _nameController,
              validator: (v) => Validators.required(v, message: 'Введіть повне ім’я'),
            ),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'Corporate Email',
              controller: _emailController,
              enabled: false,
              helper: 'Corporate email is managed by IT administrator.',
            ),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'Department',
              controller: _departmentController,
            ),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'Phone Number',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
            ),
            if (_profileError != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(message: _profileError!),
            ],
            if (_profileMessage != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(kind: BannerKind.success, message: _profileMessage!),
            ],
            const SizedBox(height: AppSpacing.medium),
            Row(
              children: [
                LoadingButton(label: 'Save Changes', isLoading: _savingProfile, onPressed: _saveProfile),
                const SizedBox(width: AppSpacing.small),
                OutlinedButton(
                  onPressed: _savingProfile ? null : _cancelProfile,
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard() {
    return AppCard(
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Security & Password', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('Ensure your active session uses strong credential properties.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'Current Password',
              controller: _currentPassword,
              isPassword: true,
              hint: 'Enter current password',
              validator: Validators.passwordRequired,
            ),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'New Password',
              controller: _newPassword,
              isPassword: true,
              hint: 'Enter new password',
              helper: 'Must be at least 8 characters with 1 symbol.',
              validator: Validators.newPassword,
            ),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'Confirm New Password',
              controller: _confirmPassword,
              isPassword: true,
              hint: 'Confirm new password',
              validator: Validators.matches(() => _newPassword.text),
            ),
            const SizedBox(height: AppSpacing.normal),
            Container(
              padding: const EdgeInsets.all(AppSpacing.normal),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, size: 16, color: AppColors.primary),
                  SizedBox(width: AppSpacing.small),
                  Expanded(
                    child: Text(
                      'Changing your password will sign you out of all other active device sessions.',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
            if (_passwordError != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(
                message: _passwordError!,
                action: _passwordNeedsRelogin
                    ? TextButton(
                        onPressed: () => AppScope.of(context).authRepository.signOut(),
                        child: const Text('Увійти повторно'),
                      )
                    : null,
              ),
            ],
            if (_passwordMessage != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(kind: BannerKind.success, message: _passwordMessage!),
            ],
            const SizedBox(height: AppSpacing.medium),
            LoadingButton(
              label: 'Update Password',
              isLoading: _changingPassword,
              onPressed: _updatePassword,
            ),
          ],
        ),
      ),
    );
  }

  /// Лише в debug-режимі: перевірка інтеграції Sentry (завдання №2).
  Widget _buildDevTools() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Developer tools (debug only)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text('Перевірка надсилання звітів про помилки до Sentry.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.normal),
          Wrap(
            spacing: AppSpacing.small,
            runSpacing: AppSpacing.small,
            children: [
              OutlinedButton(
                onPressed: _sendTestError,
                child: const Text('Send handled test error'),
              ),
              OutlinedButton(
                onPressed: () => throw StateError('EquipShare: необроблена тестова помилка'),
                child: const Text('Throw unhandled error'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
