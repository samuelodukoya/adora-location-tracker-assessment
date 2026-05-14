import 'dart:convert';

import 'package:background_locator_2/location_dto.dart';
import 'package:geolocator/geolocator.dart';

class LocationSample {
  const LocationSample({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.altitude,
    required this.speed,
    required this.heading,
    required this.recordedAt,
    required this.source,
    this.provider = '',
    this.isMocked = false,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final double altitude;
  final double speed;
  final double heading;
  final DateTime recordedAt;
  final String source;
  final String provider;
  final bool isMocked;

  factory LocationSample.fromBackground(LocationDto dto) {
    return LocationSample(
      latitude: dto.latitude,
      longitude: dto.longitude,
      accuracy: dto.accuracy,
      altitude: dto.altitude,
      speed: dto.speed,
      heading: dto.heading,
      recordedAt: DateTime.now(),
      source: 'background',
      provider: dto.provider,
      isMocked: dto.isMocked,
    );
  }

  factory LocationSample.fromForeground(Position position) {
    return LocationSample(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      altitude: position.altitude,
      speed: position.speed,
      heading: position.heading,
      recordedAt: position.timestamp,
      source: 'foreground',
      provider: 'geolocator',
      isMocked: position.isMocked,
    );
  }

  factory LocationSample.fromJson(Map<String, dynamic> json) {
    return LocationSample(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0,
      altitude: (json['altitude'] as num?)?.toDouble() ?? 0,
      speed: (json['speed'] as num?)?.toDouble() ?? 0,
      heading: (json['heading'] as num?)?.toDouble() ?? 0,
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      source: json['source'] as String? ?? 'unknown',
      provider: json['provider'] as String? ?? '',
      isMocked: json['isMocked'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'accuracy': accuracy,
      'altitude': altitude,
      'speed': speed,
      'heading': heading,
      'recordedAt': recordedAt.toIso8601String(),
      'source': source,
      'provider': provider,
      'isMocked': isMocked,
    };
  }

  String toJsonLine() => jsonEncode(toJson());

  String get coordinateLabel {
    return '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
  }

  String get accuracyLabel => '${accuracy.toStringAsFixed(1)} m';

  String get recordedAtLabel {
    final local = recordedAt.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    final second = local.second.toString().padLeft(2, '0');
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')} $hour:$minute:$second';
  }
}
