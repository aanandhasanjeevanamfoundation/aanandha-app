import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      await _loadTracking();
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

  /// True while the member has switched step tracking ON. It keeps counting
  /// (also with the app closed) until the member switches it OFF.
  bool tracking = false;

  Future<void> _loadTracking() async {
    final p = await SharedPreferences.getInstance();
    tracking = p.getBool(_trackingKey) ?? false;
    final at = p.getInt(_startKey);
    sessionStart = tracking && at != null
        ? DateTime.fromMillisecondsSinceEpoch(at)
        : null;
    _baseSteps = p.getInt(_baseKey) ?? 0;
  }

  /// When the running walk was started (null when it is stopped).
  DateTime? sessionStart;
  int _baseSteps = 0;

  /// Steps of the walk that is running now.
  int get sessionSteps => sessionStart == null
      ? 0
      : (healthRoutine.steps - _baseSteps).clamp(0, 1 << 30);

  /// Switches tracking ON or OFF. Turning it ON asks for the permission first.
  Future<void> setTracking(bool on) async {
    if (on && !allowed) await start(ask: true);
    if (on && !allowed) return;
    tracking = on;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_trackingKey, on);
    // A fresh starting point: steps taken while OFF are not counted.
    if (_lastTotal != null) {
      await healthRoutine.stepReading(_lastTotal!, count: false);
    }
    if (on) {
      sessionStart = DateTime.now();
      _baseSteps = healthRoutine.steps;
      await p.setInt(_startKey, sessionStart!.millisecondsSinceEpoch);
      await p.setInt(_baseKey, _baseSteps);
    } else {
      sessionStart = null;
      await p.remove(_startKey);
      _lastStep = null;
    }
    notifyListeners();
  }

  static const _trackingKey = 'walk_tracking';
  static const _startKey = 'walk_start';
  static const _baseKey = 'walk_base_steps';
  int? _lastTotal;

  void _onEvent(dynamic event) {
    final map = event as Map<Object?, Object?>;
    final total = map['total'];
    if (total is int) {
      _lastTotal = total;
      healthRoutine.stepReading(total, count: tracking);
    } else if (tracking) {
      healthRoutine.liveStep();
      _lastStep = DateTime.now();
      notifyListeners();
    }
  }
}

final stepService = StepService();
