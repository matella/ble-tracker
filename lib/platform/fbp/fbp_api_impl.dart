import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../domain/types.dart';
import 'fbp_api.dart';

/// Real flutter_blue_plus calls. Re-verify these names if the plugin major
/// bumps.
class FbpApiImpl implements FbpApi {
  @override
  Stream<FbpAdapterState> adapterState() => FlutterBluePlus.adapterState
      .where(
        (s) =>
            s == BluetoothAdapterState.on ||
            s == BluetoothAdapterState.off ||
            s == BluetoothAdapterState.unavailable ||
            s == BluetoothAdapterState.unauthorized,
      )
      .map(
        (s) => switch (s) {
          BluetoothAdapterState.on => FbpAdapterState.on,
          BluetoothAdapterState.unauthorized => FbpAdapterState.unauthorized,
          _ => FbpAdapterState.off,
        },
      );

  @override
  Stream<ScanObservation> scanResults() => FlutterBluePlus.onScanResults.expand(
    (results) => results.map(
      (r) => ScanObservation(
        deviceId: r.device.remoteId.str,
        rssi: r.rssi.toDouble(),
        txPower: r.advertisementData.txPowerLevel?.toDouble(),
        // Use the plugin's per-advertisement timestamp rather than
        // DateTime.now() so stale cached results can never masquerade as
        // fresh sightings (FR-12).
        timestamp: r.timeStamp,
        advertisedName: r.advertisementData.advName.isEmpty
            ? null
            : r.advertisementData.advName,
      ),
    ),
  );

  /// Maps missing/revoked BLE permissions (NFR-6) to [FbpPermissionDenied]
  /// and adapter-off errors to [FbpAdapterOff].
  @override
  Future<void> startScan({
    required bool lowLatency,
    List<String> remoteIds = const [],
  }) async {
    try {
      await FlutterBluePlus.startScan(
        withRemoteIds: remoteIds,
        continuousUpdates: true,
        // NFR-4: drop redundant duplicate packets on balanced (list/discovery)
        // screens to save battery across Android and iOS.
        continuousDivisor: lowLatency ? 1 : 3,
        // Emit each advertisement once instead of re-emitting the entire
        // accumulated device list on every packet (preserves FR-12 staleness
        // and prevents feeding duplicate stale samples into the Kalman filter).
        oneByOne: true,
        androidScanMode: lowLatency
            ? AndroidScanMode.lowLatency
            : AndroidScanMode.balanced,
        // Android 12+ (minSdk 31) declares BLUETOOTH_SCAN with
        // neverForLocation, so GPS / Location Services are not required.
        androidCheckLocationServices: false,
      );
    } on FlutterBluePlusException catch (e) {
      if (_mentionsPermission(e.description)) throw FbpPermissionDenied();
      if (_mentionsAdapterOff(e.description)) throw FbpAdapterOff();
      rethrow;
    } on PlatformException catch (e) {
      if (_mentionsPermission(e.code) || _mentionsPermission(e.message)) {
        throw FbpPermissionDenied();
      }
      if (_mentionsAdapterOff(e.code) || _mentionsAdapterOff(e.message)) {
        throw FbpAdapterOff();
      }
      rethrow;
    }
  }

  bool _mentionsPermission(String? text) {
    final lower = text?.toLowerCase();
    if (lower == null) return false;
    return lower.contains('permission') || lower.contains('unauthorized');
  }

  bool _mentionsAdapterOff(String? text) {
    final lower = text?.toLowerCase();
    if (lower == null) return false;
    return lower.contains('turned on') ||
        lower.contains('turned off') ||
        lower.contains('bluetooth is off') ||
        lower.contains('adapter');
  }

  @override
  Future<void> stopScan() => FlutterBluePlus.stopScan();
}
