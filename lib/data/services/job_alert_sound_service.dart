import 'package:flutter/services.dart';

/// Plays a native notification alert sound and haptic feedback when a new
/// job offer arrives while the partner has the app open.
class JobAlertSoundService {
  static const MethodChannel _channel = MethodChannel('obcrew.app/job_alert');

  static Future<void> playNewJobAlert() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}

    try {
      await _channel.invokeMethod<bool>('playJobAlert');
      return;
    } catch (_) {}

    try {
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {}
  }

  static Future<void> stop() async {
    try {
      await _channel.invokeMethod<bool>('stopJobAlert');
    } catch (_) {}
  }
}
