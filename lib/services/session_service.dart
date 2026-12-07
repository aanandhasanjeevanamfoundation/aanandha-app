import 'api_service.dart';
import 'auth_service.dart';

/// Adds the live Zoom sessions on the server. Only an admin may (the server
/// checks the phone number against ADMIN_PHONES in its .env).
class SessionService {
  SessionService._();

  static String? get _token => appAuth.token;

  /// Schedules a session. The server creates its Zoom meeting link. Attending
  /// it marks the day in My Progress and the Weekly Routine, like the daily
  /// class.
  static Future<void> add({
    required String title,
    required DateTime startsAt,
    required int minutes,
  }) async {
    await ApiService.postJson(
      '/sessions',
      {
        'title': title,
        'startsAt': startsAt.toUtc().toIso8601String(),
        'minutes': minutes,
        'awardsAttendance': true,
      },
      token: _token,
      // The server waits for Zoom to make the meeting, so allow longer.
      timeout: const Duration(seconds: 20),
    );
  }
}
