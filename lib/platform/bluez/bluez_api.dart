import '../../domain/types.dart';

/// Everything BlueZScanner needs from the bluez D-Bus interface,
/// as plain Dart so tests can fake it.
abstract interface class BlueZApi {
  /// Adapter state: true = on, false = off.
  Stream<bool> adapterOn();

  /// Raw advertisement results already mapped to ScanObservation.
  Stream<ScanObservation> scanResults();

  /// Throws [BlueZPermissionDenied] on D-Bus policy denial, or
  /// [BlueZAdapterOff] if the adapter is not powered on.
  Future<void> startDiscovery();

  Future<void> stopDiscovery();
}

class BlueZPermissionDenied implements Exception {}

class BlueZAdapterOff implements Exception {}
