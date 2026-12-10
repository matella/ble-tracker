import 'dart:async';

import 'package:ble_tracker/domain/key_value_store.dart';
import 'package:ble_tracker/domain/persistent_device_registry.dart';
import 'package:ble_tracker/domain/types.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeStore implements KeyValueStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

class _FailingStore implements KeyValueStore {
  bool failWrites = true;
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async {
    if (failWrites) throw StateError('disk full');
    data[key] = value;
  }
}

/// Every `read()` call gets its own [Completer], resolved manually by the
/// test — lets a test control exactly when a pending initial `_load()`
/// resolves relative to other concurrent operations.
class _SequencedReadStore implements KeyValueStore {
  final Map<String, String> data = {};
  final pending = <Completer<String?>>[];

  @override
  Future<String?> read(String key) {
    final completer = Completer<String?>();
    pending.add(completer);
    return completer.future;
  }

  @override
  Future<void> write(String key, String value) async => data[key] = value;
}

class _ThrowingReadStore implements KeyValueStore {
  @override
  Future<String?> read(String key) async => throw StateError('disk error');
  @override
  Future<void> write(String key, String value) async {}
}

RegisteredDevice dev(String id, {bool tracking = true}) => RegisteredDevice(
  id: id,
  name: 'name-$id',
  type: DeviceType.tag,
  trackingEnabled: tracking,
);

