import '../../domain/entities/scan_result.dart';
import 'attendance_log_model.dart';
import 'guest_ticket_model.dart';

/// Model for check-in scan results from backend API
class ScanResultModel extends ScanResult {
  const ScanResultModel({
    required super.success,
    required super.message,
    super.guest,
    super.attendanceLog,
  });

  factory ScanResultModel.fromJson(Map<String, dynamic> json) {
    try {
      final data = json['data'];
      final status = json['status'];

      // Parse message with support for 'messages' object
      var message = json['message'];
      if (message == null || message.toString().isEmpty) {
        final messages = json['messages'];
        if (messages is Map) {
          // Handle {"messages": {"error": "..."}}
          message = messages['error'] ?? messages['success'];
        } else if (messages is String) {
          // Handle {"messages": "..."}
          message = messages;
        }
      }
      message = message?.toString() ?? '';

      // Check if response is successful
      final isSuccess = status == 200 || status == '200';

      // If no data or empty data, return early with message
      if (data == null || (data is Map && data.isEmpty)) {
        return ScanResultModel(success: isSuccess, message: message);
      }

      // Handle both possible structures from backend
      Map<String, dynamic>? guestData;
      Map<String, dynamic>? categoryData;
      Map<String, dynamic>? attendanceData;

      // Check if data has 'guest' key (normal structure)
      if (data is Map<String, dynamic> && data.containsKey('guest')) {
        guestData = data['guest'] as Map<String, dynamic>?;
        categoryData = data['category'] as Map<String, dynamic>?;
        attendanceData = data['attendanceLog'] as Map<String, dynamic>?;
      }
      // Check if data itself is the guest data (error structure)
      else if (data is Map<String, dynamic> && data.containsKey('fullName')) {
        guestData = data;
        categoryData = null;
        attendanceData = null;
      }

      // If no valid guest data found, return early
      if (guestData == null) {
        return ScanResultModel(success: isSuccess, message: message);
      }

      return ScanResultModel(
        success: isSuccess,
        message: message,
        guest: GuestTicketModel.fromJson({
          'id': int.tryParse(guestData['id'].toString()) ?? 0,
          'eventID': int.tryParse(guestData['eventID'].toString()) ?? 0,
          'guestID': int.tryParse(guestData['guestID'].toString()) ?? 0,
          'categoryID': int.tryParse(guestData['categoryID'].toString()) ?? 0,
          'fullName': guestData['fullName']?.toString() ?? '',
          'email': guestData['email']?.toString() ?? '',
          'affiliation': guestData['affiliation']?.toString() ?? '',
          'category':
              categoryData?['categoryName'] ?? guestData['category'] ?? '',
          'status': 'hadir',
          'qrCode':
              guestData['qrcode']?.toString() ??
              guestData['qrCode']?.toString() ??
              '',
        }),
        attendanceLog: attendanceData != null
            ? AttendanceLogModel.fromJson(attendanceData)
            : null,
      );
    } catch (e) {
      // If parsing fails, return error result
      return ScanResultModel(
        success: false,
        message: json['message'] ?? 'Error parsing response: ${e.toString()}',
      );
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'status': success ? 200 : 400,
      'message': message,
      'data': {
        if (guest != null) 'guest': (guest as GuestTicketModel).toJson(),
        if (attendanceLog != null)
          'attendanceLog': (attendanceLog as AttendanceLogModel).toJson(),
      },
    };
  }
}
