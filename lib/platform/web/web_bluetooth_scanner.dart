import 'dart:async';

import '../../domain/interfaces.dart';
import '../../domain/manual_pairing.dart';
import '../../domain/permission_recoverable.dart';
import '../../domain/scanner_state_machine.dart';
import '../../domain/types.dart';
import 'web_bluetooth_api.dart';

/// Tier C: no advertisement scanning. Polls RSSI of manually-paired devices
/// on each injected tick (>= 1 Hz in production wiring, FR-18).
class WebBluetoothScanner
    implements BleScanner, ManualPairing, PermissionRecoverable {
  WebBluetoothScanner({
    required WebBluetoothApi api,
    required Stream<DateTime> pollTicks,
  }) : _api = api {
    _tickSub = pollTicks.listen(_onTick, onError: _ignoreError);
  }

  final WebBluetoothApi _api;
  final _machine = ScannerStateMachine();
  final _observations = StreamController<ScanObservation>.broadcast();
  final _statuses = StreamController<ScannerStatus>.broadcast();
  late final StreamSubscription<DateTime> _tickSub;
  DateTime? _timestampOverride;
  bool _disposed = false;

  void _ignoreError(Object error, StackTrace stackTrace) {}

  void _apply(ScannerEvent event) {
    final status = _machine.apply(event);
    if (!_disposed) {
      _statuses.add(status);
    }
  }

  /// Test-only injection: forces the timestamp of the next batch of polled
  /// observations instead of using the tick time. Production wiring always
  /// passes the tick time.
  void overrideNextTimestamp(DateTime t) => _timestampOverride = t;

  void onAdapterChanged(bool on) {
    if (!on && _machine.status == ScannerStatus.scanning) {
      _apply(ScannerEvent.adapterOff);
    } else if (on && _machine.status == ScannerStatus.unavailable) {
      _apply(ScannerEvent.adapterOn);
    }
  }

  /// Called by the permission plumbing when BLE permission is revoked
  /// mid-session (NFR-6).
  void onPermissionRevoked() {
    if (_machine.status != ScannerStatus.unauthorized) {
      _apply(ScannerEvent.permissionRevoked);
    }
  }

  @override
  bool get isSupported => _api.isSupported;

  /// Tier C manual-discovery entry point (FR-3): invokes the browser's
  /// device chooser. Must be called from a user gesture.
  @override
  Future<PairedDevice?> pairNewDevice() async {
    if (!_api.isSupported) return null;
    final id = await _api.requestDevice();
    if (id == null) return null;
    final name = await _api.deviceName(id);
    return PairedDevice(id: id, name: name);
  }

  @override
  Future<void> retryPermission(ScanProfile profile) async {
    if (!_api.isSupported) return;
    if (_machine.status != ScannerStatus.unauthorized) return;
    _apply(ScannerEvent.permissionGranted);
    _apply(ScannerEvent.start);
  }

  Future<void> _onTick(DateTime now) async {
    if (_disposed || _machine.status != ScannerStatus.scanning) return;
    for (final id in _api.pairedDeviceIds) {
      double? rssi;
      String? name;
      try {
        rssi = await _api.readRssi(id);
        if (_disposed || _machine.status != ScannerStatus.scanning) return;
        if (rssi == null) continue;
        name = await _api.deviceName(id);
      } on Object catch (_) {
        // Spec §5.1: observe() never errors.
        continue;
      }
      if (_disposed || _machine.status != ScannerStatus.scanning) return;
      _observations.add(
        ScanObservation(
          deviceId: id,
          rssi: rssi,
          timestamp: _timestampOverride ?? now,
          advertisedName: name,
        ),
      );
    }
    _timestampOverride = null;
  }

  @override
  Stream<ScanObservation> observe() => _observations.stream;

  @override
  Stream<ScannerStatus> status() {
    late final StreamController<ScannerStatus> out;
    StreamSubscription<ScannerStatus>? sub;
    out = StreamController<ScannerStatus>(
      sync: true,
      onListen: () {
        final initial = _machine.status;
        var forwarded = false;
        if (_disposed) {
          scheduleMicrotask(() {
            if (!out.isClosed) {
              out.add(initial);
              unawaited(out.close());
            }
          });
          return;
        }
        sub = _statuses.stream.listen((s) {
          forwarded = true;
          out.add(s);
        }, onDone: out.close);
        scheduleMicrotask(() {
          if (!forwarded && !out.isClosed) {
            out.add(initial);
          }
        });
      },
      onCancel: () async {
        await sub?.cancel();
        await out.close();
      },
    );
    return out.stream;
  }

  @override
  Future<void> start(ScanProfile profile) async {
    if (!_api.isSupported) {
      // Tier C belt-and-braces: unsupported surfaces as unauthorized (real
      // UX handled by isBluetoothSupportedProvider / Tier C UI).
      if (_machine.status != ScannerStatus.unauthorized) {
        _apply(ScannerEvent.permissionRevoked);
      }
      return;
    }
    if (_machine.status != ScannerStatus.idle) return;
    _apply(ScannerEvent.start);
  }

  @override
  Future<void> stop() async {
    switch (_machine.status) {
      case ScannerStatus.scanning:
      case ScannerStatus.unavailable:
        _apply(ScannerEvent.stop);
      case ScannerStatus.idle:
      case ScannerStatus.unauthorized:
        return; // no-op — no legal stop transition from these states
    }
  }

  /// Releases the tick subscription and closes the output streams. Not part
  /// of [BleScanner] — call when this scanner instance is being torn down
  /// for good (e.g. app shutdown), not between scans.
  Future<void> dispose() async {
    _disposed = true;
    await _tickSub.cancel();
    await _observations.close();
    await _statuses.close();
  }
}
