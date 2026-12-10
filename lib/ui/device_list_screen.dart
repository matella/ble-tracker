import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/types.dart';
import '../state/providers.dart';
import 'device_detail_sheet.dart';
import 'scanner_status_banner.dart';
import 'settings_screen.dart';

class DeviceListScreen extends ConsumerWidget {
  const DeviceListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final states = ref.watch(deviceStatesProvider).value ?? {};
    final caps = ref.watch(platformCapabilitiesProvider);
    final supported = ref.watch(isBluetoothSupportedProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devices'),
        actions: [
          IconButton(
            key: const Key('open-settings'),
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          const ScannerStatusBanner(),
          if (caps.supportsAutoDiscovery)
            const ListTile(
              key: Key('auto-discover-note'),
              leading: Icon(Icons.radar),
              title: Text('Known devices are re-acquired automatically.'),
            )
          else if (supported)
            ListTile(
              key: const Key('manual-pair-button'),
              leading: const Icon(Icons.add_link),
              title: const Text('Pair a device'),
              subtitle: const Text(
                'This browser only supports manually paired devices.',
              ),
              onTap: () => _pairAndRegister(ref),
            ),
          Expanded(
            child: ListView(
              children: [
                for (final s in states.values)
                  ListTile(
                    key: ValueKey('device-${s.device.id}'),
                    leading: Icon(_iconFor(s.device.type)),
                    title: Text(s.device.name),
                    subtitle: Text(_statusLine(s)),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => DeviceDetailSheet(deviceId: s.device.id),
                    ),
                    trailing: Switch(
                      key: Key('tracking-toggle-${s.device.id}'),
                      value: s.device.trackingEnabled,
                      onChanged: (v) => ref
                          .read(deviceRegistryProvider)
                          .setTracking(s.device.id, v),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pairAndRegister(WidgetRef ref) async {
    final paired = await ref.read(manualPairingProvider)?.pairNewDevice();
    if (paired == null) return;
    final existing = ref.read(deviceStatesProvider).value?[paired.id]?.device;
    if (existing != null) return;
    await ref
        .read(deviceRegistryProvider)
        .register(
          RegisteredDevice(
            id: paired.id,
            name: paired.name ?? paired.id,
            type: DeviceType.other,
          ),
        );
  }

  IconData _iconFor(DeviceType type) => switch (type) {
    DeviceType.headphones => Icons.headphones,
    DeviceType.phone => Icons.smartphone,
    DeviceType.tag => Icons.sell,
    DeviceType.watch => Icons.watch,
    DeviceType.other => Icons.bluetooth,
  };

  String _statusLine(TrackedDeviceState s) => switch (s.visibility) {
    DeviceVisibility.visible =>
      s.estimate == null
          ? 'Visible'
          : '${s.estimate!.meters.toStringAsFixed(1)} m · ${s.estimate!.band.name}',
    DeviceVisibility.notVisible => 'Not visible',
    DeviceVisibility.trackingOff => 'Tracking off',
  };
}
