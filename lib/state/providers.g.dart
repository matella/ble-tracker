// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(settingsStore)
final settingsStoreProvider = SettingsStoreProvider._();

final class SettingsStoreProvider
    extends $FunctionalProvider<KeyValueStore, KeyValueStore, KeyValueStore>
    with $Provider<KeyValueStore> {
  SettingsStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'settingsStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$settingsStoreHash();

  @$internal
  @override
  $ProviderElement<KeyValueStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KeyValueStore create(Ref ref) {
    return settingsStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KeyValueStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KeyValueStore>(value),
    );
  }
}

String _$settingsStoreHash() => r'd105b27ca24004f4c005c5545c314a5910583f36';

/// The environment factor read from storage before the first frame (main()
/// parses it with [parseEnvironmentFactor], so this is always valid).

@ProviderFor(initialEnvironmentFactor)
final initialEnvironmentFactorProvider = InitialEnvironmentFactorProvider._();

/// The environment factor read from storage before the first frame (main()
/// parses it with [parseEnvironmentFactor], so this is always valid).

final class InitialEnvironmentFactorProvider
    extends $FunctionalProvider<double, double, double>
    with $Provider<double> {
  /// The environment factor read from storage before the first frame (main()
  /// parses it with [parseEnvironmentFactor], so this is always valid).
  InitialEnvironmentFactorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'initialEnvironmentFactorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$initialEnvironmentFactorHash();

  @$internal
  @override
  $ProviderElement<double> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  double create(Ref ref) {
    return initialEnvironmentFactor(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$initialEnvironmentFactorHash() =>
    r'f6c8509e3c82a3510536f3d3bd0d468cb9858dc2';

/// FR-9: user-tunable path-loss exponent `n`. Changing it rebuilds the config,
/// which rebuilds the composer: smoothing restarts and devices show as not
/// visible until each is heard again.

@ProviderFor(EnvironmentFactor)
final environmentFactorProvider = EnvironmentFactorProvider._();

/// FR-9: user-tunable path-loss exponent `n`. Changing it rebuilds the config,
/// which rebuilds the composer: smoothing restarts and devices show as not
/// visible until each is heard again.
final class EnvironmentFactorProvider
    extends $NotifierProvider<EnvironmentFactor, double> {
  /// FR-9: user-tunable path-loss exponent `n`. Changing it rebuilds the config,
  /// which rebuilds the composer: smoothing restarts and devices show as not
  /// visible until each is heard again.
  EnvironmentFactorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'environmentFactorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$environmentFactorHash();

  @$internal
  @override
  EnvironmentFactor create() => EnvironmentFactor();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$environmentFactorHash() => r'1937410e50a407107ee4bbcc4fe960ffc8f73b75';

/// FR-9: user-tunable path-loss exponent `n`. Changing it rebuilds the config,
/// which rebuilds the composer: smoothing restarts and devices show as not
/// visible until each is heard again.

abstract class _$EnvironmentFactor extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// FR-19 Tier A: keeps scanning alive in the background. Overridden in main()
/// with the Android foreground service on Android; a no-op everywhere else.

@ProviderFor(backgroundScanHost)
final backgroundScanHostProvider = BackgroundScanHostProvider._();

/// FR-19 Tier A: keeps scanning alive in the background. Overridden in main()
/// with the Android foreground service on Android; a no-op everywhere else.

final class BackgroundScanHostProvider
    extends
        $FunctionalProvider<
          BackgroundScanHost,
          BackgroundScanHost,
          BackgroundScanHost
        >
    with $Provider<BackgroundScanHost> {
  /// FR-19 Tier A: keeps scanning alive in the background. Overridden in main()
  /// with the Android foreground service on Android; a no-op everywhere else.
  BackgroundScanHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'backgroundScanHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$backgroundScanHostHash();

  @$internal
  @override
  $ProviderElement<BackgroundScanHost> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  BackgroundScanHost create(Ref ref) {
    return backgroundScanHost(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BackgroundScanHost value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BackgroundScanHost>(value),
    );
  }
}

String _$backgroundScanHostHash() =>
    r'57394040e65b7aab3c562c4def4e6c1869c1ddbd';

/// FR-19 Tier B: true from the moment the app returns from the background
/// until the next scan observation confirms updates are flowing again.

@ProviderFor(ResumeNotice)
final resumeNoticeProvider = ResumeNoticeProvider._();

/// FR-19 Tier B: true from the moment the app returns from the background
/// until the next scan observation confirms updates are flowing again.
final class ResumeNoticeProvider extends $NotifierProvider<ResumeNotice, bool> {
  /// FR-19 Tier B: true from the moment the app returns from the background
  /// until the next scan observation confirms updates are flowing again.
  ResumeNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'resumeNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$resumeNoticeHash();

  @$internal
  @override
  ResumeNotice create() => ResumeNotice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$resumeNoticeHash() => r'f395bebe69a7bc68be220b88c16aff6313920b9b';

/// FR-19 Tier B: true from the moment the app returns from the background
/// until the next scan observation confirms updates are flowing again.

abstract class _$ResumeNotice extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(proximityConfig)
final proximityConfigProvider = ProximityConfigProvider._();

final class ProximityConfigProvider
    extends
        $FunctionalProvider<ProximityConfig, ProximityConfig, ProximityConfig>
    with $Provider<ProximityConfig> {
  ProximityConfigProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'proximityConfigProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$proximityConfigHash();

  @$internal
  @override
  $ProviderElement<ProximityConfig> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ProximityConfig create(Ref ref) {
    return proximityConfig(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProximityConfig value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProximityConfig>(value),
    );
  }
}

String _$proximityConfigHash() => r'091d5903e2804b4688ed4043276a2a7081b00e3b';

@ProviderFor(bleScanner)
final bleScannerProvider = BleScannerProvider._();

final class BleScannerProvider
    extends $FunctionalProvider<BleScanner, BleScanner, BleScanner>
    with $Provider<BleScanner> {
  BleScannerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bleScannerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bleScannerHash();

  @$internal
  @override
  $ProviderElement<BleScanner> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  BleScanner create(Ref ref) {
    return bleScanner(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(BleScanner value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<BleScanner>(value),
    );
  }
}

String _$bleScannerHash() => r'559d2d8b0b8fd7d81d116737bd885a973cb3df59';

/// Tier C manual-pairing entry point (FR-3), when the active scanner exposes
/// one. Null for every other tier — the UI only wires the pair button when
/// this is non-null.

@ProviderFor(manualPairing)
final manualPairingProvider = ManualPairingProvider._();

/// Tier C manual-pairing entry point (FR-3), when the active scanner exposes
/// one. Null for every other tier — the UI only wires the pair button when
/// this is non-null.

final class ManualPairingProvider
    extends $FunctionalProvider<ManualPairing?, ManualPairing?, ManualPairing?>
    with $Provider<ManualPairing?> {
  /// Tier C manual-pairing entry point (FR-3), when the active scanner exposes
  /// one. Null for every other tier — the UI only wires the pair button when
  /// this is non-null.
  ManualPairingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'manualPairingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$manualPairingHash();

  @$internal
  @override
  $ProviderElement<ManualPairing?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ManualPairing? create(Ref ref) {
    return manualPairing(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ManualPairing? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ManualPairing?>(value),
    );
  }
}

String _$manualPairingHash() => r'e4c933489c1693f2f7d33b029545560d4e51504a';

/// Optional permission-recovery entry point (NFR-6 / §5.4) so the status
/// banner can re-attempt scanning after the user grants BLE permissions.

@ProviderFor(permissionRecoverable)
final permissionRecoverableProvider = PermissionRecoverableProvider._();

/// Optional permission-recovery entry point (NFR-6 / §5.4) so the status
/// banner can re-attempt scanning after the user grants BLE permissions.

final class PermissionRecoverableProvider
    extends
        $FunctionalProvider<
          PermissionRecoverable?,
          PermissionRecoverable?,
          PermissionRecoverable?
        >
    with $Provider<PermissionRecoverable?> {
  /// Optional permission-recovery entry point (NFR-6 / §5.4) so the status
  /// banner can re-attempt scanning after the user grants BLE permissions.
  PermissionRecoverableProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'permissionRecoverableProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$permissionRecoverableHash();

  @$internal
  @override
  $ProviderElement<PermissionRecoverable?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PermissionRecoverable? create(Ref ref) {
    return permissionRecoverable(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PermissionRecoverable? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PermissionRecoverable?>(value),
    );
  }
}

String _$permissionRecoverableHash() =>
    r'a2385256cc8974bfb7d70ba4108fc31c51cc26c7';

/// Whether the running platform/browser supports Bluetooth (false on
/// unsupported Tier C browsers such as Safari, spec §2 / §7.4).

@ProviderFor(isBluetoothSupported)
final isBluetoothSupportedProvider = IsBluetoothSupportedProvider._();

/// Whether the running platform/browser supports Bluetooth (false on
/// unsupported Tier C browsers such as Safari, spec §2 / §7.4).

final class IsBluetoothSupportedProvider
    extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether the running platform/browser supports Bluetooth (false on
  /// unsupported Tier C browsers such as Safari, spec §2 / §7.4).
  IsBluetoothSupportedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'isBluetoothSupportedProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$isBluetoothSupportedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return isBluetoothSupported(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$isBluetoothSupportedHash() =>
    r'25d86b7c1764e8e25b73049694f029ec17b70b73';

@ProviderFor(deviceRegistry)
final deviceRegistryProvider = DeviceRegistryProvider._();

final class DeviceRegistryProvider
    extends $FunctionalProvider<DeviceRegistry, DeviceRegistry, DeviceRegistry>
    with $Provider<DeviceRegistry> {
  DeviceRegistryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceRegistryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceRegistryHash();

  @$internal
  @override
  $ProviderElement<DeviceRegistry> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceRegistry create(Ref ref) {
    return deviceRegistry(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceRegistry value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceRegistry>(value),
    );
  }
}

String _$deviceRegistryHash() => r'5f71cbf9dc4637252d939d9fa0131725753bc8b3';

@ProviderFor(platformCapabilities)
final platformCapabilitiesProvider = PlatformCapabilitiesProvider._();

final class PlatformCapabilitiesProvider
    extends
        $FunctionalProvider<
          PlatformCapabilities,
          PlatformCapabilities,
          PlatformCapabilities
        >
    with $Provider<PlatformCapabilities> {
  PlatformCapabilitiesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'platformCapabilitiesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$platformCapabilitiesHash();

  @$internal
  @override
  $ProviderElement<PlatformCapabilities> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PlatformCapabilities create(Ref ref) {
    return platformCapabilities(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlatformCapabilities value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlatformCapabilities>(value),
    );
  }
}

String _$platformCapabilitiesHash() =>
    r'377376303bb2409bdb54124ec9b8e8ded4e9a01d';

@ProviderFor(ticker)
final tickerProvider = TickerProvider._();

final class TickerProvider
    extends
        $FunctionalProvider<
          Raw<Stream<DateTime>>,
          Raw<Stream<DateTime>>,
          Raw<Stream<DateTime>>
        >
    with $Provider<Raw<Stream<DateTime>>> {
  TickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tickerHash();

  @$internal
  @override
  $ProviderElement<Raw<Stream<DateTime>>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Raw<Stream<DateTime>> create(Ref ref) {
    return ticker(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Raw<Stream<DateTime>> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Raw<Stream<DateTime>>>(value),
    );
  }
}

String _$tickerHash() => r'82d4ba6cd549ae33905b3fcfe9186ac7c76a545d';

@ProviderFor(rssiSmoother)
final rssiSmootherProvider = RssiSmootherProvider._();

final class RssiSmootherProvider
    extends $FunctionalProvider<RssiSmoother, RssiSmoother, RssiSmoother>
    with $Provider<RssiSmoother> {
  RssiSmootherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'rssiSmootherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$rssiSmootherHash();

  @$internal
  @override
  $ProviderElement<RssiSmoother> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RssiSmoother create(Ref ref) {
    return rssiSmoother(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RssiSmoother value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RssiSmoother>(value),
    );
  }
}

String _$rssiSmootherHash() => r'd5f18460b630fd73547d8c77feba3115c1aa2fe0';

@ProviderFor(distanceEstimator)
final distanceEstimatorProvider = DistanceEstimatorProvider._();

final class DistanceEstimatorProvider
    extends
        $FunctionalProvider<
          DistanceEstimator,
          DistanceEstimator,
          DistanceEstimator
        >
    with $Provider<DistanceEstimator> {
  DistanceEstimatorProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'distanceEstimatorProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$distanceEstimatorHash();

  @$internal
  @override
  $ProviderElement<DistanceEstimator> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  DistanceEstimator create(Ref ref) {
    return distanceEstimator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DistanceEstimator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DistanceEstimator>(value),
    );
  }
}

String _$distanceEstimatorHash() => r'00eda9335fd91885dd1521ee539cc9c72ad354b5';

@ProviderFor(radarLayout)
final radarLayoutProvider = RadarLayoutProvider._();

final class RadarLayoutProvider
    extends $FunctionalProvider<RadarLayout, RadarLayout, RadarLayout>
    with $Provider<RadarLayout> {
  RadarLayoutProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'radarLayoutProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$radarLayoutHash();

  @$internal
  @override
  $ProviderElement<RadarLayout> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RadarLayout create(Ref ref) {
    return radarLayout(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RadarLayout value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RadarLayout>(value),
    );
  }
}

String _$radarLayoutHash() => r'ad7e37ebdd1c0ed5cd2176e8b4dd25e63ef89f80';

@ProviderFor(scannerStatus)
final scannerStatusProvider = ScannerStatusProvider._();

final class ScannerStatusProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScannerStatus>,
          ScannerStatus,
          Stream<ScannerStatus>
        >
    with $FutureModifier<ScannerStatus>, $StreamProvider<ScannerStatus> {
  ScannerStatusProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scannerStatusProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scannerStatusHash();

  @$internal
  @override
  $StreamProviderElement<ScannerStatus> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ScannerStatus> create(Ref ref) {
    return scannerStatus(ref);
  }
}

String _$scannerStatusHash() => r'85673d1cddfcae0ade3f51f86f87722f7295bb96';

@ProviderFor(deviceStates)
final deviceStatesProvider = DeviceStatesProvider._();

final class DeviceStatesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, TrackedDeviceState>>,
          Map<String, TrackedDeviceState>,
          Stream<Map<String, TrackedDeviceState>>
        >
    with
        $FutureModifier<Map<String, TrackedDeviceState>>,
        $StreamProvider<Map<String, TrackedDeviceState>> {
  DeviceStatesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceStatesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceStatesHash();

  @$internal
  @override
  $StreamProviderElement<Map<String, TrackedDeviceState>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<String, TrackedDeviceState>> create(Ref ref) {
    return deviceStates(ref);
  }
}

String _$deviceStatesHash() => r'3ca3a09d98e14e5037453aaf5f10a371880dd0ef';

/// FR-1: raw scan observations for the discovery screen (manual "track this
/// device" flow), independent of registration status.

@ProviderFor(discoveryObservations)
final discoveryObservationsProvider = DiscoveryObservationsProvider._();

/// FR-1: raw scan observations for the discovery screen (manual "track this
/// device" flow), independent of registration status.

final class DiscoveryObservationsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScanObservation>,
          ScanObservation,
          Stream<ScanObservation>
        >
    with $FutureModifier<ScanObservation>, $StreamProvider<ScanObservation> {
  /// FR-1: raw scan observations for the discovery screen (manual "track this
  /// device" flow), independent of registration status.
  DiscoveryObservationsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoveryObservationsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoveryObservationsHash();

  @$internal
  @override
  $StreamProviderElement<ScanObservation> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ScanObservation> create(Ref ref) {
    return discoveryObservations(ref);
  }
}

String _$discoveryObservationsHash() =>
    r'2985055ed5e7fda093d7b5a3b6de12c0efd94af9';
