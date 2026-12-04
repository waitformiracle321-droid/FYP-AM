import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/theme_controller.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../academic/presentation/academic_providers.dart';
import '../../auth/presentation/auth_controller.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _changingPassword = false;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (_current.text.isEmpty) {
      AppToast.show(context,
          title: 'Current password required',
          message: 'Enter your current password.',
          error: true);
      return;
    }
    if (_next.text.length < 8) {
      AppToast.show(context,
          title: 'Password is too short',
          message: 'Use at least 8 characters for the new password.',
          error: true);
      return;
    }
    if (_next.text != _confirm.text) {
      AppToast.show(context,
          title: 'Mismatch',
          message: 'New passwords do not match.',
          error: true);
      return;
    }
    setState(() => _changingPassword = true);
    try {
      await ref.read(authRepositoryProvider).changePassword(
            current: _current.text,
            next: _next.text,
          );
      if (mounted) {
        _current.clear();
        _next.clear();
        _confirm.clear();
        AppToast.show(context,
            title: 'Password changed',
            message: 'Use your new password next sign-in.');
      }
    } catch (e) {
      if (mounted) {
        AppToast.show(context,
            title: 'Unable to change password', message: '$e', error: true);
      }
    } finally {
      if (mounted) setState(() => _changingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final themeMode = ref.watch(themeModeProvider);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const PageHeader(
          title: 'Account Settings',
          subtitle: 'Security and application preferences.',
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Security', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Current Password',
                controller: _current,
                obscure: _obscure,
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: const Icon(Icons.visibility_outlined),
                ),
              ),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'New Password', controller: _next, obscure: true),
              const SizedBox(height: 12),
              AppTextField(
                  label: 'Confirm New Password',
                  controller: _confirm,
                  obscure: true),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _changingPassword ? null : _changePassword,
                child: _changingPassword
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Change Password'),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.twoFactorEnabled,
                onChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .apply(settings.copyWith(twoFactorEnabled: v ?? false)),
                title: const Text('Enable Two-Factor Authentication (2FA)'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Application Preferences',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              AppDropdown<String>(
                label: 'Theme Preference',
                value: themeMode == ThemeMode.dark ? 'dark' : 'light',
                items: const [
                  DropdownMenuItem(
                    value: 'light',
                    child: Text('Corporate Trust Light/Blue'),
                  ),
                  DropdownMenuItem(
                    value: 'dark',
                    child: Text('Midnight Blue Dark'),
                  ),
                ],
                onChanged: (v) {
                  if (v == 'dark') {
                    ref
                        .read(themeModeProvider.notifier)
                        .setMode(ThemeMode.dark);
                  } else {
                    ref
                        .read(themeModeProvider.notifier)
                        .setMode(ThemeMode.light);
                  }
                  ref.read(settingsProvider.notifier).apply(
                        settings.copyWith(themePreference: v),
                      );
                },
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: 'Language',
                value: settings.language,
                items: const [
                  DropdownMenuItem(value: 'English', child: Text('English')),
                  DropdownMenuItem(value: 'Urdu', child: Text('Urdu')),
                ],
                onChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .apply(settings.copyWith(language: v)),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.emailNotifications,
                onChanged: (v) => ref.read(settingsProvider.notifier).apply(
                      settings.copyWith(emailNotifications: v ?? false),
                    ),
                title: const Text(
                    'Receive email notifications for important updates'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: settings.pushNotifications,
                onChanged: (v) => ref.read(settingsProvider.notifier).apply(
                      settings.copyWith(pushNotifications: v ?? false),
                    ),
                title: const Text('Receive push notifications in browser/app'),
                controlAffinity: ListTileControlAffinity.leading,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton(
                  onPressed: () {
                    AppToast.show(
                      context,
                      title: 'Settings saved',
                      message: 'Application preferences have been updated.',
                    );
                  },
                  child: const Text('Save Settings'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
