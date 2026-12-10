import 'types.dart';

/// Optional recovery hook for scanners that can re-attempt scanning after the
/// user grants BLE permissions in OS settings (NFR-6 / §5.4).
abstract interface class PermissionRecoverable {
  Future<void> retryPermission(ScanProfile profile);
}
