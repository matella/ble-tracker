/// Identity returned by [ManualPairing.pairNewDevice] when the user completes
/// the browser device chooser (FR-3).
class PairedDevice {
  const PairedDevice({required this.id, this.name});

  final String id;
  final String? name;

  @override
  bool operator ==(Object other) =>
      other is PairedDevice && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Tier C manual-discovery entry point (FR-3). Implemented by scanners that
/// can invoke a platform device chooser from a user gesture (currently only
/// [WebBluetoothScanner]). Surfaced separately from [BleScanner] so the UI
/// layer can check for it without every scanner needing a no-op stub.
abstract interface class ManualPairing {
  /// Whether the running browser exposes the underlying pairing API (false on
  /// unsupported browsers such as Safari, spec §2 / §7.4).
  bool get isSupported;

  /// Invokes the chooser and returns the paired device, or null if unsupported
  /// or cancelled by the user.
  Future<PairedDevice?> pairNewDevice();
}
