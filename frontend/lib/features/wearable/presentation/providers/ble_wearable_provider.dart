import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frontend/features/profile/presentation/providers/user_profile_provider.dart';

/// Parse payload standar BLE Heart Rate Measurement (0x2A37).
int? parseHeartRateMeasurement(List<int> value) {
  if (value.length < 2) return null;
  final is16Bit = (value[0] & 0x01) != 0;
  final bpm = is16Bit
      ? (value.length >= 3 ? (value[1] | (value[2] << 8)) : null)
      : value[1];
  if (bpm == null || bpm < 30 || bpm > 220) return null;
  return bpm;
}

/// Parse langkah harian dari karakteristik Mi Band/Amazfit (0x0007) bila tersedia.
int? parseHuamiSteps(List<int> value) {
  if (value.length < 5) return null;
  final steps = value[1] | (value[2] << 8) | (value[3] << 16) | (value[4] << 24);
  if (steps < 0 || steps > 200000) return null;
  return steps;
}

class BleDeviceItem {
  final String id;
  final String name;
  final int rssi;
  final BluetoothDevice device;

  const BleDeviceItem({
    required this.id,
    required this.name,
    required this.rssi,
    required this.device,
  });
}

class BleWearableState {
  final bool isScanning;
  final bool isConnecting;
  final bool isConnected;
  final String? deviceName;
  final int? heartRate;
  final int? dailySteps;
  final List<BleDeviceItem> devices;
  final String? error;

  const BleWearableState({
    this.isScanning = false,
    this.isConnecting = false,
    this.isConnected = false,
    this.deviceName,
    this.heartRate,
    this.dailySteps,
    this.devices = const [],
    this.error,
  });

