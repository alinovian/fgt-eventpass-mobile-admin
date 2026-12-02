/// API configuration constants for all backend endpoints
/// Centralized management of API URLs and headers
class ApiConstants {
  // Base URL configuration
  static const String baseUrl = 'https://alinovian.alwaysdata.net/api';
  // static const String baseUrl = '/api';

  // ============================================================================
  // AUTH ENDPOINTS (Public - No Token Required)
  // ============================================================================
  static const String loginEndpoint = '/auth/login';
  static const String registerEndpoint = '/auth/register';

  // ============================================================================
  // USER PROFILE ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String profileEndpoint = '/user/profile';
  static const String updateProfileEndpoint = '/user/profile';
  static const String changePasswordEndpoint = '/user/password';
  static const String updateSettingsEndpoint = '/user/settings';

  // ============================================================================
  // MASTER DATA ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String categoriesEndpoint = '/categories';

  // ============================================================================
  // EVENT MANAGEMENT ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String eventsEndpoint = '/events';
  // Dynamic endpoints with ID parameters
  static String eventDetailEndpoint(int id) => '/events/$id';
  static String eventAttendanceEndpoint(int id) => '/events/$id/attendance';
  static String eventParticipantsEndpoint(int id) => '/events/$id/participants';

  // ============================================================================
  // GUEST MANAGEMENT ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String guestsEndpoint = '/guests';
  // Dynamic endpoints with ID parameters
  static String guestDetailEndpoint(int id) => '/guests/$id';

  // ============================================================================
  // TICKET TRANSACTION ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String ticketsEndpoint = '/tickets';
  static const String updateTicketCategoryEndpoint = '/tickets/category';

  // ============================================================================
  // SCANNER & CHECK-IN ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String scannerScanEndpoint = '/scanner/scan';
  static const String scannerManualEndpoint = '/scanner/manual';
  static const String scannerFaceEndpoint = '/scanner/face';
  static String scannerSearchEndpoint(int eventId) =>
      '/scanner/search/$eventId';

  // ============================================================================
  // REPORTS & LOGS ENDPOINTS (Protected - Token Required)
  // ============================================================================
  static const String reportsEndpoint = '/reports';
  static String reportDetailEndpoint(int id) => '/reports/$id';
  static String reportLogsEndpoint(int id) => '/reports/$id/logs';

  // ============================================================================
  // HEADERS & CONFIGURATION
  // ============================================================================
  static const Map<String, String> defaultHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'ngrok-skip-browser-warning': 'true',
  };

  // Request timeout
  static const Duration requestTimeout = Duration(seconds: 30);
}
