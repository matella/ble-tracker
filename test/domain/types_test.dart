import 'package:ble_tracker/domain/config.dart';
import 'package:ble_tracker/domain/manual_pairing.dart';
import 'package:ble_tracker/domain/types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ProximityConfig defaults match spec', () {
    final c = ProximityConfig();
    expect(c.processNoise, 0.065);
    expect(c.measurementNoise, 1.4);
    expect(c.environmentFactor, 2.7);
    expect(c.defaultTxPower, -59.0);
    expect(c.immediateMaxMeters, 0.5);
    expect(c.nearMaxMeters, 3.0);
    expect(c.midMaxMeters, 10.0);
    expect(c.staleAfter, const Duration(seconds: 10));
    expect(c.blipFadeOut, const Duration(seconds: 2));
  });

  test('ProximityConfig validates all parameters', () {
    expect(() => ProximityConfig(environmentFactor: 1.9), throwsArgumentError);
    expect(() => ProximityConfig(environmentFactor: 4.1), throwsArgumentError);
    expect(ProximityConfig(environmentFactor: 2.0).environmentFactor, 2.0);
    expect(ProximityConfig(environmentFactor: 4.0).environmentFactor, 4.0);

    expect(() => ProximityConfig(processNoise: 0), throwsArgumentError);
    expect(() => ProximityConfig(measurementNoise: -1), throwsArgumentError);
    expect(() => ProximityConfig(immediateMaxMeters: 0), throwsArgumentError);
    expect(
      () => ProximityConfig(immediateMaxMeters: 3.0, nearMaxMeters: 3.0),
      throwsArgumentError,
    );
    expect(
      () => ProximityConfig(nearMaxMeters: 10.0, midMaxMeters: 10.0),
      throwsArgumentError,
    );
    expect(() => ProximityConfig(radarMinMeters: 0), throwsArgumentError);
    expect(
      () => ProximityConfig(radarMinMeters: 20.0, radarMaxMeters: 20.0),
      throwsArgumentError,
    );
    expect(
      () => ProximityConfig(staleAfter: Duration.zero),
      throwsArgumentError,
    );
    expect(
      () => ProximityConfig(blipFadeOut: Duration.zero),
      throwsArgumentError,
    );
  });

  test('ProximityConfig copyWith, equality, and per-type TxPower', () {
    final base = ProximityConfig(
      txPowerByDeviceType: const {DeviceType.headphones: -62.0},
    );
    expect(base.defaultTxPowerFor(DeviceType.headphones), -62.0);
    expect(base.defaultTxPowerFor(DeviceType.tag), -59.0);

    final copy = base.copyWith(environmentFactor: 3.1, defaultTxPower: -60.0);
    expect(copy.environmentFactor, 3.1);
    expect(copy.defaultTxPower, -60.0);
    expect(copy, isNot(base));

    final identical = base.copyWith();
    expect(identical, base);
    expect(identical.hashCode, base.hashCode);

    const paired1 = PairedDevice(id: 'p1', name: 'Buds');
    const paired2 = PairedDevice(id: 'p1', name: 'Buds');
    expect(paired1, paired2);
    expect(paired1.hashCode, paired2.hashCode);
  });

  test('RegisteredDevice JSON roundtrip', () {
    const d = RegisteredDevice(
      id: 'aa:bb',
      name: 'Buds',
      type: DeviceType.headphones,
      trackingEnabled: false,
    );
    expect(RegisteredDevice.fromJson(d.toJson()), d);
  });

  test('value equality on core types', () {
    const est = DistanceEstimate(meters: 1.5, band: ProximityBand.near);
    const est2 = DistanceEstimate(meters: 1.5, band: ProximityBand.near);
    expect(est, est2);
    expect(est.hashCode, est2.hashCode);

    final t = DateTime.utc(2026);
    final obs = ScanObservation(
      deviceId: 'x',
      rssi: -60,
      txPower: -59,
      timestamp: t,
      advertisedName: 'n',
    );
    final obs2 = ScanObservation(
      deviceId: 'x',
      rssi: -60,
      txPower: -59,
      timestamp: t,
      advertisedName: 'n',
    );
    expect(obs, obs2);
    expect(obs.hashCode, obs2.hashCode);

    const device = RegisteredDevice(id: 'a', name: 'A', type: DeviceType.tag);
    const device2 = RegisteredDevice(id: 'a', name: 'A', type: DeviceType.tag);
    expect(device, device2);
    expect(device.hashCode, device2.hashCode);

    final state = TrackedDeviceState(
      device: device,
      visibility: DeviceVisibility.visible,
      estimate: est,
      lastSeen: t,
    );
    final state2 = TrackedDeviceState(
      device: device2,
      visibility: DeviceVisibility.visible,
      estimate: est2,
      lastSeen: t,
    );
    expect(state, state2);
    expect(state.hashCode, state2.hashCode);
    expect(
      state,
      isNot(
        TrackedDeviceState(
          device: device,
          visibility: DeviceVisibility.notVisible,
        ),
      ),
    );
  });

  group('RegisteredDevice calibration (OQ-3)', () {
    const base = RegisteredDevice(id: 'a', name: 'A', type: DeviceType.tag);

    test('a record saved before calibration existed loads as uncalibrated', () {
      final legacy = {
        'id': 'a',
        'name': 'A',
        'type': 'tag',
        'trackingEnabled': true,
      };
      expect(RegisteredDevice.fromJson(legacy).calibratedRssiAt1m, isNull);
    });

    test('calibration survives a JSON round trip', () {
      final c = base.withCalibration(-61.5);
      expect(RegisteredDevice.fromJson(c.toJson()), c);
    });

    test('withCalibration(null) clears the calibration', () {
      final c = base.withCalibration(-61.5).withCalibration(null);
      expect(c.calibratedRssiAt1m, isNull);
    });

    test('copyWith keeps the calibration and can update type', () {
      final c = base
          .withCalibration(-61.5)
          .copyWith(name: 'B', type: DeviceType.headphones);
      expect(c.name, 'B');
      expect(c.type, DeviceType.headphones);
      expect(c.calibratedRssiAt1m, -61.5);
    });
  });
}
