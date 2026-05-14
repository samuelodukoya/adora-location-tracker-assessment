import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:background_locator_2/background_locator.dart';
import 'package:background_locator_2/settings/android_settings.dart';
import 'package:background_locator_2/settings/ios_settings.dart';
import 'package:background_locator_2/settings/locator_settings.dart' as locator;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:permission_handler/permission_handler.dart' as permissions;
import 'package:shared_preferences/shared_preferences.dart';

import 'location_background_callbacks.dart';
import 'location_log_store.dart';
import 'location_sample.dart';
import 'location_state.dart';

class LocationCubit extends Cubit<LocationState> {
  LocationCubit({LocationLogStore? logStore})
    : _logStore = logStore ?? LocationLogStore(),
      super(const LocationState.initial());

  static const _trackingPreferenceKey = 'trackingEnabled';

  final LocationLogStore _logStore;
  final ReceivePort _receivePort = ReceivePort();

  String? _logPath;
  Future<void>? _initializeFuture;
  StreamSubscription<dynamic>? _portSubscription;

  Future<void> initialize() async {
    if (state.initialized) {
      return;
    }

    final pendingInitialization = _initializeFuture;
    if (pendingInitialization != null) {
      return pendingInitialization;
    }

    final initialization = _initialize();
    _initializeFuture = initialization;
    try {
      await initialization;
    } finally {
      if (!state.initialized) {
        _initializeFuture = null;
      }
    }
  }

  Future<void> _initialize() async {
    _bindReceivePort();
    _logPath = await _logStore.resolvePath();
    await BackgroundLocator.initialize();
    final tracking = await BackgroundLocator.isServiceRunning();
    final samples = await _logStore.readRecent();

    final preferences = await SharedPreferences.getInstance();
    final desiredTracking =
        preferences.getBool(_trackingPreferenceKey) ?? false;
    final status = tracking
        ? 'Tracking is running'
        : desiredTracking
        ? 'Tracking was enabled previously. Start it again after permissions are available.'
        : 'Tracking is off';

    _safeEmit(
      state.copyWith(
        initialized: true,
        tracking: tracking,
        status: status,
        samples: samples,
      ),
    );
  }

