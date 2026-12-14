import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/models/auth_failure.dart';
import '../../application/ports/i_audio_service.dart';
import '../../config/providers.dart';
import '../../l10n/app_strings.dart';
import '../theme/app_theme.dart';
import '../widgets/arcade_backdrop.dart';

/// Authentication screen supporting Login, Register, Logout, and Guest Mode
/// (`FR-038`, `UC-051`).
final class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  bool _isRegisterMode = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    ref.read(audioServiceProvider).playEffect(AudioEffectIds.uiClick);
    final vm = ref.read(authViewModelProvider.notifier);
    final email = _emailController.text;
    final password = _passwordController.text;
    final succeeded = _isRegisterMode
        ? await vm.register(
            email: email,
            password: password,
            username: _usernameController.text,
          )
        : await vm.login(email: email, password: password);
    if (succeeded && mounted) {
      _passwordController.clear();
      _usernameController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref.watch(appLanguageProvider));
    final authState = ref.watch(authViewModelProvider);
    final vm = ref.read(authViewModelProvider.notifier);
    final session = authState.session;
    final errorMessage = switch (authState.authFailure) {
      AuthFailure.invalidUsername => strings.usernameHint,
      AuthFailure.invalidRequest => strings.invalidAuthRequest,
      AuthFailure.usernameTaken => strings.usernameTaken,
      AuthFailure.emailTaken => strings.emailTaken,
      AuthFailure.conflict => strings.authConflict,
      null => authState.errorMessage,
    };

    return Scaffold(
      appBar: AppBar(title: Text(strings.account)),
      body: ArcadeBackdrop(
        child: ListView(
          padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppPalette.midnightPurple, AppPalette.surfaceCard],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppPalette.electricCyan.withValues(alpha: 0.55),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      session != null
                          ? Icons.verified_user_rounded
                          : Icons.person_outline_rounded,
                      color: session != null
                          ? AppPalette.neonMint
                          : AppPalette.electricCyan,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        session != null ? strings.signedInAs : strings.guestMode,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppPalette.softWhite,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  session == null
                      ? strings.authSubtitle
                      : session.username ?? strings.account,
                  key: const ValueKey('auth-identity-label'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: session != null
                            ? AppPalette.neonMint
                            : AppPalette.softWhite.withValues(alpha: 0.78),
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          if (session != null) ...[
            FilledButton.icon(
              key: const ValueKey('auth-logout-button'),
              onPressed: authState.isLoading
                  ? null
                  : () {
                      ref
                          .read(audioServiceProvider)
                          .playEffect(AudioEffectIds.uiClick);
                      vm.logout();
                    },
              icon: const Icon(Icons.logout_rounded),
              label: Text(strings.logout),
            ),
          ] else ...[
            SegmentedButton<bool>(
              segments: [
                ButtonSegment<bool>(
                  value: false,
                  label: Text(
                    strings.login,
                    key: const ValueKey('auth-mode-login'),
                  ),
                  icon: const Icon(Icons.login_rounded),
                ),
                ButtonSegment<bool>(
                  value: true,
                  label: Text(
                    strings.register,
                    key: const ValueKey('auth-mode-register'),
                  ),
                  icon: const Icon(Icons.person_add_alt_1_rounded),
                ),
              ],
              selected: {_isRegisterMode},
              onSelectionChanged: (selection) {
                ref
                    .read(audioServiceProvider)
                    .playEffect(AudioEffectIds.uiClick);
                vm.clearError();
                setState(() => _isRegisterMode = selection.first);
              },
            ),
            const SizedBox(height: 18),
            TextField(
              key: const ValueKey('auth-email-field'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              enabled: !authState.isLoading,
              decoration: InputDecoration(
                labelText: strings.emailLabel,
                prefixIcon: const Icon(Icons.email_outlined),
                border: const OutlineInputBorder(),
              ),
            ),
            if (_isRegisterMode) ...[
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('auth-username-field'),
                controller: _usernameController,
                enabled: !authState.isLoading,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: strings.usernameLabel,
                  helperText: strings.usernameHint,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.alternate_email),
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('auth-password-field'),
              controller: _passwordController,
              obscureText: true,
              enabled: !authState.isLoading,
              decoration: InputDecoration(
                labelText: strings.passwordLabel,
                helperText: _isRegisterMode ? strings.passwordHint : null,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => _submit(),
            ),
            if (errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                errorMessage,
                key: const ValueKey('auth-error-message'),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              key: const ValueKey('auth-submit-button'),
              onPressed: authState.isLoading ? null : _submit,
              icon: authState.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _isRegisterMode
                          ? Icons.person_add_alt_1_rounded
                          : Icons.login_rounded,
                    ),
              label: Text(_isRegisterMode ? strings.register : strings.login),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const ValueKey('auth-guest-button'),
              onPressed: authState.isLoading
                  ? null
                  : () {
                      ref
                          .read(audioServiceProvider)
                          .playEffect(AudioEffectIds.uiClick);
                      Navigator.of(context).pop();
                    },
              child: Text(strings.continueAsGuest),
            ),
          ],
        ],
      ),
    ),
    );
  }
}
