class RegisterDTO {
  final String name;
  final String email;
  final String password;
  final bool communitySharingEnabled;

  RegisterDTO({
    required this.name,
    required this.email,
    required this.password,
    required this.communitySharingEnabled,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'password': password,
      'communitySharingEnabled': communitySharingEnabled,
    };
  }
}
