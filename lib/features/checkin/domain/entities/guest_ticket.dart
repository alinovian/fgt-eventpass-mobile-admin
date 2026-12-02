/// Entity representing a guest ticket for an event
class GuestTicket {
  final int id;
  final int eventId;
  final int guestId;
  final int categoryId;
  final String fullName;
  final String email;
  final String affiliation;
  final String category;
  final String status;
  final String qrCode;
  final String? faceEmbedding;

  const GuestTicket({
    required this.id,
    required this.eventId,
    required this.guestId,
    required this.categoryId,
    required this.fullName,
    required this.email,
    required this.affiliation,
    required this.category,
    required this.status,
    required this.qrCode,
    this.faceEmbedding,
    this.scannedAt,
    this.userId,
    this.phone,
    this.photoUrl,
  });

  final int? userId;
  final String? phone;
  final String? photoUrl;
  final String? scannedAt;

  bool get isCheckedIn => status == 'hadir';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GuestTicket &&
        other.id == id &&
        other.eventId == eventId &&
        other.guestId == guestId &&
        other.categoryId == categoryId &&
        other.fullName == fullName &&
        other.email == email &&
        other.affiliation == affiliation &&
        other.category == category &&
        other.status == status &&
        other.qrCode == qrCode &&
        other.faceEmbedding == faceEmbedding &&
        other.scannedAt == scannedAt &&
        other.userId == userId &&
        other.phone == phone &&
        other.photoUrl == photoUrl;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        eventId.hashCode ^
        guestId.hashCode ^
        categoryId.hashCode ^
        fullName.hashCode ^
        email.hashCode ^
        affiliation.hashCode ^
        category.hashCode ^
        status.hashCode ^
        qrCode.hashCode ^
        faceEmbedding.hashCode ^
        scannedAt.hashCode ^
        userId.hashCode ^
        phone.hashCode ^
        photoUrl.hashCode;
  }
}
