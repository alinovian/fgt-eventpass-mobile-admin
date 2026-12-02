import '../../domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    super.id,
    required super.email,
    required super.fullName,
    super.token,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, {String? token}) {
    return UserModel(
      id: json['id']?.toString(),
      email: json['email'] ?? '',
      fullName: json['fullName'] ?? 'User',
      token: token ?? json['token'],
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'email': email, 'fullName': fullName, 'token': token};
  }
}
