import '../../domain/entities/guest_ticket.dart';

/// Model for guest ticket data with serialization
class GuestTicketModel extends GuestTicket {
  const GuestTicketModel({
    required super.id,
    required super.eventId,
    required super.guestId,
    required super.categoryId,
    required super.fullName,
    required super.email,
    required super.affiliation,
    required super.category,
    required super.status,
    required super.qrCode,
    super.faceEmbedding,
    super.scannedAt,
    super.userId,
    super.phone,
    super.photoUrl,
  });

  factory GuestTicketModel.fromJson(Map<String, dynamic> json) {
    return GuestTicketModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      eventId: int.tryParse(json['eventID'].toString()) ?? 0,
      guestId: int.tryParse(json['guestID'].toString()) ?? 0,
      categoryId: int.tryParse(json['categoryID'].toString()) ?? 0,
      fullName: json['fullName']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      affiliation: json['affiliation']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      status: json['status']?.toString() ?? 'belum hadir',
      qrCode: json['qrCode']?.toString() ?? json['qrcode']?.toString() ?? '',
      faceEmbedding: json['faceEmbedding'],
      scannedAt: json['scannedAt']?.toString(),
      userId: int.tryParse(json['userID'].toString()),
      phone: json['phone']?.toString(),
      photoUrl: json['photoUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventID': eventId,
      'guestID': guestId,
      'categoryID': categoryId,
      'fullName': fullName,
      'email': email,
      'affiliation': affiliation,
      'category': category,
      'status': status,
      'qrCode': qrCode,
      'faceEmbedding':
          faceEmbedding, // not saved to tickets table, but model has it
      'scannedAt': scannedAt,
      'userID': userId,
      'phone': phone,
      'photoUrl': photoUrl,
    };
  }
}
