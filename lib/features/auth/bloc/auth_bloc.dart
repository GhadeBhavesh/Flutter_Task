import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task/core/services/auth_service.dart';
import 'package:task/features/auth/bloc/auth_event.dart';
import 'package:task/features/auth/bloc/auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthService authService})
    : _authService = authService,
      super(
        AuthState(isFirebaseConfigured: authService.isFirebaseConfigured),
      ) {
    on<AuthSessionCheckRequested>(_onSessionCheckRequested);
    on<AuthGoogleSignInRequested>(_onGoogleSignInRequested);
    on<AuthDemoSignInRequested>(_onDemoSignInRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final AuthService _authService;

  Future<void> _onSessionCheckRequested(
    AuthSessionCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        clearError: true,
        isFirebaseConfigured: _authService.isFirebaseConfigured,
      ),
    );
    try {
      final owner = await _authService.getCurrentOwner();
      if (owner != null) {
        emit(
          state.copyWith(
            status: AuthStatus.authenticated,
            owner: owner,
            clearError: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: AuthStatus.unauthenticated,
            clearOwner: true,
            clearError: true,
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          clearOwner: true,
          errorMessage: 'Session check failed: $e',
        ),
      );
    }
  }

  Future<void> _onGoogleSignInRequested(
    AuthGoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final owner = await _authService.signInWithGoogle();
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          owner: owner,
          clearError: true,
        ),
      );
    } on AuthFailureException catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          clearOwner: true,
          errorMessage: e.message,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          clearOwner: true,
          errorMessage: 'Unexpected sign-in error: $e',
        ),
      );
    }
  }

  Future<void> _onDemoSignInRequested(
    AuthDemoSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    try {
      final owner = await _authService.signInWithDemoOwner();
      emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          owner: owner,
          clearError: true,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: AuthStatus.failure,
          clearOwner: true,
          errorMessage: 'Unable to start preview session: $e',
        ),
      );
    }
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearError: true));
    await _authService.signOut();
    emit(
      state.copyWith(
        status: AuthStatus.unauthenticated,
        clearOwner: true,
        clearError: true,
      ),
    );
  }
}
