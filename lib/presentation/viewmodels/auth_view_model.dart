import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/i_use_case.dart';
import '../../application/models/auth_credentials.dart';
import '../../application/models/auth_session.dart';
import '../../application/models/auth_failure.dart';

/// Immutable UI state exposed by [AuthViewModel].
final class AuthViewState {
  const AuthViewState({
    required this.isLoading,
    this.session,
    this.errorMessage,
    this.authFailure,
  });

  const AuthViewState.initial()
      : isLoading = false,
        session = null,
        errorMessage = null,
        authFailure = null;

  final bool isLoading;
  final AuthSession? session;
  final String? errorMessage;
  final AuthFailure? authFailure;

  bool get isAuthenticated => session != null;
}

/// Shared MVVM ViewModel coordinating registration, login, session restore,
/// and logout through decorated Layer 2 use cases (`FR-038`, `UC-051`).
final class AuthViewModel extends StateNotifier<AuthViewState> {
  AuthViewModel({
    required IUseCase<NoParams, AuthSession?> getSessionUseCase,
    required IUseCase<AuthCredentials, AuthSession> loginUseCase,
    required IUseCase<RegistrationCredentials, AuthSession> registerUseCase,
    required IUseCase<NoParams, void> logoutUseCase,
    IUseCase<List<String>, void>? hydrateProgressUseCase,
    List<String> variantGameIds = const [
      'hexa-lines',
      'hexa-fit',
      'hexa-sort',
      'hexa-merge',
    ],
    void Function()? onProgressHydrated,
  })  : _getSession = getSessionUseCase,
        _login = loginUseCase,
        _register = registerUseCase,
        _logout = logoutUseCase,
        _hydrateProgress = hydrateProgressUseCase,
        _variantGameIds = variantGameIds,
        _onProgressHydrated = onProgressHydrated,
        super(const AuthViewState.initial());

  final IUseCase<NoParams, AuthSession?> _getSession;
  final IUseCase<AuthCredentials, AuthSession> _login;
  final IUseCase<RegistrationCredentials, AuthSession> _register;
  final IUseCase<NoParams, void> _logout;
  final IUseCase<List<String>, void>? _hydrateProgress;
  final List<String> _variantGameIds;
  final void Function()? _onProgressHydrated;

  Future<void> loadSession() async {
    state = AuthViewState(isLoading: true, session: state.session);
    try {
      final session = await _getSession.execute(const NoParams());
      state = AuthViewState(isLoading: false, session: session);
      if (session != null) {
        await _hydrateRemoteProgress();
      }
    } catch (error) {
      state = AuthViewState(
        isLoading: false,
        session: state.session,
        errorMessage: error is AuthFailure ? null : _formatError(error),
        authFailure: error is AuthFailure ? error : null,
      );
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = AuthViewState(isLoading: true, session: state.session);
    try {
      final session = await _login.execute(
        AuthCredentials(email: email.trim(), password: password),
      );
      state = AuthViewState(isLoading: false, session: session);
      await _hydrateRemoteProgress();
      return true;
    } catch (error) {
      state = AuthViewState(
        isLoading: false,
        session: state.session,
        errorMessage: error is AuthFailure ? null : _formatError(error),
        authFailure: error is AuthFailure ? error : null,
      );
      return false;
    }
  }

  Future<bool> register({
    required String username,
    required String email,
    required String password,
  }) async {
    state = AuthViewState(isLoading: true, session: state.session);
    try {
      final session = await _register.execute(
        RegistrationCredentials(
          email: email.trim(),
          password: password,
          username: username,
        ),
      );
      state = AuthViewState(isLoading: false, session: session);
      await _hydrateRemoteProgress();
      return true;
    } catch (error) {
      state = AuthViewState(
        isLoading: false,
        session: state.session,
        errorMessage: error is AuthFailure ? null : _formatError(error),
        authFailure: error is AuthFailure ? error : null,
      );
      return false;
    }
  }

  Future<void> _hydrateRemoteProgress() async {
    final hydrate = _hydrateProgress;
    if (hydrate == null) {
      return;
    }
    try {
      await hydrate.execute(_variantGameIds);
      _onProgressHydrated?.call();
    } catch (_) {
      // Hydration failures must never break authentication flow.
    }
  }

  Future<void> logout() async {
    state = AuthViewState(isLoading: true, session: state.session);
    try {
      await _logout.execute(const NoParams());
      state = const AuthViewState(isLoading: false, session: null);
    } catch (error) {
      state = AuthViewState(
        isLoading: false,
        session: state.session,
        errorMessage: error is AuthFailure ? null : _formatError(error),
        authFailure: error is AuthFailure ? error : null,
      );
    }
  }

  void clearError() {
    if (state.errorMessage != null || state.authFailure != null) {
      state = AuthViewState(isLoading: state.isLoading, session: state.session);
    }
  }

  static String _formatError(Object error) {
    if (error is ArgumentError && error.message != null) {
      return error.message.toString();
    }
    return error.toString().replaceFirst('Exception: ', '');
  }
}
