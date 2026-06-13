import 'package:equatable/equatable.dart';

// Base class. Used to compare events.
abstract class AuthState extends Equatable {
  @override
  List<Object?> get props => [];
}

// 1. Initial State (App just opened, the Login screen is normal)
class AuthInitial extends AuthState {}

// 2. Loading State (The user clicked on Login, the loading wheel is spinning)
class AuthLoading extends AuthState {}

// 3. Success! (Token received, can send the user to Home)
class Authenticated extends AuthState {}

// 4. Unlogged (Token expired or he clicked on Logout)
class Unauthenticated extends AuthState {}

// 5. Something went wrong (Incorrect password, API down, etc.)
class AuthError extends AuthState {
  final String message; // The red text that will appear on the screen
  AuthError(this.message);
  @override
  List<Object?> get props => [message];
}
