import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/services/crash_reporter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/loading_button.dart';
import '../../core/widgets/status_banner.dart';
import '../../data/models/app_user.dart';
import '../../state/auth_notifier.dart';
import '../../state/profile_notifier.dart';
import 'widgets/avatar_picker_dialog.dart';
import 'widgets/profile_photo.dart';

/// Керування профілем і зміна пароля (ФВ-33…ФВ-42). Стан і запити живуть у
/// ProfileNotifier; екран тримає лише контролери полів (ефемерний стан).
/// Ім'я та фото зберігаються у Firebase Auth, відділ і телефон — локально
/// (SharedPreferences), окремо для кожного користувача.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _departmentController;
  late final TextEditingController _phoneController;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void initState() {
    super.initState();
    final profile = context.read<ProfileNotifier>();
    _nameController = TextEditingController(text: widget.user.name);
    _emailController = TextEditingController(text: widget.user.email);
    _departmentController = TextEditingController(text: profile.department);
    _phoneController = TextEditingController(text: profile.phone);
    _fieldsFilled = profile.loaded;
  }

  /// Відділ і телефон приходять із Firestore асинхронно — заповнюємо поля один раз.
  bool _fieldsFilled = false;

  void _fillFromProfile(ProfileNotifier profile) {
    if (_fieldsFilled || !profile.loaded) return;
    _fieldsFilled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _departmentController.text = profile.department;
      _phoneController.text = profile.phone;
    });
  }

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
    if (!_profileFormKey.currentState!.validate()) return;
    await context.read<ProfileNotifier>().saveProfile(
          name: _nameController.text,
          department: _departmentController.text,
          phone: _phoneController.text,
        );
  }

  void _cancelProfile() {
    final profile = context.read<ProfileNotifier>();
    _nameController.text = widget.user.name;
    _departmentController.text = profile.department;
    _phoneController.text = profile.phone;
    profile.clearProfileMessages();
    _profileFormKey.currentState?.reset();
  }

  Future<void> _changePhoto() async {
    final profile = context.read<ProfileNotifier>();
    final url = await showDialog<String>(
      context: context,
      builder: (_) => AvatarPickerDialog(uid: widget.user.uid, currentUrl: widget.user.photoUrl),
    );
    if (url == null) return;
    await profile.setPhoto(url);
  }

  Future<void> _updatePassword() async {
    if (!_passwordFormKey.currentState!.validate()) return;
    final ok = await context.read<ProfileNotifier>().changePassword(
          currentPassword: _currentPassword.text,
          newPassword: _newPassword.text,
        );
    if (!ok || !mounted) return;
    _currentPassword.clear();
    _newPassword.clear();
    _confirmPassword.clear();
    _passwordFormKey.currentState?.reset();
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
    final profile = context.watch<ProfileNotifier>();
    _fillFromProfile(profile);
    final profileCard = _buildProfileCard(profile);
    final securityCard = _buildSecurityCard(profile);

    return Column(
      children: [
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

  Widget _buildProfileCard(ProfileNotifier profile) {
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
              busy: profile.updatingPhoto,
              onChange: _changePhoto,
              onRemove: profile.removePhoto,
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
              helper: 'Зберігається в Cloud Firestore (users/{uid}).',
            ),
            const SizedBox(height: AppSpacing.normal),
            AppTextField(
              label: 'Phone Number',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              helper: 'Зберігається в Cloud Firestore (users/{uid}).',
            ),
            if (profile.profileError != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(message: profile.profileError!),
            ],
            if (profile.profileMessage != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(kind: BannerKind.success, message: profile.profileMessage!),
            ],
            const SizedBox(height: AppSpacing.medium),
            Row(
              children: [
                LoadingButton(label: 'Save Changes', isLoading: profile.savingProfile, onPressed: _saveProfile),
                const SizedBox(width: AppSpacing.small),
                OutlinedButton(
                  onPressed: profile.savingProfile ? null : _cancelProfile,
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSecurityCard(ProfileNotifier profile) {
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
            if (profile.passwordError != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(
                message: profile.passwordError!,
                action: profile.passwordNeedsRelogin
                    ? TextButton(
                        onPressed: () => context.read<AuthNotifier>().signOut(),
                        child: const Text('Увійти повторно'),
                      )
                    : null,
              ),
            ],
            if (profile.passwordMessage != null) ...[
              const SizedBox(height: AppSpacing.normal),
              StatusBanner(kind: BannerKind.success, message: profile.passwordMessage!),
            ],
            const SizedBox(height: AppSpacing.medium),
            LoadingButton(
              label: 'Update Password',
              isLoading: profile.changingPassword,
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
