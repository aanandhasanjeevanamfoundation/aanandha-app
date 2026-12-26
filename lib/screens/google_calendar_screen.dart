import 'package:flutter/material.dart' hide Text;
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/google_calendar_service.dart';
import '../widgets/ui.dart';

/// Once, when a logged in member first opens the app: opens Google's own
/// permission screen to connect their calendar.
Future<void> offerGoogleCalendar(BuildContext context) async {
  if (appAuth.token == null) return;
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('calendarOffered') ?? false) return;
  if (!context.mounted) return;
  await prefs.setBool('calendarOffered', true);
  var message = 'Google Calendar connected';
  try {
    await GoogleCalendarService.month(DateTime.now(), ask: true);
  } on ApiException catch (e) {
    message = e.message;
  }
  if (context.mounted) showSnack(context, message);
}
