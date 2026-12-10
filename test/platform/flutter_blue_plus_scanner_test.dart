import 'dart:async';

import 'package:ble_tracker/domain/types.dart';
import 'package:ble_tracker/platform/fbp/fbp_api.dart';
import 'package:ble_tracker/platform/fbp/flutter_blue_plus_scanner.dart';
import 'package:flutter_test/flutter_test.dart';

import '../contract/ble_scanner_contract.dart';

class FakeFbpApi implements FbpApi {
  final adapter = StreamController<FbpAdapterState>.broadcast();
  final results = StreamController<ScanObservation>.broadcast();
  bool permissionGranted = true;
  bool adapterPoweredOn = true;
  bool throwOnStop = false;
  bool scanning = false;
  bool? lastLowLatency;
  List<String>? lastRemoteIds;
  int startCalls = 0;

  @override
  Stream<FbpAdapterState> adapterState() => adapter.stream;

  @override
  Stream<ScanObservation> scanResults() => results.stream;

  @override
  Future<void> startScan({
    required bool lowLatency,
    List<String> remoteIds = const [],
  }) async {
    startCalls++;
    if (!permissionGranted) throw FbpPermissionDenied();
    if (!adapterPoweredOn) throw FbpAdapterOff();
    scanning = true;
    lastLowLatency = lowLatency;
    lastRemoteIds = remoteIds;
  }

  @override
  Future<void> stopScan() async {
    scanning = false;
    if (throwOnStop) throw StateError('adapter off');
  }
}

class _BlockingFbpApi extends FakeFbpApi {
  final stopCompleter = Completer<void>();
  @override
  Future<void> stopScan() async {
    await stopCompleter.future;
    scanning = false;
  }
}

