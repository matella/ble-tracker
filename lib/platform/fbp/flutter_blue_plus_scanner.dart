import 'dart:async';

import '../../domain/interfaces.dart';
import '../../domain/permission_recoverable.dart';
import '../../domain/scanner_state_machine.dart';
import '../../domain/types.dart';
import 'fbp_api.dart';

class FlutterBluePlusScanner
    implements BleScanner, RemoteIdFilterable, PermissionRecoverable {
  FlutterBluePlusScanner(this._api) {
    _adapterSub = _api.adapterState().listen(
      _onAdapterChanged,
      onError: _ignoreError,
    );
    _resultsSub = _api.scanResults().listen(
      _onObservation,
      onError: _ignoreError,
    );
  }

  final FbpApi _api;
  final _machine = ScannerStateMachine();
  final _observations = StreamController<ScanObservation>.broadcast();
  final _statuses = StreamController<ScannerStatus>.broadcast();
  late final StreamSubscription<FbpAdapterState> _adapterSub;
  late final StreamSubscription<ScanObservation> _resultsSub;
  ScanProfile _lastProfile = ScanProfile.balanced;
  // Known device IDs to narrow the scan to (#32). Empty = unfiltered.
  Set<String> _remoteIds = {};
  bool _adapterAvailable = true;
  bool _disposed = false;

  void _ignoreError(Object error, StackTrace stackTrace) {}

  void _onObservation(ScanObservation obs) {
    if (!_disposed && _machine.status == ScannerStatus.scanning) {
      _observations.add(obs);
    }
  }

  // Serializes every state-mutating operation (start/stop/adapter
  // changes/permission revocation) so exactly one runs at a time and each
  // re-derives legality from fresh status once it's actually its turn. This
  // prevents overlapping async calls from racing past a status check that's
  // gone stale by the time their await resolves.
  Future<void> _serial = Future<void>.value();

  /// Serializes state-mutating operations. INVARIANT: a queued op must never
  /// call (and await) another _enqueue-wrapped method — that deadlocks the
  /// queue. Apply events inline instead (see start()'s permission handling).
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

  Future<void> _startFromIdle(ScanProfile profile) async {
    if (!_adapterAvailable) {
      _enterUnavailableFromIdle();
      return;
    }
    try {
      await _api.startScan(
        lowLatency: profile == ScanProfile.lowLatency,
        remoteIds: _remoteIds.toList(),
      );
    } on FbpPermissionDenied {
      _apply(ScannerEvent.permissionRevoked);
      return;
    } on FbpAdapterOff {
      _adapterAvailable = false;
      _enterUnavailableFromIdle();
      return;
    }
    _apply(ScannerEvent.start);
  }

  Future<void> _onAdapterChanged(FbpAdapterState state) => _enqueue(() async {
    switch (state) {
      case FbpAdapterState.unauthorized:
        _adapterAvailable = false;
        if (_machine.status == ScannerStatus.scanning) {
          try {
            await _api.stopScan();
          } on Object catch (_) {}
        }
        if (_machine.status != ScannerStatus.unauthorized) {
          _apply(ScannerEvent.permissionRevoked);
        }
      case FbpAdapterState.off:
        _adapterAvailable = false;
        if (_machine.status == ScannerStatus.scanning) {
          try {
            await _api.stopScan();
          } on Object catch (_) {
            // Adapter already powered off; still transition to unavailable.
          }
          _apply(ScannerEvent.adapterOff);
        }
      case FbpAdapterState.on:
        _adapterAvailable = true;
        if (_machine.status == ScannerStatus.unavailable) {
          try {
            await _api.startScan(
              lowLatency: _lastProfile == ScanProfile.lowLatency,
              remoteIds: _remoteIds.toList(),
            );
          } on FbpPermissionDenied {
            _apply(ScannerEvent.permissionRevoked);
            return;
          } on FbpAdapterOff {
            _adapterAvailable = false;
            return;
          } on Object {
            return;
          }
          _apply(ScannerEvent.adapterOn); // §5.4 auto-resume
        }
    }
  });

  /// Called by the permission plumbing when BLE permission is revoked
  /// mid-session (NFR-6).
  void onPermissionRevoked() {
    _enqueue(() async {
      if (_machine.status != ScannerStatus.unauthorized) {
        _apply(ScannerEvent.permissionRevoked);
      }
    });
  }

  @override
  Future<void> retryPermission(ScanProfile profile) => _enqueue(() async {
    _lastProfile = profile;
    if (_machine.status != ScannerStatus.unauthorized) return;
    _apply(ScannerEvent.permissionGranted);
    await _startFromIdle(profile);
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
    // Remembered even when not idle: auto-resume uses it.
    _lastProfile = profile;
    if (_machine.status != ScannerStatus.idle) return;
    await _startFromIdle(profile);
  });

  @override
  Future<void> stop() => _enqueue(() async {
    switch (_machine.status) {
      case ScannerStatus.scanning:
        try {
          await _api.stopScan();
        } on Object catch (_) {}
        _apply(ScannerEvent.stop);
      case ScannerStatus.unavailable:
        // Plugin already stopped by adapter-off.
        _apply(ScannerEvent.stop);
      case ScannerStatus.idle:
      case ScannerStatus.unauthorized:
        return; // no-op
    }
  });

  /// Narrows (or un-narrows, with an empty set) the scan to [remoteIds] (#32).
  /// The plugin applies filters only when a scan starts, so a live scan is
  /// restarted. Applied inline: INVARIANT above forbids calling another
  /// _enqueue-wrapped method from inside an op.
  @override
  Future<void> setRemoteIdFilter(Set<String> remoteIds) => _enqueue(() async {
    _remoteIds = Set.of(remoteIds);
    if (_machine.status != ScannerStatus.scanning) return;
    try {
      await _api.stopScan();
    } on Object catch (_) {}
    try {
      await _api.startScan(
        lowLatency: _lastProfile == ScanProfile.lowLatency,
        remoteIds: _remoteIds.toList(),
      );
    } on FbpPermissionDenied {
      _apply(ScannerEvent.permissionRevoked);
    } on FbpAdapterOff {
      _adapterAvailable = false;
      _apply(ScannerEvent.adapterOff);
    }
  });

  /// Releases the underlying plugin stream subscriptions. Not part of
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
