import '../../domain/entities/guest.dart';

/// Data model for Guest entity
/// Handles JSON serialization and additional fields for tickets and QR codes
class GuestModel extends Guest {
  final String? qrcode;

  const GuestModel({
    required super.id,
    required super.userID,
    required super.fullName,
    required super.affiliation,
    required super.email,
    required super.phone,
    super.faceEmbedding,
    super.photoUrl,
    super.category,
    super.ticketId,
    super.status,
    this.qrcode,
  });

  factory GuestModel.fromJson(Map<String, dynamic> json) {
    // Handle different API response structures
    // For event participants: {id, guestID, eventID, categoryID, qrcode, status, fullName, category, affiliation, email, phone}
    // For direct guests: {id, userID, fullName, affiliation, email, phone, ...}

    // Check if this is event participant data (has guestID field)
    final isEventParticipant = json.containsKey('guestID');

    return GuestModel(
      id: int.parse((json['guestID'] ?? json['id']).toString()),
      userID: int.parse(
        json['userID']?.toString() ?? json['guestID']?.toString() ?? '0',
      ),
      fullName: json['fullName'] ?? json['guestName'] ?? '',
      affiliation: json['affiliation'] ?? 'Peserta Event',
      email: json['email'] ?? '',
      phone: json['phone'] ?? '',
      faceEmbedding: json['faceEmbedding'],
      photoUrl: json['photoUrl'],
      category: json['category'] ?? json['categoryName'],
      qrcode: json['qrcode']?.toString(),
      ticketId: isEventParticipant
          ? int.tryParse(json['id']?.toString() ?? '0')
          : null,
      status: json['status']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userID': userID,
      'fullName': fullName,
      'affiliation': affiliation,
      'email': email,
      'phone': phone,
      'faceEmbedding': faceEmbedding,
      'photoUrl': photoUrl,
      'category': category,
      'qrcode': qrcode,
      'ticketId': ticketId,
      'status': status,
    };
  }

  // Method untuk table guests saja (tanpa qrcode, ticketId, status)
  Map<String, dynamic> toGuestJson() {
    return {
      'id': id,
      'userID': userID,
      'fullName': fullName,
      'affiliation': affiliation,
      'email': email,
      'phone': phone,
      'faceEmbedding': faceEmbedding,
      'photoUrl': photoUrl,
      'category': category,
    };
  }

  // Factory untuk create request (tanpa id)
  factory GuestModel.fromCreateRequest({
    required int userID,
    required String fullName,
    required String affiliation,
    required String email,
    required String phone,
    String? faceEmbedding,
    String? photoUrl,
    String? category,
  }) {
    return GuestModel(
      id: 0, // temporary id
      userID: userID,
      fullName: fullName,
      affiliation: affiliation,
      email: email,
      phone: phone,
      faceEmbedding: faceEmbedding,
      photoUrl: photoUrl,
      category: category,
      qrcode: null,
      ticketId: null,
      status: null,
    );
  }

  Map<String, dynamic> toCreateJson() {
    return {
      'userID': userID,
      'fullName': fullName,
      'affiliation': affiliation,
      'email': email,
      'phone': phone,
      'faceEmbedding': faceEmbedding,
      'photoUrl': photoUrl,
      'category': category,
    };
  }

  // Method khusus untuk update request (tanpa category karena bukan field di table guests)
  Map<String, dynamic> toUpdateJson() {
    return {
      'userID': userID,
      'fullName': fullName,
      'affiliation': affiliation,
      'email': email,
      'phone': phone,
      'faceEmbedding': faceEmbedding,
      'photoUrl': photoUrl,
    };
  }
}
