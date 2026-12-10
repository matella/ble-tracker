import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/interfaces.dart';
import '../../domain/permission_recoverable.dart';
import '../../domain/types.dart';

/// Tier B wrapper: full delegate, but ambient (watch-face-visible) mode
/// downgrades to balanced scanning; leaving ambient restores the
/// requested profile (FR-19 / NFR-4).
class WearScanner implements BleScanner, PermissionRecoverable {
  WearScanner({required BleScanner inner, required Stream<bool> isAmbient})
    : _inner = inner {
    _statusSub = _inner.status().listen((s) => _innerStatus = s);
    _ambientSub = isAmbient.listen(_onAmbientEvent);
  }

  final BleScanner _inner;
  late final StreamSubscription<bool> _ambientSub;
  late final StreamSubscription<ScannerStatus> _statusSub;
  ScannerStatus? _innerStatus;
  ScanProfile _requestedProfile = ScanProfile.balanced;
  bool _started = false;
  bool _ambient = false;
  // Serializes start, stop, retry, and ambient transitions so a stop()
  // cannot race with an in-flight ambient stop()-then-start() pair.
  Future<void> _serial = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() op) {
    final next = _serial.then((_) => op());
    _serial = next.then((_) {}, onError: (Object _) {});
    return next;
  }

  ScanProfile get _effectiveProfile =>
      _ambient ? ScanProfile.balanced : _requestedProfile;

  void _onAmbientEvent(bool ambient) {
    unawaited(
      _enqueue(() async {
        final previousEffective = _effectiveProfile;
        _ambient = ambient;
        if (!_started) return;
        // Restarting an inner scanner that is unavailable or unauthorized is a
        // no-op at best (and stopping unavailable would wipe auto-resume).
        final status = _innerStatus;
        if (status == ScannerStatus.unavailable ||
            status == ScannerStatus.unauthorized) {
          return;
        }
        final nextEffective = _effectiveProfile;
        if (nextEffective == previousEffective) return;
        // The real inner scanner (FlutterBluePlusScanner) treats start() while
        // already scanning as a no-op that just records the requested profile —
        // it never re-issues the platform scan call. A stop()-then-start() is
        // required to actually apply the ambient-downgraded (or restored)
        // profile.
        await _inner.stop();
        await _inner.start(nextEffective);
      }).catchError((Object error) => debugPrint('WearScanner: ambient: $error')),
    );
  }

  @override
  Stream<ScanObservation> observe() => _inner.observe();

  @override
  Stream<ScannerStatus> status() => _inner.status();

  @override
  Future<void> start(ScanProfile profile) => _enqueue(() async {
    _requestedProfile = profile;
    _started = true;
    await _inner.start(_effectiveProfile);
  });

  @override
  Future<void> stop() => _enqueue(() async {
    _started = false;
    await _inner.stop();
  });

  @override
  Future<void> retryPermission(ScanProfile profile) => _enqueue(() async {
    _requestedProfile = profile;
    _started = true;
    if (_inner case final PermissionRecoverable recoverable) {
      await recoverable.retryPermission(_effectiveProfile);
    }
  });

  /// Cancels the ambient and status subscriptions. The inner scanner has its
  /// own lifecycle — do NOT dispose it here.
  void dispose() {
    unawaited(_ambientSub.cancel());
    unawaited(_statusSub.cancel());
  }
}
