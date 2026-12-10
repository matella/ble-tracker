import 'dart:async';

import 'package:ble_tracker/domain/manual_pairing.dart';
import 'package:ble_tracker/domain/types.dart';
import 'package:ble_tracker/platform/web/web_bluetooth_api.dart';
import 'package:ble_tracker/platform/web/web_bluetooth_scanner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../contract/ble_scanner_contract.dart';

class FakeWebApi implements WebBluetoothApi {
  final Map<String, double?> rssiById = {};
  final Map<String, String?> nameById = {};
  bool supported = true;
  bool throwOnReadRssi = false;
  String? nextRequestedDevice;
  String? nextRequestedName;

  @override
  bool get isSupported => supported;

  @override
  List<String> get pairedDeviceIds => rssiById.keys.toList();

  @override
  Future<String?> requestDevice() async {
    final id = nextRequestedDevice;
    if (id == null) return null;
    rssiById[id] = -60;
    if (nextRequestedName != null) nameById[id] = nextRequestedName;
    return id;
  }

  @override
  Future<double?> readRssi(String deviceId) async {
    if (throwOnReadRssi) throw StateError('gatt error');
    return rssiById[deviceId];
  }

  @override
  Future<String?> deviceName(String deviceId) async => nameById[deviceId];
}

class _BlockingWebApi extends FakeWebApi {
  final rssiCompleter = Completer<double?>();
  @override
  Future<double?> readRssi(String deviceId) => rssiCompleter.future;
}

void main() {
  final t0 = DateTime.utc(2026, 1, 1);

  runBleScannerContract('WebBluetoothScanner', () async {
    final api = FakeWebApi();
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    var tickCount = 0;
    return ScannerHarness(
      scanner: scanner,
      emitObservation: (obs) {
        api.rssiById[obs.deviceId] = obs.rssi;
        api.nameById[obs.deviceId] = obs.advertisedName;
        scanner.overrideNextTimestamp(obs.timestamp);
        ticks.add(obs.timestamp.add(Duration(seconds: ++tickCount)));
      },
      adapterOff: () => scanner.onAdapterChanged(false),
      adapterOn: () => scanner.onAdapterChanged(true),
      revokePermission: scanner.onPermissionRevoked,
    );
  }, supportsTxPower: false);

  test('polls RSSI of paired devices on each tick while scanning', () async {
    final api = FakeWebApi();
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    api.rssiById['a'] = -55;
    final observations = <ScanObservation>[];
    scanner.observe().listen(observations.add);

    await scanner.start(ScanProfile.balanced);
    ticks.add(t0);
    await pumpEventQueue();
    expect(observations.single.deviceId, 'a');
    expect(observations.single.rssi, -55);

    await scanner.stop();
    ticks.add(t0.add(const Duration(seconds: 1)));
    await pumpEventQueue();
    expect(observations, hasLength(1));
  });

  test('pairNewDevice returns PairedDevice and it gets polled', () async {
    final api = FakeWebApi()
      ..nextRequestedDevice = 'new-dev'
      ..nextRequestedName = 'My Buds';
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    final observations = <ScanObservation>[];
    scanner.observe().listen(observations.add);
    await scanner.start(ScanProfile.balanced);
    final paired = await scanner.pairNewDevice();
    expect(paired, const PairedDevice(id: 'new-dev', name: 'My Buds'));
    ticks.add(t0);
    await pumpEventQueue();
    expect(observations.single.deviceId, 'new-dev');
  });

  test('pairNewDevice returns null when user cancels chooser', () async {
    final api = FakeWebApi()..nextRequestedDevice = null;
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    expect(await scanner.pairNewDevice(), isNull);
  });

  test('dispose during in-flight tick does not throw or emit', () async {
    final api = _BlockingWebApi()..rssiById['a'] = -50;
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    final observations = <ScanObservation>[];
    scanner.observe().listen(observations.add);
    await scanner.start(ScanProfile.balanced);
    ticks.add(t0);
    await pumpEventQueue();
    final disposing = scanner.dispose();
    api.rssiCompleter.complete(-50);
    await disposing;
    await pumpEventQueue();
    expect(observations, isEmpty);
  });

  test(
    'unsupported browser: isSupported is false, start/stop/retry safe',
    () async {
      final api = FakeWebApi()..supported = false;
      final ticks = StreamController<DateTime>.broadcast();
      final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
      expect(scanner.isSupported, isFalse);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);
      await scanner.start(ScanProfile.balanced);
      await scanner.stop();
      await scanner.retryPermission(ScanProfile.balanced);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unauthorized);
    },
  );

  test('retryPermission recovers when browser is supported', () async {
    final api = FakeWebApi();
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    final statuses = <ScannerStatus>[];
    scanner.status().listen(statuses.add);
    scanner.onPermissionRevoked();
    await pumpEventQueue();
    expect(statuses.last, ScannerStatus.unauthorized);

    await scanner.retryPermission(ScanProfile.balanced);
    await pumpEventQueue();
    expect(statuses.last, ScannerStatus.scanning);
  });

  test('readRssi error does not crash or error observe()', () async {
    final api = FakeWebApi()
      ..rssiById['a'] = -55
      ..throwOnReadRssi = true;
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    final errors = <Object>[];
    scanner.observe().listen((_) {}, onError: errors.add);

    await scanner.start(ScanProfile.balanced);
    ticks.add(t0);
    await pumpEventQueue();
    expect(errors, isEmpty);
  });

  test('start while unavailable is a no-op, auto-resume still works', () async {
    final api = FakeWebApi();
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    final statuses = <ScannerStatus>[];
    scanner.status().listen(statuses.add);
    await scanner.start(ScanProfile.balanced);
    scanner.onAdapterChanged(false);
    await scanner.start(ScanProfile.balanced);
    scanner.onAdapterChanged(true);
    await pumpEventQueue();
    expect(statuses.last, ScannerStatus.scanning);
  });

  test('pairNewDevice on unsupported browser is a no-op', () async {
    final api = FakeWebApi()
      ..supported = false
      ..nextRequestedDevice = 'x';
    final ticks = StreamController<DateTime>.broadcast();
    final scanner = WebBluetoothScanner(api: api, pollTicks: ticks.stream);
    expect(await scanner.pairNewDevice(), isNull);
    expect(api.rssiById, isEmpty);
  });
}