void main() {
  runBleScannerContract('FlutterBluePlusScanner', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    return ScannerHarness(
      scanner: scanner,
      emitObservation: api.results.add,
      adapterOff: () => api.adapter.add(FbpAdapterState.off),
      adapterOn: () => api.adapter.add(FbpAdapterState.on),
      revokePermission: () {
        api.permissionGranted = false;
        scanner.onPermissionRevoked();
      },
    );
  });

  test('NFR-4: scan profile maps to plugin scan mode', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await scanner.start(ScanProfile.lowLatency);
    expect(api.lastLowLatency, isTrue);
    await scanner.stop();
    await scanner.start(ScanProfile.balanced);
    expect(api.lastLowLatency, isFalse);
  });

  test('auto-resume restarts the plugin scan with the last profile', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await scanner.start(ScanProfile.lowLatency);
    api.adapter.add(FbpAdapterState.off);
    await pumpEventQueue();
    expect(api.scanning, isFalse);
    api.adapter.add(FbpAdapterState.on);
    await pumpEventQueue();
    expect(api.scanning, isTrue);
    expect(api.lastLowLatency, isTrue);
  });

  test(
    'start while unavailable is a no-op that still updates resume profile',
    () async {
      final api = FakeFbpApi();
      final scanner = FlutterBluePlusScanner(api);
      await scanner.start(ScanProfile.balanced);
      api.adapter.add(FbpAdapterState.off);
      await pumpEventQueue();
      await scanner.start(ScanProfile.lowLatency); // must not throw
      expect(api.scanning, isFalse);
      api.adapter.add(FbpAdapterState.on);
      await pumpEventQueue();
      expect(api.scanning, isTrue);
      expect(api.lastLowLatency, isTrue); // resumed with the newest profile
    },
  );

  test(
    'adapter already off before start transitions to unavailable and resumes',
    () async {
      final api = FakeFbpApi();
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      api.adapter.add(FbpAdapterState.off);
      await pumpEventQueue();
      await scanner.start(ScanProfile.lowLatency);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unavailable);
      expect(api.startCalls, 0);

      api.adapter.add(FbpAdapterState.on);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.scanning);
      expect(api.lastLowLatency, isTrue);
    },
  );

  test(
    'FbpAdapterOff thrown by startScan enters unavailable and auto-resumes',
    () async {
      final api = FakeFbpApi()..adapterPoweredOn = false;
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unavailable);

      api.adapterPoweredOn = true;
      api.adapter.add(FbpAdapterState.on);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.scanning);
    },
  );

  test(
    'FbpAdapterState.unauthorized mid-scan transitions to unauthorized',
    () async {
      final api = FakeFbpApi();
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      api.adapter.add(FbpAdapterState.unauthorized);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unauthorized);
      expect(api.scanning, isFalse);
    },
  );

  test(
    'stopScan throwing during adapter-off still reaches unavailable',
    () async {
      final api = FakeFbpApi()..throwOnStop = true;
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      api.adapter.add(FbpAdapterState.off);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unavailable);
    },
  );

  test(
    'retryPermission recovers when granted, stays unauthorized if denied',
    () async {
      final api = FakeFbpApi()..permissionGranted = false;
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);

      await scanner.start(ScanProfile.balanced);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unauthorized);

      await scanner.retryPermission(ScanProfile.lowLatency);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unauthorized);

      api.permissionGranted = true;
      await scanner.retryPermission(ScanProfile.lowLatency);
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.scanning);
      expect(api.lastLowLatency, isTrue);
    },
  );

  test(
    'stream errors do not error observe() and idle results are ignored',
    () async {
      final api = FakeFbpApi();
      final scanner = FlutterBluePlusScanner(api);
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
      api.results.addError(StateError('plugin error'));
      api.adapter.addError(StateError('adapter error'));
      await pumpEventQueue();

      expect(obs, isEmpty);
      expect(errors, isEmpty);
    },
  );

  test('stop while unauthorized is a no-op', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    scanner.onPermissionRevoked();
    await pumpEventQueue();
    await scanner.stop(); // must not throw
  });

  test('rapid off-on-off settles unavailable with plugin stopped', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    final statuses = <ScannerStatus>[];
    scanner.status().listen(statuses.add);
    await scanner.start(ScanProfile.balanced);
    api.adapter.add(FbpAdapterState.off);
    api.adapter.add(FbpAdapterState.on);
    api.adapter.add(FbpAdapterState.off);
    await pumpEventQueue();
    expect(statuses.last, ScannerStatus.unavailable);
    expect(api.scanning, isFalse);
  });

  test('overlapping start calls invoke the plugin exactly once', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await Future.wait([
      scanner.start(ScanProfile.balanced),
      scanner.start(ScanProfile.balanced),
    ]);
    expect(api.startCalls, 1);
  });

  test('#32: a filter set before start is applied to the first scan', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await scanner.setRemoteIdFilter({'AA:BB'});
    expect(api.startCalls, 0); // idle: nothing starts
    await scanner.start(ScanProfile.balanced);
    expect(api.lastRemoteIds, ['AA:BB']);
  });

  test('#32: changing the filter mid-scan restarts with the new IDs', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await scanner.start(ScanProfile.lowLatency);
    await scanner.setRemoteIdFilter({'CC:DD'});
    expect(api.startCalls, 2);
    expect(api.scanning, isTrue);
    expect(api.lastRemoteIds, ['CC:DD']);
    expect(api.lastLowLatency, isTrue); // keeps the current profile
  });

  test('#32: clearing the filter restores an unfiltered scan', () async {
    final api = FakeFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await scanner.setRemoteIdFilter({'CC:DD'});
    await scanner.start(ScanProfile.balanced);
    await scanner.setRemoteIdFilter({});
    expect(api.lastRemoteIds, isEmpty);
    expect(api.scanning, isTrue);
  });

  test(
    '#32: permission lost during a filter restart surfaces as unauthorized',
    () async {
      final api = FakeFbpApi();
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);
      await scanner.start(ScanProfile.balanced);
      api.permissionGranted = false;
      await scanner.setRemoteIdFilter({'CC:DD'});
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unauthorized);
    },
  );

  test(
    '#32: adapter off during a filter restart surfaces as unavailable',
    () async {
      final api = FakeFbpApi();
      final scanner = FlutterBluePlusScanner(api);
      final statuses = <ScannerStatus>[];
      scanner.status().listen(statuses.add);
      await scanner.start(ScanProfile.balanced);
      api.adapterPoweredOn = false;
      await scanner.setRemoteIdFilter({'CC:DD'});
      await pumpEventQueue();
      expect(statuses.last, ScannerStatus.unavailable);
    },
  );

  test('dispose during in-flight operation does not throw', () async {
    final api = _BlockingFbpApi();
    final scanner = FlutterBluePlusScanner(api);
    await scanner.start(ScanProfile.balanced);
    final stopping = scanner.stop(); // parked inside stopScan
    final disposing = scanner.dispose();
    api.stopCompleter.complete();
    await stopping;
    await disposing;
  });
}