void main() {
  late FakeStore store;
  late PersistentDeviceRegistry registry;

  setUp(() {
    store = FakeStore();
    registry = PersistentDeviceRegistry(store);
  });

  test('watchAll emits current list to new subscribers', () async {
    await registry.register(dev('a'));
    expect(await registry.watchAll().first, [dev('a')]);
  });

  test('register persists and re-registering same id overwrites', () async {
    await registry.register(dev('a'));
    await registry.register(dev('a', tracking: false));
    final list = await registry.watchAll().first;
    expect(list.single.trackingEnabled, false);

    // A fresh registry over the same store sees persisted data.
    final reloaded = PersistentDeviceRegistry(store);
    expect(await reloaded.watchAll().first, list);
  });

  test('setTracking toggles and propagates on the stream', () async {
    await registry.register(dev('a'));
    final events = StreamController<List<RegisteredDevice>>();
    final sub = registry.watchAll().listen(events.add);
    await registry.setTracking('a', false);
    await pumpEventQueue();
    final last = (await events.stream.take(2).toList()).last;
    expect(last.single.trackingEnabled, false);
    await sub.cancel();
  });

  test('rename propagates', () async {
    await registry.register(dev('a'));
    await registry.rename('a', 'Left Earbud');
    expect((await registry.watchAll().first).single.name, 'Left Earbud');
  });

  test('remove deletes from registry and persistence', () async {
    await registry.register(dev('a'));
    await registry.remove('a');
    expect(await registry.watchAll().first, isEmpty);
    expect(await PersistentDeviceRegistry(store).watchAll().first, isEmpty);
  });

  test('mutating an unknown id throws ArgumentError', () async {
    expect(() => registry.setTracking('nope', true), throwsArgumentError);
    expect(() => registry.rename('nope', 'x'), throwsArgumentError);
    expect(() => registry.remove('nope'), throwsArgumentError);
  });

  test('no cap: 1000 devices register and round-trip', () async {
    for (var i = 0; i < 1000; i++) {
      await registry.register(dev('id-$i'));
    }
    expect((await registry.watchAll().first).length, 1000);
    expect(
      (await PersistentDeviceRegistry(store).watchAll().first).length,
      1000,
    );
  });

  test('synchronous listen+cancel does not throw', () async {
    final sub = registry.watchAll().listen((_) {});
    await sub.cancel();
    await pumpEventQueue();
  });

  test('failed write leaves registry state unchanged', () async {
    final failing = _FailingStore();
    final r = PersistentDeviceRegistry(failing);
    await expectLater(r.register(dev('a')), throwsA(isA<StateError>()));
    failing.failWrites = false;
    expect(await r.watchAll().first, isEmpty);
  });

  test('an update that lands while the initial load is still pending is not '
      'dropped (delivered instead of a stale snapshot)', () async {
    final store = _SequencedReadStore();
    final r = PersistentDeviceRegistry(store);

    final events = <List<RegisteredDevice>>[];
    final sub = r.watchAll().listen(events.add);
    await pumpEventQueue();
    // onListen has subscribed to the internal broadcast controller and is
    // now awaiting the initial _load()'s read() — nothing delivered yet.
    expect(store.pending, hasLength(1));
    expect(events, isEmpty);

    // A concurrent register() races the same _load() gate (cache is still
    // unset) and gets its own read().
    final registerDone = r.register(dev('a'));
    await pumpEventQueue();
    expect(store.pending, hasLength(2));

    // Let register()'s load see no prior data, then its save completes —
    // this reaches _controller.add() while the initial load is still
    // pending, so it lands in the onListen buffer rather than `output`.
    store.pending[1].complete(null);
    await registerDone;
    expect(events, isEmpty); // still buffered, not yet delivered

    // Now let the original initial-load read resolve (also no prior data).
    store.pending[0].complete(null);
    await pumpEventQueue();

    // The buffered update wins over the (now stale) empty snapshot.
    expect(events.single, [dev('a')]);
    await sub.cancel();
  });

  test('corrupt store contents are treated as an empty registry, and '
      'register() recovers', () async {
    final corrupt = FakeStore();
    corrupt.data[PersistentDeviceRegistry.storageKey] = 'not json';
    final r = PersistentDeviceRegistry(corrupt);

    expect(await r.watchAll().first, isEmpty);

    await r.register(dev('a'));
    expect(await r.watchAll().first, [dev('a')]);
    // The next successful save overwrote the corrupt raw string.
    expect(await PersistentDeviceRegistry(corrupt).watchAll().first, [
      dev('a'),
    ]);
  });

  test(
    'watchAll surfaces an error from the initial load to subscribers',
    () async {
      final r = PersistentDeviceRegistry(_ThrowingReadStore());
      final errors = <Object>[];
      final sub = r.watchAll().listen((_) {}, onError: errors.add);
      await pumpEventQueue();
      expect(errors.single, isA<StateError>());
      await sub.cancel();
    },
  );

  test(
    'overlapping mutations do not lose each other (no lost update)',
    () async {
      final gated = _GatedWriteStore();
      final r = PersistentDeviceRegistry(gated);
      final first = r.register(dev('a'));
      final second = r.register(dev('b'));
      await pumpEventQueue();
      // The first write is still blocked; the second mutation must wait for it
      // rather than start from the same snapshot.
      expect(gated.writes, 1);

      gated.release();
      await Future.wait([first, second]);
      final list = await r.watchAll().first;
      expect(list.map((d) => d.id), unorderedEquals(['a', 'b']));
    },
  );

  test(
    'a failing mutation rejects its caller but not the ones queued behind',
    () async {
      final gated = _GatedWriteStore(failFirst: true);
      final r = PersistentDeviceRegistry(gated);
      final failing = r.register(dev('a'));
      final next = r.register(dev('b'));
      final failure = expectLater(failing, throwsStateError);
      gated.release();
      await failure;
      await next;
      final list = await r.watchAll().first;
      expect(list.map((d) => d.id), ['b']);
    },
  );
  test(
    'setCalibration persists the reference and clearing removes it',
    () async {
      await registry.register(dev('a'));
      await registry.setCalibration('a', -58);
      expect((await registry.watchAll().first).single.calibratedRssiAt1m, -58);

      await registry.setCalibration('a', null);
      expect(
        (await registry.watchAll().first).single.calibratedRssiAt1m,
        isNull,
      );
    },
  );

  test('setCalibration on an unregistered device throws', () async {
    await expectLater(
      registry.setCalibration('missing', -58),
      throwsArgumentError,
    );
  });

  test(
    'a store written before calibration existed loads without error',
    () async {
      store.data[PersistentDeviceRegistry.storageKey] =
          '[{"id":"a","name":"A","type":"tag","trackingEnabled":true}]';
      final list = await PersistentDeviceRegistry(store).watchAll().first;
      expect(list.single.id, 'a');
      expect(list.single.calibratedRssiAt1m, isNull);
    },
  );

  test('cancelling watchAll while initial load is pending does not throw',
      () async {
    final store1 = _SequencedReadStore();
    final r1 = PersistentDeviceRegistry(store1);
    final sub1 = r1.watchAll().listen((_) {});
    await pumpEventQueue();
    await sub1.cancel();
    store1.pending[0].complete(null);
    await pumpEventQueue();

    final store2 = _SequencedReadStore();
    final r2 = PersistentDeviceRegistry(store2);
    final sub2 = r2.watchAll().listen((_) {});
    await pumpEventQueue();
    await sub2.cancel();
    store2.pending[0].completeError(StateError('boom'));
    await pumpEventQueue();
  });
}

/// Write blocks until [release] is called; the first write can be made to fail.
class _GatedWriteStore implements KeyValueStore {
  _GatedWriteStore({this.failFirst = false});

  final bool failFirst;
  final Map<String, String> data = {};
  final _gate = Completer<void>();
  int writes = 0;

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async {
    writes++;
    await _gate.future;
    if (failFirst && writes == 1) throw StateError('disk full');
    data[key] = value;
  }

  void release() {
    if (!_gate.isCompleted) _gate.complete();
  }
}
