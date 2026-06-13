/*
Package used to make comparing the content of objects easier.
Because without the package, it is necessary to compare each attribute of the object to check if it is equal.
For example, you cannot do student01 === student02 equal in JavaScript.
In this example, even if student01 and student02 have the same attributes, the dart will report them as different because they are different objects.
With the equatable package, you can compare the attributes of one object to the attributes of another object.
*/
import 'package:equatable/equatable.dart';

// Base class. Used to compare events.
abstract class AuthEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  LoginRequested({required this.email, required this.password});

  /*
  In two consecutive login events,
  it's already possible to identify that the email and password are the same, preventing duplicate processing.
  */
  @override
  List<Object?> get props => [email, password];
}

class LogoutRequested extends AuthEvent {}

class CheckAuthStatus extends AuthEvent {}

class RegisterRequest extends AuthEvent {
  final String name;
  final String email;
  final String password;

  RegisterRequest({
    required this.name,
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [name, email, password];
}
