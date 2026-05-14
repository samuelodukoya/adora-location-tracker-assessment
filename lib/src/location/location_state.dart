import 'package:equatable/equatable.dart';

import 'location_sample.dart';

class LocationState extends Equatable {
  const LocationState({
    required this.initialized,
    required this.busy,
    required this.tracking,
    required this.status,
    required this.samples,
  });

  const LocationState.initial()
    : initialized = false,
      busy = false,
      tracking = false,
      status = 'Preparing tracker',
      samples = const [];

  final bool initialized;
  final bool busy;
  final bool tracking;
  final String status;
  final List<LocationSample> samples;

  LocationSample? get lastSample => samples.isEmpty ? null : samples.first;

  LocationState copyWith({
    bool? initialized,
    bool? busy,
    bool? tracking,
    String? status,
    List<LocationSample>? samples,
  }) {
    return LocationState(
      initialized: initialized ?? this.initialized,
      busy: busy ?? this.busy,
      tracking: tracking ?? this.tracking,
      status: status ?? this.status,
      samples: samples ?? this.samples,
    );
  }

  @override
  List<Object?> get props => [initialized, busy, tracking, status, samples];
}
