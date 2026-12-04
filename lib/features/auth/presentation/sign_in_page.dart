import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/common_widgets.dart';
import 'auth_controller.dart';

class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key});

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(
            _email.text,
            _password.text,
          );
      final role = ref.read(authControllerProvider).valueOrNull?.role;
      if (mounted) {
        context.go(switch (role) {
          'Teacher' => '/teacher/dashboard',
          'Student' => '/student/dashboard',
          'Parent' => '/parent/dashboard',
          _ => '/academic/dashboard',
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error is ApiException
              ? error.message
              : 'Unable to reach the sign-in service. Please try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final split = constraints.maxWidth >= 900;
          final form = _FormPanel(
            email: _email,
            password: _password,
            obscure: _obscure,
            submitting: _submitting,
            error: _error,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
            onSubmit: _submit,
          );
          if (!split) {
            return ColoredBox(
              color: Theme.of(context).colorScheme.surface,
              child: SafeArea(
                child: ListView(
                  children: [
                    _BrandPanel(compact: true, tokens: tokens),
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: form,
                    ),
                  ],
                ),
              ),
            );
          }
          return Row(
            children: [
              Expanded(child: _BrandPanel(compact: false, tokens: tokens)),
              Expanded(
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: SingleChildScrollView(child: form),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.compact, required this.tokens});
  final bool compact;
  final AppTokens tokens;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 28 : 56),
      color: tokens.brandPanel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.school_outlined,
                    color: scheme.onPrimary, size: 21),
              ),
              const SizedBox(width: 10),
              Text(
                AppConstants.appName,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppConstants.moduleName,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: tokens.info,
                  letterSpacing: 1.2,
                ),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: scheme.primary.withValues(alpha: 0.55)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle, size: 8, color: scheme.primary),
                const SizedBox(width: 7),
                Text(
                  AppConstants.trustedBadge.toUpperCase(),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            AppConstants.tagline,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 12),
          Text(
            AppConstants.supportCopy,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: scheme.onPrimary.withValues(alpha: 0.72),
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _FormPanel extends StatelessWidget {
  const _FormPanel({
    required this.email,
    required this.password,
    required this.obscure,
    required this.submitting,
    required this.error,
    required this.onToggleObscure,
    required this.onSubmit,
  });

  final TextEditingController email;
  final TextEditingController password;
  final bool obscure;
  final bool submitting;
  final String? error;
  final VoidCallback onToggleObscure;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'WELCOME',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  letterSpacing: 1.4,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text('Sign in to your account',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: context.tokens.heading,
                  )),
          const SizedBox(height: 6),
          Text(
            'Enter your registered email and password to continue',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 24),
          AppTextField(
            label: 'Email Address',
            hint: 'name@institution.edu',
            controller: email,
            keyboardType: TextInputType.emailAddress,
            requiredField: true,
            prefix: const Icon(Icons.mail_outline),
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'Password',
            controller: password,
            obscure: obscure,
            requiredField: true,
            prefix: const Icon(Icons.lock_outline),
            suffix: IconButton(
              onPressed: onToggleObscure,
              icon: Icon(obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Password reset'),
                  content: const Text(
                      'Contact your institution administrator to reset your password.'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'))
                  ],
                ),
              ),
              child: const Text('Forgot password?'),
            ),
          ),
          if (error != null) ...[
            ErrorBanner(message: error!),
            const SizedBox(height: 14),
          ],
          ElevatedButton(
            onPressed: submitting ? null : onSubmit,
            child: submitting
                ? SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  )
                : const Text('Sign In'),
          ),
        ],
      ),
    );
  }
}
