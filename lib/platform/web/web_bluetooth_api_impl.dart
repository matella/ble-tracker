import 'dart:async';

import 'package:flutter_web_bluetooth/flutter_web_bluetooth.dart';

import 'web_bluetooth_api.dart';

/// Real implementation over package:flutter_web_bluetooth.
///
/// Web Bluetooth exposes RSSI via `watchAdvertisements()` events, not a
/// direct read — [readRssi] consumes the latest advertisement RSSI seen for
/// a device so a device that stops advertising eventually goes stale (FR-12)
/// instead of replaying a cached value forever. Advertisement watching
/// requires Chromium >= 111 with no flag.
class WebBluetoothApiImpl implements WebBluetoothApi {
  final Map<String, BluetoothDevice> _devices = {};
  final Map<String, double> _latestRssi = {};
  final Map<String, StreamSubscription<AdvertisementReceivedEvent>> _adSubs =
      {};

  @override
  bool get isSupported => FlutterWebBluetooth.instance.isBluetoothApiSupported;

  @override
  List<String> get pairedDeviceIds => _devices.keys.toList();

  @override
  Future<String?> requestDevice() async {
    final BluetoothDevice device;
    try {
      device = await FlutterWebBluetooth.instance.requestDevice(
        RequestOptionsBuilder.acceptAllDevices(),
      );
    } on Object {
      // User cancelled the browser chooser (NotFoundError) or permission
      // prompt was dismissed — treat as a clean cancellation.
      return null;
    }
    _devices[device.id] = device;
    await _adSubs.remove(device.id)?.cancel();
    _adSubs[device.id] = device.advertisements.listen((event) {
      final rssi = event.rssi;
      if (rssi != null) _latestRssi[device.id] = rssi.toDouble();
    });
    await device.watchAdvertisements();
    return device.id;
  }

  @override
  Future<double?> readRssi(String deviceId) async =>
      _latestRssi.remove(deviceId);

  @override
  Future<String?> deviceName(String deviceId) async =>
      _devices[deviceId]?.name;
}
