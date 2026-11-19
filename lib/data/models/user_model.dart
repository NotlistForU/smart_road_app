class UserModel {
  final String name;
  final String email;
  final bool communitySharingEnabled;

  UserModel({
    required this.name,
    required this.email,
    this.communitySharingEnabled = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    name: json['userName'] ?? 'Motorista',
    email: json['userEmail'] ?? '',
    communitySharingEnabled: json['communitySharingEnabled'] ?? false,
  );

  Map<String, dynamic> toJson() => {
    'userName': name,
    'userEmail': email,
    'communitySharingEnabled': communitySharingEnabled,
  };
}
