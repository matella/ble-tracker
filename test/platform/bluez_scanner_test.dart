import 'dart:async';

import 'package:ble_tracker/domain/types.dart';
import 'package:ble_tracker/platform/bluez/bluez_api.dart';
import 'package:ble_tracker/platform/bluez/bluez_scanner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../contract/ble_scanner_contract.dart';

class FakeBlueZApi implements BlueZApi {
  final adapter = StreamController<bool>.broadcast();
  final results = StreamController<ScanObservation>.broadcast();
  bool permissionGranted = true;
  bool poweredOn = true;
  bool throwOnStop = false;
  bool discovering = false;
  int startCalls = 0;

  @override
  Stream<bool> adapterOn() => adapter.stream;
  @override
  Stream<ScanObservation> scanResults() => results.stream;
  @override
  Future<void> startDiscovery() async {
    startCalls++;
    if (!permissionGranted) throw BlueZPermissionDenied();
    if (!poweredOn) throw BlueZAdapterOff();
    discovering = true;
  }

  @override
  Future<void> stopDiscovery() async {
    discovering = false;
    if (throwOnStop) throw StateError('adapter off');
  }
}

void main() {
  runBleScannerContract('BlueZScanner', () async {
    final api = FakeBlueZApi();
    final scanner = BlueZScanner(api);
    return ScannerHarness(
      scanner: scanner,
      emitObservation: api.results.add,
      adapterOff: () => api.adapter.add(false),
      adapterOn: () => api.adapter.add(true),
      revokePermission: scanner.onPermissionRevoked,
    );
  });

  test('adapter off stops discovery; on restarts it', () async {
    final api = FakeBlueZApi();
    final scanner = BlueZScanner(api);
    await scanner.start(ScanProfile.balanced);
    expect(api.discovering, isTrue);
    api.adapter.add(false);
    await pumpEventQueue();
    expect(api.discovering, isFalse);
    api.adapter.add(true);
    await pumpEventQueue();
    expect(api.discovering, isTrue);
  });

  test(
    'adapter already off before start transitions to unavailable and resumes',
    () async {
      final api = FakeBlueZApi();
      final scanner = BlueZScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      api.adapter.add(false);
      await pumpEventQueue();
      await scanner.start(ScanProfile.balanced);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unavailable);
      expect(api.startCalls, 0);

      api.adapter.add(true);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.scanning);
      expect(api.discovering, isTrue);
    },
  );

  test(
    'BlueZPermissionDenied on start enters unauthorized; retry recovers',
    () async {
      final api = FakeBlueZApi()..permissionGranted = false;
      final scanner = BlueZScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unauthorized);

      api.permissionGranted = true;
      await scanner.retryPermission(ScanProfile.balanced);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.scanning);
      expect(api.discovering, isTrue);
    },
  );

  test(
    'stopDiscovery throwing on adapter-off still reaches unavailable',
    () async {
      final api = FakeBlueZApi()..throwOnStop = true;
      final scanner = BlueZScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      api.adapter.add(false);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unavailable);
    },
  );

  test(
    'stream errors do not error observe() and idle results are ignored',
    () async {
      final api = FakeBlueZApi();
      final scanner = BlueZScanner(api);
      final obs = <ScanObservation>[];
      final errors = <Object>[];
      scanner.observe().listen(obs.add, onError: errors.add);

      api.results.add(
        ScanObservation(
          deviceId: 'x',
          rssi: -60,
          timestamp: DateTime.utc(2026),
        ),
      );
      api.results.addError(StateError('dbus error'));
      api.adapter.addError(StateError('adapter error'));
      await pumpEventQueue();

      expect(obs, isEmpty);
      expect(errors, isEmpty);
    },
  );

  test('start-while-unavailable no-throw + auto-resume', () async {
    final api = FakeBlueZApi();
    final scanner = BlueZScanner(api);

    await scanner.start(ScanProfile.balanced);
    await pumpEventQueue();
    expect(api.discovering, isTrue);

    api.adapter.add(false);
    await pumpEventQueue();
    expect(api.discovering, isFalse);

    await scanner.start(ScanProfile.balanced);
    await pumpEventQueue();
    expect(api.discovering, isFalse);

    api.adapter.add(true);
    await pumpEventQueue();
    expect(api.discovering, isTrue);
  });

  test('stop-while-unauthorized no-op', () async {
    final api = FakeBlueZApi();
    final scanner = BlueZScanner(api);

    await scanner.start(ScanProfile.balanced);
    await pumpEventQueue();

    scanner.onPermissionRevoked();
    await pumpEventQueue();

    await scanner.stop();
    await pumpEventQueue();
  });

  test(
    'rapid off-on-off settles unavailable with discovery stopped',
    () async {
      final api = FakeBlueZApi();
      final scanner = BlueZScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      await pumpEventQueue();
      expect(api.discovering, isTrue);

      api.adapter.add(false);
      api.adapter.add(true);
      api.adapter.add(false);
      await pumpEventQueue();

      expect(api.discovering, isFalse);
      expect(statuses.last, ScannerStatus.unavailable);
    },
  );

  test('overlapping start calls invoke startDiscovery exactly once', () async {
    final api = FakeBlueZApi();
    final scanner = BlueZScanner(api);

    api.startCalls = 0;

    final f1 = scanner.start(ScanProfile.balanced);
    final f2 = scanner.start(ScanProfile.balanced);

    await Future.wait([f1, f2]);
    await pumpEventQueue();

    expect(api.startCalls, 1);
  });

  test('dispose-during-in-flight-op no-throw (blocking fake)', () async {
    final api = _BlockingFakeBlueZApi();
    final scanner = BlueZScanner(api);
    await scanner.start(ScanProfile.balanced);
    final stopping = scanner.stop();
    final disposing = scanner.dispose();
    api.stopCompleter.complete();
    await stopping;
    await disposing;
  });
}

class _BlockingFakeBlueZApi implements BlueZApi {
  final adapter = StreamController<bool>.broadcast();
  final results = StreamController<ScanObservation>.broadcast();
  bool discovering = false;
  final stopCompleter = Completer<void>();

  @override
  Stream<bool> adapterOn() => adapter.stream;
  @override
  Stream<ScanObservation> scanResults() => results.stream;

  @override
  Future<void> startDiscovery() async {
    discovering = true;
  }

  @override
  Future<void> stopDiscovery() async {
    await stopCompleter.future;
    discovering = false;
  }
}
