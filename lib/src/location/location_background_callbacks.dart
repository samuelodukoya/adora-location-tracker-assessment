import 'dart:ui';

import 'package:background_locator_2/background_locator.dart';
import 'package:background_locator_2/location_dto.dart';

import 'location_log_store.dart';
import 'location_sample.dart';

@pragma('vm:entry-point')
class LocationBackgroundCallbacks {
  static const isolateName = 'adora_location_tracker_port';
  static String? _logPath;

  @pragma('vm:entry-point')
  static Future<void> initCallback(Map<dynamic, dynamic> params) async {
    _logPath = params['logPath'] as String?;
  }

  @pragma('vm:entry-point')
  static Future<void> disposeCallback() async {
    _send(null);
  }

  @pragma('vm:entry-point')
  static Future<void> callback(LocationDto location) async {
    final sample = LocationSample.fromBackground(location);
    final path = _logPath;

    if (path != null && path.isNotEmpty) {
      await LocationLogStore.appendToPath(path, sample);
    }

    await _updateNotification(sample);
    _send(sample.toJson());
  }

  @pragma('vm:entry-point')
  static Future<void> notificationCallback() async {}

  static Future<void> _updateNotification(LocationSample sample) async {
    try {
      await BackgroundLocator.updateNotificationText(
        title: 'Adora tracking is active',
        msg: sample.coordinateLabel,
        bigMsg:
            'Last update ${sample.recordedAtLabel} - accuracy ${sample.accuracyLabel}',
      );
    } catch (_) {}
  }

  static void _send(Map<String, dynamic>? payload) {
    final send = IsolateNameServer.lookupPortByName(isolateName);
    send?.send(payload);
  }
}
