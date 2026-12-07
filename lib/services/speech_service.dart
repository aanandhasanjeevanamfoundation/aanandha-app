import 'package:flutter/services.dart';

/// Reads text aloud with the phone's own text-to-speech engine
/// (see SpeechChannel.kt). Where there is no engine, speak() returns 0.
class SpeechService {
  SpeechService() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'completed':
          _onComplete?.call();
        case 'cancelled':
          _onCancel?.call();
        case 'error':
          _onError?.call('error');
      }
    });
  }

  static const _channel = MethodChannel('asf/speech');

  void Function()? _onComplete;
  void Function()? _onCancel;
  void Function(String)? _onError;

  void setCompletionHandler(void Function() handler) => _onComplete = handler;
  void setCancelHandler(void Function() handler) => _onCancel = handler;
  void setErrorHandler(void Function(String) handler) => _onError = handler;

  Future<bool> isLanguageAvailable(String tag) async =>
      await _call<bool>('isLanguageAvailable', tag) ?? false;

  Future<void> setLanguage(String tag) => _call<int>('setLanguage', tag);

  Future<void> setSpeechRate(double rate) => _call<int>('setSpeechRate', rate);

  /// Returns 1 when reading started, 0 when it could not.
  Future<int> speak(String text) async => await _call<int>('speak', text) ?? 0;

  Future<void> stop() => _call<int>('stop');

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
