import 'package:collection/collection.dart';

import 'settings.dart';
import 'types.dart';

/// All tunable constants (FR-9, FR-10, FR-11, FR-12). Injected everywhere —
/// never hard-code these values at use sites.
class ProximityConfig {
  ProximityConfig({
    this.processNoise = 0.065,
    this.measurementNoise = 1.4,
    this.environmentFactor = defaultEnvironmentFactor,
    this.defaultTxPower = -59.0,
    this.txPowerByDeviceType = const {},
    this.immediateMaxMeters = 0.5,
    this.nearMaxMeters = 3.0,
    this.midMaxMeters = 10.0,
    this.staleAfter = const Duration(seconds: 10),
    this.blipFadeOut = const Duration(seconds: 2),
    this.radarMinMeters = 0.1,
    this.radarMaxMeters = 20.0,
  }) {
    if (environmentFactor < environmentFactorMin ||
        environmentFactor > environmentFactorMax) {
      throw ArgumentError.value(
        environmentFactor,
        'environmentFactor',
        'must be in [$environmentFactorMin, $environmentFactorMax]',
      );
    }
    if (processNoise <= 0) {
      throw ArgumentError.value(processNoise, 'processNoise', 'must be > 0');
    }
    if (measurementNoise <= 0) {
      throw ArgumentError.value(
        measurementNoise,
        'measurementNoise',
        'must be > 0',
      );
    }
    if (immediateMaxMeters <= 0 ||
        immediateMaxMeters >= nearMaxMeters ||
        nearMaxMeters >= midMaxMeters) {
      throw ArgumentError(
        'band thresholds must satisfy 0 < immediateMax < nearMax < midMax',
      );
    }
    if (radarMinMeters <= 0 || radarMinMeters >= radarMaxMeters) {
      throw ArgumentError(
        'radar range must satisfy 0 < radarMinMeters < radarMaxMeters',
      );
    }
    if (staleAfter <= Duration.zero) {
      throw ArgumentError.value(staleAfter, 'staleAfter', 'must be > 0');
    }
    if (blipFadeOut <= Duration.zero) {
      throw ArgumentError.value(blipFadeOut, 'blipFadeOut', 'must be > 0');
    }
  }

  final double processNoise;
  final double measurementNoise;
  final double environmentFactor;
  final double defaultTxPower;
  final Map<DeviceType, double> txPowerByDeviceType;
  final double immediateMaxMeters;
  final double nearMaxMeters;
  final double midMaxMeters;
  final Duration staleAfter;
  final Duration blipFadeOut;
  final double radarMinMeters;
  final double radarMaxMeters;

  /// Per-device-type fallback TxPower (FR-9), falling back to [defaultTxPower].
  double defaultTxPowerFor(DeviceType type) =>
      txPowerByDeviceType[type] ?? defaultTxPower;

  ProximityConfig copyWith({
    double? processNoise,
    double? measurementNoise,
    double? environmentFactor,
    double? defaultTxPower,
    Map<DeviceType, double>? txPowerByDeviceType,
    double? immediateMaxMeters,
    double? nearMaxMeters,
    double? midMaxMeters,
    Duration? staleAfter,
    Duration? blipFadeOut,
    double? radarMinMeters,
    double? radarMaxMeters,
  }) => ProximityConfig(
    processNoise: processNoise ?? this.processNoise,
    measurementNoise: measurementNoise ?? this.measurementNoise,
    environmentFactor: environmentFactor ?? this.environmentFactor,
    defaultTxPower: defaultTxPower ?? this.defaultTxPower,
    txPowerByDeviceType: txPowerByDeviceType ?? this.txPowerByDeviceType,
    immediateMaxMeters: immediateMaxMeters ?? this.immediateMaxMeters,
    nearMaxMeters: nearMaxMeters ?? this.nearMaxMeters,
    midMaxMeters: midMaxMeters ?? this.midMaxMeters,
    staleAfter: staleAfter ?? this.staleAfter,
    blipFadeOut: blipFadeOut ?? this.blipFadeOut,
    radarMinMeters: radarMinMeters ?? this.radarMinMeters,
    radarMaxMeters: radarMaxMeters ?? this.radarMaxMeters,
  );

  static const _mapEq = MapEquality<DeviceType, double>();

  @override
  bool operator ==(Object other) =>
      other is ProximityConfig &&
      other.processNoise == processNoise &&
      other.measurementNoise == measurementNoise &&
      other.environmentFactor == environmentFactor &&
      other.defaultTxPower == defaultTxPower &&
      _mapEq.equals(other.txPowerByDeviceType, txPowerByDeviceType) &&
      other.immediateMaxMeters == immediateMaxMeters &&
      other.nearMaxMeters == nearMaxMeters &&
      other.midMaxMeters == midMaxMeters &&
      other.staleAfter == staleAfter &&
      other.blipFadeOut == blipFadeOut &&
      other.radarMinMeters == radarMinMeters &&
      other.radarMaxMeters == radarMaxMeters;

  @override
  int get hashCode => Object.hash(
    processNoise,
    measurementNoise,
    environmentFactor,
    defaultTxPower,
    _mapEq.hash(txPowerByDeviceType),
    immediateMaxMeters,
    nearMaxMeters,
    midMaxMeters,
    staleAfter,
    blipFadeOut,
    radarMinMeters,
    radarMaxMeters,
  );
}
