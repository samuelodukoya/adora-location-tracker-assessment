import 'package:flutter_test/flutter_test.dart';

import 'package:adora_location_tracker/src/location/location_sample.dart';

void main() {
  test('LocationSample serializes and formats coordinates', () {
    final sample = LocationSample(
      latitude: 6.5243793,
      longitude: 3.3792057,
      accuracy: 8.4,
      altitude: 21,
      speed: 0,
      heading: 0,
      recordedAt: DateTime.parse('2026-05-14T12:00:00Z'),
      source: 'foreground',
      provider: 'geolocator',
    );

    final restored = LocationSample.fromJson(sample.toJson());

    expect(restored.coordinateLabel, '6.524379, 3.379206');
    expect(restored.accuracyLabel, '8.4 m');
    expect(restored.source, 'foreground');
  });
}
