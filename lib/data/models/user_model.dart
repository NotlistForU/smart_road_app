class UserModel {
  final String name;
  final String email;

  UserModel({required this.name, required this.email});

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    name: json['userName'] ?? 'Motorista',
    email: json['userEmail'] ?? '',
  );

  Map<String, dynamic> toJson() => {'userName': name, 'userEmail': email};
}
