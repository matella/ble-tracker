import 'package:async/async.dart';
import 'package:bluez/bluez.dart';

import '../../domain/types.dart';
import 'bluez_api.dart';

/// Real BlueZ D-Bus calls via package:bluez. Symbol names verified against
/// bluez 0.8.3.
class BlueZApiImpl implements BlueZApi {
  BlueZApiImpl(this._client);

  final BlueZClient _client;

  BlueZAdapter get _adapter => _client.adapters.first;

  @override
  Stream<bool> adapterOn() async* {
    // Emit initial powered state so BlueZScanner knows if the adapter is
    // already off at app startup.
    yield _adapter.powered;
    yield* _adapter.propertiesChanged
        .where((props) => props.contains('Powered'))
        .map((_) => _adapter.powered);
  }

  @override
  Stream<ScanObservation> scanResults() {
    final group = StreamGroup<ScanObservation>();
    final deviceStreams = <String, Stream<ScanObservation>>{};

    void watchRssi(BlueZDevice device) {
      if (deviceStreams.containsKey(device.address)) return;
      final stream = device.propertiesChanged
          .where((props) => props.contains('RSSI') && device.rssi != 0)
          .map((_) => _toObservation(device));
      deviceStreams[device.address] = stream;
      group.add(stream);
    }

    _client.devices.forEach(watchRssi);

    group.add(
      _client.deviceAdded.where((device) {
        // deviceAdded is a broadcast stream: register per-device RSSI tracking
        // immediately so multiple devices update in parallel (not sequentially).
        watchRssi(device);
        // BlueZDevice.rssi defaults to 0 when the RSSI property is absent;
        // skip phantom 0 dBm readings so they don't show up at ~0.006 m.
        return device.rssi != 0;
      }).map(_toObservation),
    );

    // Clean up per-device streams when BlueZ evicts a device so the
    // StreamGroup doesn't retain stale subscriptions over long sessions.
    _client.deviceRemoved.listen((device) {
      final stream = deviceStreams.remove(device.address);
      if (stream != null) {
        group.remove(stream);
      }
    });

    return group.stream;
  }

  ScanObservation _toObservation(BlueZDevice d) => ScanObservation(
    deviceId: d.address,
    rssi: d.rssi.toDouble(),
    txPower: d.txPower == 0 ? null : d.txPower.toDouble(),
    timestamp: DateTime.now(),
    advertisedName: d.name.isEmpty ? null : d.name,
  );

  @override
  Future<void> startDiscovery() async {
    try {
      await _adapter.startDiscovery();
    } on Object catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('accessdenied') ||
          msg.contains('notauthorized') ||
          msg.contains('notpermitted') ||
          msg.contains('permission')) {
        throw BlueZPermissionDenied();
      }
      if (msg.contains('notready') || msg.contains('powered')) {
        throw BlueZAdapterOff();
      }
      rethrow;
    }
  }

  @override
  Future<void> stopDiscovery() => _adapter.stopDiscovery();
}