  BleWearableState copyWith({
    bool? isScanning,
    bool? isConnecting,
    bool? isConnected,
    String? deviceName,
    int? heartRate,
    int? dailySteps,
    List<BleDeviceItem>? devices,
    String? error,
    bool clearError = false,
    bool clearDevice = false,
  }) {
    return BleWearableState(
      isScanning: isScanning ?? this.isScanning,
      isConnecting: isConnecting ?? this.isConnecting,
      isConnected: isConnected ?? this.isConnected,
      deviceName: clearDevice ? null : (deviceName ?? this.deviceName),
      heartRate: clearDevice ? null : (heartRate ?? this.heartRate),
      dailySteps: clearDevice ? null : (dailySteps ?? this.dailySteps),
      devices: devices ?? this.devices,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

final bleWearableProvider =
    NotifierProvider<BleWearableNotifier, BleWearableState>(
  BleWearableNotifier.new,
);

class BleWearableNotifier extends Notifier<BleWearableState> {
  static final Guid _hrService = Guid('180d');
  static final Guid _hrChar = Guid('2a37');
  static final Guid _huamiService = Guid('fee0');
  static final Guid _huamiStepsChar =
      Guid('00000007-0000-3512-2118-0009af100700');

  BluetoothDevice? _connectedDevice;
  StreamSubscription<List<ScanResult>>? _scanSub;
  StreamSubscription<BluetoothConnectionState>? _connSub;
  StreamSubscription<List<int>>? _hrSub;
  StreamSubscription<List<int>>? _stepsSub;

  @override
  BleWearableState build() {
    ref.onDispose(_cleanupSubscriptions);
    return const BleWearableState();
  }

  Future<void> startScan() async {
    await _scanSub?.cancel();
    state = state.copyWith(isScanning: true, devices: [], clearError: true);

    try {
      final supported = await FlutterBluePlus.isSupported;
      if (!supported) {
        state = state.copyWith(
          isScanning: false,
          error: 'Perangkat ini tidak mendukung Bluetooth Low Energy (BLE).',
        );
        return;
      }

      final adapterState = await FlutterBluePlus.adapterState.first;
      if (adapterState != BluetoothAdapterState.on) {
        state = state.copyWith(
          isScanning: false,
          error: 'Aktifkan Bluetooth terlebih dahulu untuk mencari smartwatch.',
        );
        return;
      }

      final systemDevices = await FlutterBluePlus.systemDevices([_hrService]);
      final initialItems = <BleDeviceItem>[
        for (final d in systemDevices)
          BleDeviceItem(
            id: d.remoteId.str,
            name: d.platformName.isNotEmpty
                ? '${d.platformName} (Sistem)'
                : 'Perangkat Sistem (${d.remoteId.str})',
            rssi: 0,
            device: d,
          ),
      ];
      if (initialItems.isNotEmpty) {
        state = state.copyWith(devices: initialItems);
      }

      _scanSub = FlutterBluePlus.scanResults.listen((results) {
        final seen = <String>{for (final d in initialItems) d.id};
        final items = <BleDeviceItem>[...initialItems];
        for (final r in results) {
          final id = r.device.remoteId.str;
          if (!seen.add(id)) continue;
          final name = r.device.platformName.isNotEmpty
              ? r.device.platformName
              : (r.advertisementData.advName.isNotEmpty
                  ? r.advertisementData.advName
                  : 'Perangkat BLE ($id)');
          items.add(BleDeviceItem(
            id: id,
            name: name,
            rssi: r.rssi,
            device: r.device,
          ));
        }
        items.sort((a, b) => b.rssi.compareTo(a.rssi));
        state = state.copyWith(devices: items);
      });

      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 6));
      if (state.isScanning) {
        state = state.copyWith(isScanning: false);
      }
    } catch (e) {
      state = state.copyWith(
        isScanning: false,
        error: 'Gagal memindai perangkat BLE: $e',
      );
    }
  }

  Future<void> connect(BleDeviceItem item) async {
    await FlutterBluePlus.stopScan();
    await _scanSub?.cancel();
    state = state.copyWith(
      isScanning: false,
      isConnecting: true,
      clearError: true,
    );

    try {
      await item.device.connect(
        timeout: const Duration(seconds: 25),
        mtu: null,
      );
      _connectedDevice = item.device;

      await _connSub?.cancel();
      _connSub = item.device.connectionState.listen((connState) {
        if (connState == BluetoothConnectionState.disconnected) {
          _handleDisconnected();
        }
      });

      final services = await item.device.discoverServices();
      var subscribedAny = false;

      for (final service in services) {
        if (service.uuid == _hrService) {
          for (final char in service.characteristics) {
            if (char.uuid == _hrChar) {
              await char.setNotifyValue(true);
              await _hrSub?.cancel();
              _hrSub = char.lastValueStream.listen((value) {
                final bpm = parseHeartRateMeasurement(value);
                if (bpm != null) {
                  state = state.copyWith(heartRate: bpm);
                }
              });
              subscribedAny = true;
            }
          }
        } else if (service.uuid == _huamiService) {
          for (final char in service.characteristics) {
            if (char.uuid == _huamiStepsChar) {
              try {
                final initial = await char.read();
                final steps = parseHuamiSteps(initial);
                if (steps != null) state = state.copyWith(dailySteps: steps);
              } catch (_) {}
              if (char.properties.notify) {
                await char.setNotifyValue(true);
                await _stepsSub?.cancel();
                _stepsSub = char.lastValueStream.listen((value) {
                  final steps = parseHuamiSteps(value);
                  if (steps != null) state = state.copyWith(dailySteps: steps);
                });
              }
              subscribedAny = true;
            }
          }
        }
      }

      state = state.copyWith(
        isConnecting: false,
        isConnected: true,
        deviceName: item.name,
        error: subscribedAny
            ? null
            : 'Terhubung ke ${item.name}, namun layanan Heart Rate (0x180D) tidak ditemukan. Detak jantung/langkah bisa diisi manual.',
      );
      ref.read(userProfileProvider.notifier).setWearableConnected(true);
    } catch (e) {
      final msg = e.toString().toLowerCase().contains('timeout')
          ? 'Koneksi ke ${item.name} timeout. Pastikan smartwatch tidak sedang terhubung eksklusif ke aplikasi lain (Mi Fitness/Zepp/Wear OS) atau aktifkan mode "Heart Rate Broadcast / Discoverable" di jam.'
          : 'Gagal menghubungkan ke ${item.name}: $e';
      state = state.copyWith(
        isConnecting: false,
        isConnected: false,
        error: msg,
      );
    }
  }

  Future<void> disconnect() async {
    await _cleanupSubscriptions();
    try {
      await _connectedDevice?.disconnect();
    } catch (_) {}
    _connectedDevice = null;
    _handleDisconnected();
  }

  void _handleDisconnected() {
    state = state.copyWith(
      isConnected: false,
      isConnecting: false,
      clearDevice: true,
    );
    ref.read(userProfileProvider.notifier).setWearableConnected(false);
  }

  Future<void> _cleanupSubscriptions() async {
    await _scanSub?.cancel();
    await _connSub?.cancel();
    await _hrSub?.cancel();
    await _stepsSub?.cancel();
  }
}
