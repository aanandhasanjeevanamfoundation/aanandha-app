import 'package:flutter/material.dart' hide Text;

import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/google_calendar_service.dart';
import '../widgets/ui.dart';

/// When a logged in member opens the app and their calendar is not connected
/// yet: opens Google's own permission screen.
Future<void> offerGoogleCalendar(BuildContext context) async {
  if (appAuth.token == null) return;
  var message = 'Google Calendar connected';
  try {
    // Already allowed: nothing to show.
    if (await GoogleCalendarService.month(DateTime.now()) != null) return;
    await GoogleCalendarService.month(DateTime.now(), ask: true);
  } on ApiException catch (e) {
    message = e.message;
  }
  if (context.mounted) showSnack(context, message);
}