  Future<void> startTracking() async {
    await _runBusy(() async {
      await initialize();
      final permissionReady = await _ensureBackgroundPermissions();
      if (!permissionReady) {
        _safeEmit(
          state.copyWith(
            status:
                'Allow always-on location access before enabling background tracking',
          ),
        );
        return;
      }

      await BackgroundLocator.unRegisterLocationUpdate();
      await BackgroundLocator.registerLocationUpdate(
        LocationBackgroundCallbacks.callback,
        initCallback: LocationBackgroundCallbacks.initCallback,
        initDataCallback: {
          'logPath': _logPath,
          'countInit': state.samples.length,
        },
        disposeCallback: LocationBackgroundCallbacks.disposeCallback,
        autoStop: false,
        iosSettings: const IOSSettings(
          accuracy: locator.LocationAccuracy.NAVIGATION,
          distanceFilter: 0,
          showsBackgroundLocationIndicator: true,
          stopWithTerminate: false,
        ),
        androidSettings: AndroidSettings(
          accuracy: locator.LocationAccuracy.NAVIGATION,
          interval: 10,
          distanceFilter: 0,
          wakeLockTime: 60,
          client: LocationClient.google,
          androidNotificationSettings: AndroidNotificationSettings(
            notificationChannelName: 'Adora Location Tracking',
            notificationTitle: 'Adora tracking is active',
            notificationMsg: 'Waiting for the next location update',
            notificationBigMsg:
                'Adora is recording location updates in foreground, background, and terminated test states.',
            notificationIconColor: Colors.blue,
            notificationTapCallback:
                LocationBackgroundCallbacks.notificationCallback,
          ),
        ),
      );

      final tracking = await BackgroundLocator.isServiceRunning();
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_trackingPreferenceKey, tracking);
      _safeEmit(
        state.copyWith(
          tracking: tracking,
          status: tracking ? 'Tracking started' : 'Tracking did not start',
        ),
      );
    });
  }

  Future<void> stopTracking() async {
    await _runBusy(() async {
      await initialize();
      await BackgroundLocator.unRegisterLocationUpdate();
      final tracking = await BackgroundLocator.isServiceRunning();
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_trackingPreferenceKey, false);
      _safeEmit(state.copyWith(tracking: tracking, status: 'Tracking stopped'));
    });
  }

  Future<void> captureForegroundLocation() async {
    await _runBusy(() async {
      await initialize();
      final permissionReady = await _ensureForegroundPermission();
      if (!permissionReady) {
        _safeEmit(
          state.copyWith(
            status: 'Location permission is needed to capture foreground fixes',
          ),
        );
        return;
      }

      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _safeEmit(
          state.copyWith(
            status: 'Location services are disabled on this device',
          ),
        );
        return;
      }

      final position = await geo.Geolocator.getCurrentPosition(
        locationSettings: const geo.LocationSettings(
          accuracy: geo.LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final sample = LocationSample.fromForeground(position);
      await _logStore.append(sample);
      final samples = await _logStore.readRecent();
      _safeEmit(
        state.copyWith(
          samples: samples,
          status: 'Foreground location captured',
        ),
      );
    });
  }

  Future<void> clearLog() async {
    await _runBusy(() async {
      await initialize();
      await _logStore.clear();
      _safeEmit(
        state.copyWith(samples: const [], status: 'Location log cleared'),
      );
    });
  }

  Future<void> _runBusy(Future<void> Function() work) async {
    if (state.busy) {
      return;
    }
    _safeEmit(state.copyWith(busy: true));
    try {
      await work();
    } catch (error) {
      _safeEmit(state.copyWith(status: error.toString()));
    } finally {
      _safeEmit(state.copyWith(busy: false));
    }
  }

  Future<bool> _ensureForegroundPermission() async {
    var whenInUse = await permissions.Permission.locationWhenInUse.status;

    if (whenInUse.isPermanentlyDenied || whenInUse.isRestricted) {
      await permissions.openAppSettings();
      return false;
    }

    if (!whenInUse.isGranted) {
      whenInUse = await permissions.Permission.locationWhenInUse.request();
    }

    if (whenInUse.isPermanentlyDenied || whenInUse.isRestricted) {
      await permissions.openAppSettings();
      return false;
    }

    return whenInUse.isGranted;
  }

  Future<bool> _ensureBackgroundPermissions() async {
    await permissions.Permission.notification.request();

    final foregroundReady = await _ensureForegroundPermission();
    if (!foregroundReady) {
      return false;
    }

    var always = await permissions.Permission.locationAlways.status;
    if (!always.isGranted) {
      always = await permissions.Permission.locationAlways.request();
    }

    if (always.isPermanentlyDenied) {
      await permissions.openAppSettings();
      return false;
    }

    return always.isGranted;
  }

  void _bindReceivePort() {
    IsolateNameServer.removePortNameMapping(
      LocationBackgroundCallbacks.isolateName,
    );
    IsolateNameServer.registerPortWithName(
      _receivePort.sendPort,
      LocationBackgroundCallbacks.isolateName,
    );

    _portSubscription = _receivePort.listen((payload) async {
      final samples = payload is Map
          ? [
              LocationSample.fromJson(Map<String, dynamic>.from(payload)),
              ...state.samples,
            ]
          : await _logStore.readRecent();

      final tracking = await BackgroundLocator.isServiceRunning();
      _safeEmit(
        state.copyWith(
          samples: samples,
          tracking: tracking,
          status: tracking ? 'Tracking is running' : 'Tracking is off',
        ),
      );
    });
  }

  void _safeEmit(LocationState nextState) {
    if (!isClosed) {
      emit(nextState);
    }
  }

  @override
  Future<void> close() async {
    await _portSubscription?.cancel();
    IsolateNameServer.removePortNameMapping(
      LocationBackgroundCallbacks.isolateName,
    );
    _receivePort.close();
    return super.close();
  }
}
