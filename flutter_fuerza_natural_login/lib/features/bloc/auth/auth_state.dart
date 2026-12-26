part of 'auth_bloc.dart';

abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final UserModel user;
  const AuthAuthenticated(this.user);
}

class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Hay sesión guardada, pero no se ha podido comprobar (sin conexión, servidor caído).
class AuthSinConexion extends AuthState {
  final String message;
  const AuthSinConexion(this.message);
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}
