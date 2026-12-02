import 'package:equatable/equatable.dart';

/// Guest entity representing an event participant
/// Contains personal information and optional face recognition data
class Guest extends Equatable {
  final int id;
  final int userID;
  final String fullName;
  final String affiliation;
  final String email;
  final String phone;
  final String? faceEmbedding;
  final String? photoUrl;
  final String? category;
  final int? ticketId;
  final String? status;

  const Guest({
    required this.id,
    required this.userID,
    required this.fullName,
    required this.affiliation,
    required this.email,
    required this.phone,
    this.faceEmbedding,
    this.photoUrl,
    this.category,
    this.ticketId,
    this.status,
  });

  @override
  List<Object?> get props => [
    id,
    userID,
    fullName,
    affiliation,
    email,
    phone,
    faceEmbedding,
    photoUrl,
    category,
    ticketId,
    status,
  ];
}
