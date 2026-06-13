import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/auth_repository.dart';

import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc({required this.authRepository}) : super(AuthInitial()) {
    // 1. When the App opens, it checks if the user is already logged in.
    on<CheckAuthStatus>((event, emit) {
      final token = authRepository.sharedPreferences.getString('jwt_token');
      if (token != null && token.isNotEmpty) {
        emit(Authenticated()); // Has token = Go to Home
      } else {
        emit(Unauthenticated()); // No token = Stay on Login screen
      }
    });

    // 2. When the user clicks the "Login" button.
    on<LoginRequested>((event, emit) async {
      emit(AuthLoading()); // Tell the screen to show de loading wheel
      try {
        // Try to login using the AuthRepository (wich calls the Spring Boot API)
        await authRepository.authenticateUser(
          event.email,
          event.password,
        ); // If it fails (wrong password)

        emit(Authenticated());
      } catch (e) {
        emit(AuthError(e.toString()));
      }
    });

    // 3. When the user clicks "Logout".
    on<LogoutRequested>((event, emit) async {
      emit(AuthLoading());

      await authRepository.logout(); // Deletes the token from the phone

      emit(Unauthenticated()); // Send user back to Login screen
    });

    // 4. Register event
    on<RegisterRequest>((event, emit) async {
      emit(AuthLoading());
      try {
        await authRepository.registerUser(
          event.name,
          event.email,
          event.password,
        );
        emit(Authenticated());
      } catch (e) {
        print(e.toString());
        emit(AuthError(e.toString()));
      }
    });
  }
}
