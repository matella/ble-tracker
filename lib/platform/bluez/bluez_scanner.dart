import 'dart:async';

import '../../domain/interfaces.dart';
import '../../domain/permission_recoverable.dart';
import '../../domain/scanner_state_machine.dart';
import '../../domain/types.dart';
import 'bluez_api.dart';

class BlueZScanner implements BleScanner, PermissionRecoverable {
  BlueZScanner(this._api) {
    _adapterSub = _api.adapterOn().listen(
      _onAdapterChanged,
      onError: _ignoreError,
    );
    _resultsSub = _api.scanResults().listen(
      _onObservation,
      onError: _ignoreError,
    );
  }

  final BlueZApi _api;
  final _machine = ScannerStateMachine();
  final _observations = StreamController<ScanObservation>.broadcast();
  final _statuses = StreamController<ScannerStatus>.broadcast();
  late final StreamSubscription<bool> _adapterSub;
  late final StreamSubscription<ScanObservation> _resultsSub;
  bool _adapterAvailable = true;
  bool _disposed = false;

  void _ignoreError(Object error, StackTrace stackTrace) {}

  void _onObservation(ScanObservation obs) {
    if (!_disposed && _machine.status == ScannerStatus.scanning) {
      _observations.add(obs);
    }
  }

  Future<void> _serial = Future<void>.value();

  /// Serializes state-mutating operations. INVARIANT: a queued op must never
  /// call (and await) another _enqueue-wrapped method — that deadlocks the
  /// queue. Apply events inline instead.
  Future<void> _enqueue(Future<void> Function() op) {
    final next = _serial.then((_) => op());
    _serial = next.then((_) {}, onError: (Object _) {});
    return next;
  }

  void _apply(ScannerEvent event) {
    final status = _machine.apply(event);
    if (!_disposed) {
      _statuses.add(status);
    }
  }

  void _enterUnavailableFromIdle() {
    _machine.apply(ScannerEvent.start);
    _apply(ScannerEvent.adapterOff);
  }

  Future<void> _startFromIdle() async {
    if (!_adapterAvailable) {
      _enterUnavailableFromIdle();
      return;
    }
    try {
      await _api.startDiscovery();
    } on BlueZPermissionDenied {
      _apply(ScannerEvent.permissionRevoked);
      return;
    } on BlueZAdapterOff {
      _adapterAvailable = false;
      _enterUnavailableFromIdle();
      return;
    }
    _apply(ScannerEvent.start);
  }

  Future<void> _onAdapterChanged(bool on) => _enqueue(() async {
    _adapterAvailable = on;
    if (!on && _machine.status == ScannerStatus.scanning) {
      try {
        await _api.stopDiscovery();
      } on Object catch (_) {}
      _apply(ScannerEvent.adapterOff);
    } else if (on && _machine.status == ScannerStatus.unavailable) {
      try {
        await _api.startDiscovery();
      } on BlueZPermissionDenied {
        _apply(ScannerEvent.permissionRevoked);
        return;
      } on BlueZAdapterOff {
        _adapterAvailable = false;
        return;
      } on Object {
        return;
      }
      _apply(ScannerEvent.adapterOn); // §5.4 auto-resume
    }
  });

  /// D-Bus policy denial maps here in the impl (NFR-6).
  void onPermissionRevoked() {
    _enqueue(() async {
      if (_machine.status != ScannerStatus.unauthorized) {
        _apply(ScannerEvent.permissionRevoked);
      }
    });
  }

  @override
  Future<void> retryPermission(ScanProfile profile) => _enqueue(() async {
    if (_machine.status != ScannerStatus.unauthorized) return;
    _apply(ScannerEvent.permissionGranted);
    await _startFromIdle();
  });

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
  Future<void> start(ScanProfile profile) => _enqueue(() async {
    if (_machine.status != ScannerStatus.idle) return;
    await _startFromIdle();
  });

  @override
  Future<void> stop() => _enqueue(() async {
    switch (_machine.status) {
      case ScannerStatus.scanning:
        try {
          await _api.stopDiscovery();
        } on Object catch (_) {}
        _apply(ScannerEvent.stop);
      case ScannerStatus.unavailable:
        // BlueZ already stopped by adapter-off.
        _apply(ScannerEvent.stop);
      case ScannerStatus.idle:
      case ScannerStatus.unauthorized:
        return; // no-op
    }
  });

  /// Releases the underlying API stream subscriptions. Not part of
  /// [BleScanner] — call when this scanner instance is being torn down
  /// for good (e.g. app shutdown), not between scans.
  Future<void> dispose() async {
    _disposed = true;
    await _adapterSub.cancel();
    await _resultsSub.cancel();
    await _serial; // let any in-flight queued op finish first
    await _observations.close();
    await _statuses.close();
  }
}
