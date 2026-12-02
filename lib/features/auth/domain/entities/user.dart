import 'package:equatable/equatable.dart';

class User extends Equatable {
  final String? id;
  final String email;
  final String fullName;
  final String? token;

  const User({
    this.id,
    required this.email,
    required this.fullName,
    this.token,
  });

  // Add getter for compatibility
  String get name => fullName;

  @override
  List<Object?> get props => [id, email, fullName, token];
}
