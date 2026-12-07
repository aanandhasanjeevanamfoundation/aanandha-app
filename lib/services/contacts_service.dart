import 'package:flutter/services.dart';

/// The phone numbers saved on the phone (see ContactsChannel.kt). Throws a
/// PlatformException with code 'denied' when the member does not allow it.
class ContactsService {
  static const _channel = MethodChannel('asf/contacts');

  static Future<List<String>> numbers() async =>
      await _channel.invokeListMethod<String>('numbers') ?? [];
}
