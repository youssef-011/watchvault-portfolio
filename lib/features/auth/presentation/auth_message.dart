import '../domain/auth_repository.dart';

String authMessage(AuthFailure failure) => switch (failure) {
  AuthFailure.invalidEmail => 'Enter a valid email address.',
  AuthFailure.invalidCredentials =>
    'Could not sign in with that email and password.',
  AuthFailure.emailInUse =>
    'Could not create an account. Try signing in or resetting your password.',
  AuthFailure.weakPassword => 'Choose a stronger password and try again.',
  AuthFailure.network => 'Check your connection and try again.',
  AuthFailure.rateLimited => 'Too many requests. Wait a moment and try again.',
  AuthFailure.unavailable =>
    'Account access is unavailable right now. Try again later.',
  AuthFailure.unknown => 'Something went wrong. Please try again.',
};
