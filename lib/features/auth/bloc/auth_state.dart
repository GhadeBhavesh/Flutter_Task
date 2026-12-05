import 'package:equatable/equatable.dart';
import 'package:task/core/models/device_owner.dart';

enum AuthStatus { unknown, unauthenticated, loading, authenticated, failure }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.owner,
    this.errorMessage,
    this.isFirebaseConfigured = false,
  });

  final AuthStatus status;
  final DeviceOwner? owner;
  final String? errorMessage;
  final bool isFirebaseConfigured;

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && owner != null;

  AuthState copyWith({
    AuthStatus? status,
    DeviceOwner? owner,
    bool clearOwner = false,
    String? errorMessage,
    bool clearError = false,
    bool? isFirebaseConfigured,
  }) {
    return AuthState(
      status: status ?? this.status,
      owner: clearOwner ? null : (owner ?? this.owner),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isFirebaseConfigured: isFirebaseConfigured ?? this.isFirebaseConfigured,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    status,
    owner,
    errorMessage,
    isFirebaseConfigured,
  ];
}
