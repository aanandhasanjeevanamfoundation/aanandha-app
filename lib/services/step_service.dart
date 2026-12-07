import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'health_routine.dart';

/// Listens to the phone's step sensor (see StepChannel.kt) and hands the steps
/// to the health routine. Android only.
class StepService extends ChangeNotifier {
  static const _channel = MethodChannel('asf/steps');
  static const _events = EventChannel('asf/steps/events');

  StreamSubscription<dynamic>? _steps;
  DateTime? _lastStep;
  var _starting = false;

  /// False when the phone has no step sensor (or is not Android).
  bool available = true;

  /// True once the member allowed "physical activity".
  bool allowed = false;

  /// True while steps are being taken.
  bool get movingNow {
    final last = _lastStep;
    return last != null && DateTime.now().difference(last).inSeconds < 6;
  }

  /// Starts counting when it is allowed. With [ask] the phone asks the member
  /// for the permission first.
  Future<void> start({bool ask = false}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      available = false;
      return;
    }
    if (_starting) return;
    _starting = true;
    try {
      available = await _channel.invokeMethod<bool>('available') ?? false;
      if (available) {
        allowed =
            await _channel.invokeMethod<bool>(ask ? 'ask' : 'allowed') ?? false;
      }
      if (allowed) {
        _steps ??= _events.receiveBroadcastStream().listen(
          _onEvent,
          onError: (Object _) {},
        );
      }
    } on PlatformException {
      // Asked twice at once: the first question is still open.
    } on MissingPluginException {
      available = false;
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  void _onEvent(dynamic event) {
    final map = event as Map<Object?, Object?>;
    final total = map['total'];
    if (total is int) {
      healthRoutine.stepReading(total);
    } else {
      _lastStep = DateTime.now();
      notifyListeners();
    }
  }
}

final stepService = StepService();
