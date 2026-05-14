import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../location/location_cubit.dart';
import '../location/location_sample.dart';
import '../location/location_state.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocationCubit, LocationState>(
      builder: (context, state) {
        final cubit = context.read<LocationCubit>();
        return Scaffold(
          appBar: AppBar(
            title: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.location_on_rounded),
                SizedBox(width: 8),
                Text('Adora Tracker'),
              ],
            ),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: cubit.captureForegroundLocation,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _StatusPanel(state: state),
                  const SizedBox(height: 12),
                  _LastLocationPanel(sample: state.lastSample),
                  const SizedBox(height: 12),
                  _ControlsPanel(
                    state: state,
                    onStart: cubit.startTracking,
                    onStop: cubit.stopTracking,
                    onCapture: cubit.captureForegroundLocation,
                    onClear: cubit.clearLog,
                  ),
                  const SizedBox(height: 12),
                  _LogPanel(samples: state.samples),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.state});

  final LocationState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = state.tracking ? Colors.green : theme.colorScheme.primary;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                state.tracking ? Icons.gps_fixed : Icons.gps_not_fixed,
                color: color,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    state.tracking
                        ? 'Background tracking enabled'
                        : 'Tracking disabled',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(state.status, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            if (state.busy)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
          ],
        ),
      ),
    );
  }
}

class _LastLocationPanel extends StatelessWidget {
  const _LastLocationPanel({required this.sample});

  final LocationSample? sample;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current / last known location',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (sample == null)
              const Text('No location has been recorded yet.')
            else ...[
              SelectableText(
                sample!.coordinateLabel,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _InfoRow(label: 'Accuracy', value: sample!.accuracyLabel),
              _InfoRow(label: 'Source', value: sample!.source),
              _InfoRow(
                label: 'Provider',
                value: sample!.provider.isEmpty ? 'unknown' : sample!.provider,
              ),
              _InfoRow(label: 'Mocked', value: sample!.isMocked ? 'yes' : 'no'),
              _InfoRow(label: 'Recorded', value: sample!.recordedAtLabel),
            ],
          ],
        ),
      ),
    );
  }
}

class _ControlsPanel extends StatelessWidget {
  const _ControlsPanel({
    required this.state,
    required this.onStart,
    required this.onStop,
    required this.onCapture,
    required this.onClear,
  });

  final LocationState state;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final Future<void> Function() onCapture;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final controlsEnabled = state.initialized && !state.busy;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable background tracking'),
              subtitle: const Text(
                'Uses a foreground service notification on Android.',
              ),
              value: state.tracking,
              onChanged: controlsEnabled
                  ? (enabled) {
                      if (enabled) {
                        onStart();
                      } else {
                        onStop();
                      }
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: controlsEnabled ? onCapture : null,
              icon: const Icon(Icons.my_location),
              label: const Text('Capture foreground location'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: controlsEnabled ? onClear : null,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear location log'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogPanel extends StatelessWidget {
  const _LogPanel({required this.samples});

  final List<LocationSample> samples;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recorded updates',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            if (samples.isEmpty)
              const Text(
                'Location updates will appear here every tracking interval.',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: samples.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final sample = samples[index];
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: theme.colorScheme.primary,
                          width: 3,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(
                            sample.coordinateLabel,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${sample.source} - ${sample.accuracyLabel} - ${sample.recordedAtLabel}',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
