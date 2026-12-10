import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/rssi_calibration.dart';
import '../domain/types.dart';
import '../state/providers.dart';

/// FR-17 + FR-5 + OQ-3: name, raw RSSI, smoothed distance, band, last-seen,
/// rename/type/remove management, and per-device 1 m calibration.
class DeviceDetailSheet extends ConsumerStatefulWidget {
  const DeviceDetailSheet({super.key, required this.deviceId});

  final String deviceId;

  @override
  ConsumerState<DeviceDetailSheet> createState() => _DeviceDetailSheetState();
}

class _DeviceDetailSheetState extends ConsumerState<DeviceDetailSheet> {
  RssiCalibrationSession? _session;
  double? _measured;
  bool _implausible = false;
  ProviderSubscription<AsyncValue<ScanObservation>>? _subscription;

  @override
  void dispose() {
    _subscription?.close();
    super.dispose();
  }

  void _startCalibration() {
    _subscription?.close();
    final session = RssiCalibrationSession();
    setState(() {
      _session = session;
      _measured = null;
      _implausible = false;
    });
    // Readings are the device's own observations; timestamps come from the
    // scanner, so the window is measured in scan time, not wall-clock time.
    _subscription = ref.listenManual(discoveryObservationsProvider, (_, next) {
      final obs = next.value;
      if (obs == null || obs.deviceId != widget.deviceId) return;
      session.add(obs.rssi, obs.timestamp);
      final result = session.result;
      if (result == null) {
        // Still measuring: refresh the reading count.
        setState(() {});
        return;
      }
      _subscription?.close();
      _subscription = null;
      setState(() {
        _measured = result;
        _session = null;
      });
    });
  }

  Future<void> _saveCalibration(double value) async {
    if (!RssiCalibrationSession.isPlausibleReference(value)) {
      setState(() {
        _implausible = true;
        _measured = null;
      });
      return;
    }
    await ref
        .read(deviceRegistryProvider)
        .setCalibration(widget.deviceId, value);
    if (mounted) {
      setState(() => _measured = null);
    }
  }

  Future<void> _showRenameDialog(RegisteredDevice device) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initialName: device.name),
    );
    if (newName != null && newName.isNotEmpty) {
      await ref.read(deviceRegistryProvider).rename(device.id, newName);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deviceStatesProvider).value?[widget.deviceId];
    if (state == null) return const SizedBox.shrink();
    final e = state.estimate;
    final rssi = state.rawRssi;
    final visible = state.visibility == DeviceVisibility.visible;
    final calibrated = state.device.calibratedRssiAt1m;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    state.device.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  key: const Key('rename-device-button'),
                  icon: const Icon(Icons.edit),
                  tooltip: 'Rename',
                  onPressed: () => _showRenameDialog(state.device),
                ),
                IconButton(
                  key: const Key('remove-device-button'),
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Remove',
                  onPressed: () async {
                    await ref
                        .read(deviceRegistryProvider)
                        .remove(widget.deviceId);
                    if (context.mounted) Navigator.of(context).pop();
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Raw RSSI: ${rssi?.toStringAsFixed(0) ?? '—'} dBm'),
            Text(
              e == null
                  ? 'Distance: —'
                  : 'Distance: ${e.meters.toStringAsFixed(1)} m (${e.band.name})',
            ),
            Text('Last seen: ${formatLastSeen(state.lastSeen)}'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final type in DeviceType.values)
                  ChoiceChip(
                    key: Key('device-type-${type.name}'),
                    label: Text(type.name),
                    selected: state.device.type == type,
                    onSelected: (_) => ref
                        .read(deviceRegistryProvider)
                        .register(state.device.copyWith(type: type)),
                  ),
              ],
            ),
            const Divider(height: 32),
            Text(
              calibrated == null
                  ? 'Calibration: none (uses advertised TxPower)'
                  : 'Calibrated: ${calibrated.toStringAsFixed(0)} dBm at 1 m',
            ),
            const SizedBox(height: 8),
            if (_session != null)
              Text(
                'Measuring… stand 1 m away (${_session!.sampleCount} readings)',
              )
            else if (_measured != null)
              Text('Measured ${_measured!.toStringAsFixed(0)} dBm at 1 m')
            else if (_implausible)
              const Text(
                'That reading looks wrong — stand 1 m away and try again.',
              ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (_measured != null)
                  FilledButton(
                    key: const Key('save-calibration'),
                    onPressed: () => _saveCalibration(_measured!),
                    child: const Text('Save'),
                  )
                else
                  FilledButton.tonal(
                    key: const Key('calibrate-button'),
                    onPressed: visible && _session == null
                        ? _startCalibration
                        : null,
                    child: const Text('Calibrate at 1 m'),
                  ),
                if (calibrated != null)
                  OutlinedButton(
                    key: const Key('reset-calibration'),
                    onPressed: () => ref
                        .read(deviceRegistryProvider)
                        .setCalibration(widget.deviceId, null),
                    child: const Text('Reset'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename device'),
      content: TextField(
        key: const Key('rename-device-field'),
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Device name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('rename-device-save'),
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Local time as `yyyy-MM-dd HH:mm:ss`, or `never`. Absolute on purpose: a
/// relative "5 s ago" would need a current time, and time is injected here.
@visibleForTesting
String formatLastSeen(DateTime? time) {
  if (time == null) return 'never';
  final t = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} '
      '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
}
