import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/types.dart';
import '../state/providers.dart';
import 'scanner_status_banner.dart';

/// FR-1 / FR-3: scan results the user can register. Observations from devices
/// not yet in the registry are listed here with a Track button; on Tier C
/// platforms with [ManualPairing], surfaces a manual pairing entry point.
class DiscoveryScreen extends ConsumerStatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  ConsumerState<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends ConsumerState<DiscoveryScreen> {
  final Map<String, ScanObservation> _seen = {};
  StreamSubscription<DateTime>? _tickSub;

  @override
  void initState() {
    super.initState();
    // Injected time (CLAUDE.md invariant): prune via the ticker, not the wall
    // clock, so a device that stops advertising drops off the list.
    _tickSub = ref.read(tickerProvider).listen(_prune);
  }

  @override
  void dispose() {
    unawaited(_tickSub?.cancel());
    super.dispose();
  }

  void _prune(DateTime now) {
    final staleAfter = ref.read(proximityConfigProvider).staleAfter;
    final before = _seen.length;
    _seen.removeWhere((_, o) => now.difference(o.timestamp) >= staleAfter);
    if (_seen.length != before) setState(() {});
  }

  Future<void> _pairAndRegister() async {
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

  @override
  Widget build(BuildContext context) {
    ref.listen(discoveryObservationsProvider, (_, next) {
      next.whenData((obs) => setState(() => _seen[obs.deviceId] = obs));
    });
    final registered =
        ref.watch(deviceStatesProvider).value?.keys.toSet() ?? {};
    final unregistered = _seen.values
        .where((o) => !registered.contains(o.deviceId))
        .toList();
    final manualPairing = ref.watch(manualPairingProvider);
    final canPairManually = manualPairing != null && manualPairing.isSupported;

    return Scaffold(
      appBar: AppBar(title: const Text('Discover')),
      body: Column(
        children: [
          const ScannerStatusBanner(),
          if (canPairManually)
            ListTile(
              key: const Key('discover-manual-pair-button'),
              leading: const Icon(Icons.add_link),
              title: const Text('Pair a device'),
              subtitle: const Text(
                'Automatic discovery is unavailable in this browser. '
                'Tap to pick a device manually.',
              ),
              onTap: _pairAndRegister,
            ),
          Expanded(
            child: ListView(
              children: [
                for (final o in unregistered)
                  ListTile(
                    key: ValueKey('discovered-${o.deviceId}'),
                    leading: const Icon(Icons.bluetooth_searching),
                    title: Text(o.advertisedName ?? o.deviceId),
                    subtitle: Text('${o.rssi.toStringAsFixed(0)} dBm'),
                    trailing: FilledButton(
                      child: const Text('Track'),
                      onPressed: () => ref
                          .read(deviceRegistryProvider)
                          .register(
                            RegisteredDevice(
                              id: o.deviceId,
                              name: o.advertisedName ?? o.deviceId,
                              type: DeviceType.other,
                            ),
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
