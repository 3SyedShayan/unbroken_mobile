import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:unbroken_mobile/services/logging/app_log.dart';

/// Plays the bundled `unbroken_alarm` tone in a continuous native loop on
/// the alarm audio stream while [TaskAlarmScreen] is ringing.
///
/// Swallows platform/missing-plugin exceptions gracefully so unit and widget
/// tests run cleanly without a native host channel.
class AlarmAudioService {
  static AlarmAudioService _instance = AlarmAudioService._();
  AlarmAudioService._();
  factory AlarmAudioService() => _instance;

  @visibleForTesting
  AlarmAudioService.test();

  static AlarmAudioService get ins => _instance;

  @visibleForTesting
  static set ins(AlarmAudioService svc) => _instance = svc;

  static const MethodChannel _channel = MethodChannel(
    'app.unbroken.mobile/alarm_audio',
  );

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  Future<void> startAlarmLoop() async {
    if (_isPlaying) return;
    _isPlaying = true;
    try {
      await _channel.invokeMethod<void>('startAlarmLoop');
    } on MissingPluginException {
      _isPlaying = false;
    } on PlatformException catch (e) {
      _isPlaying = false;
      'Failed to start alarm loop: $e'.appLog(
        tag: 'ALARM_AUDIO',
        level: AppLogLevel.error,
      );
    } catch (e) {
      _isPlaying = false;
      'Unexpected error starting alarm loop: $e'.appLog(
        tag: 'ALARM_AUDIO',
        level: AppLogLevel.error,
      );
    }
  }

  Future<void> stopAlarmLoop({bool force = false}) async {
    if (!_isPlaying && !force) return;
    _isPlaying = false;
    try {
      await _channel.invokeMethod<void>('stopAlarmLoop');
    } on MissingPluginException {
      // Ignored in tests / unsupported platforms.
    } on PlatformException catch (e) {
      'Failed to stop alarm loop: $e'.appLog(
        tag: 'ALARM_AUDIO',
        level: AppLogLevel.error,
      );
    } catch (e) {
      'Unexpected error stopping alarm loop: $e'.appLog(
        tag: 'ALARM_AUDIO',
        level: AppLogLevel.error,
      );
    }
  }
}
