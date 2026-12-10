import '../../domain/types.dart';

/// Adapter state reported by flutter_blue_plus (NFR-6).
enum FbpAdapterState { on, off, unauthorized }

/// Everything FlutterBluePlusScanner needs from flutter_blue_plus,
/// as plain Dart so tests can fake it.
abstract interface class FbpApi {
  /// Adapter state changes: on, off, or unauthorized (iOS/macOS permission).
  Stream<FbpAdapterState> adapterState();

  /// Raw advertisement results already mapped to ScanObservation.
  Stream<ScanObservation> scanResults();

  /// Throws [FbpPermissionDenied] if BLE permissions are missing/revoked, or
  /// [FbpAdapterOff] if the Bluetooth adapter is powered off.
  /// Non-empty [remoteIds] narrows the scan to those devices (#32); empty is
  /// unfiltered.
  Future<void> startScan({
    required bool lowLatency,
    List<String> remoteIds = const [],
  });

  Future<void> stopScan();
}

class FbpPermissionDenied implements Exception {}

class FbpAdapterOff implements Exception {}
