import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';

import '../services/wifi_service.dart';
import '../services/bluetooth_service.dart';
import '../services/volume_service.dart';
import '../services/brightness_service.dart';
import '../services/battery_service.dart';

class SystemControlsProvider extends ChangeNotifier {
  final WifiService _wifiService = WifiService();
  final BluetoothService _bluetoothService = BluetoothService();
  final VolumeService _volumeService = VolumeService();
  final BrightnessService _brightnessService = BrightnessService();
  final BatteryService _batteryService = BatteryService();

  bool _isWifiEnabled = false;
  String? _currentWifiSsid;
  List<WifiNetwork> _wifiNetworks = [];

  bool _isBluetoothEnabled = false;
  List<BluetoothDevice> _bluetoothDevices = [];

  double _volumeLevel = 0.5;
  bool _isMuted = false;

  double _brightnessLevel = 0.8;

  BatteryInfo _batteryInfo = BatteryInfo(percentage: 100, isCharging: true, hasBattery: false);

  Timer? _refreshTimer;

  bool get isWifiEnabled => _isWifiEnabled;
  String? get currentWifiSsid => _currentWifiSsid;
  List<WifiNetwork> get wifiNetworks => _wifiNetworks;

  bool get isBluetoothEnabled => _isBluetoothEnabled;
  List<BluetoothDevice> get bluetoothDevices => _bluetoothDevices;

  double get volumeLevel => _volumeLevel;
  bool get isMuted => _isMuted;

  double get brightnessLevel => _brightnessLevel;

  BatteryInfo get batteryInfo => _batteryInfo;

  SystemControlsProvider() {
    _init();
    // Periodically refresh states
    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) => refreshAll());
  }

  Future<void> _init() async {
    await refreshAll();
  }

  Future<void> refreshAll() async {
    await Future.wait([
      _refreshWifiStatus(),
      _refreshBluetoothStatus(),
      _refreshVolumeStatus(),
      _refreshBrightnessStatus(),
      _refreshBatteryStatus(),
    ]);
    notifyListeners();
  }

  Future<void> _refreshBatteryStatus() async {
    _batteryInfo = await _batteryService.getBatteryInfo();
  }

  // --- Wi-Fi ---
  Future<void> _refreshWifiStatus() async {
    _isWifiEnabled = await _wifiService.isWifiEnabled();
    if (_isWifiEnabled) {
      _currentWifiSsid = await _wifiService.getCurrentSsid();
    } else {
      _currentWifiSsid = null;
    }
  }

  Future<void> scanWifi() async {
    if (!_isWifiEnabled) return;
    _wifiNetworks = await _wifiService.scanNetworks();
    notifyListeners();
  }

  Future<void> setWifiEnabled(bool enabled) async {
    _isWifiEnabled = enabled;
    notifyListeners();
    await _wifiService.setWifiEnabled(enabled);
    if (!enabled) {
      _wifiNetworks.clear();
      _currentWifiSsid = null;
    } else {
      await Future.delayed(const Duration(seconds: 2));
      await scanWifi();
    }
    await _refreshWifiStatus();
    notifyListeners();
  }

  Future<bool> connectWifi(String ssid, String password) async {
    final success = await _wifiService.connectToNetwork(ssid, password);
    if (success) {
      await Future.delayed(const Duration(seconds: 2));
      await _refreshWifiStatus();
      notifyListeners();
    }
    return success;
  }

  Future<void> disconnectWifi() async {
    final success = await _wifiService.disconnectFromNetwork();
    if (success) {
      _currentWifiSsid = null;
      notifyListeners();
    }
  }

  Future<void> forgetWifi(String ssid) async {
    await _wifiService.forgetNetwork(ssid);
    if (_currentWifiSsid == ssid) {
      _currentWifiSsid = null;
      notifyListeners();
    }
  }

  // --- Bluetooth ---
  Future<void> _refreshBluetoothStatus() async {
    _isBluetoothEnabled = await _bluetoothService.isBluetoothEnabled();
  }

  Future<void> scanBluetooth() async {
    if (!_isBluetoothEnabled) return;
    // Fast fetch existing
    _bluetoothDevices = await _bluetoothService.getPairedDevices();
    notifyListeners();
    // Start background scan to find new ones
    await _bluetoothService.startScan();
    // Fetch again with new devices
    _bluetoothDevices = await _bluetoothService.getPairedDevices();
    notifyListeners();
  }

  Future<void> setBluetoothEnabled(bool enabled) async {
    _isBluetoothEnabled = enabled;
    notifyListeners();
    await _bluetoothService.setBluetoothEnabled(enabled);
    if (!enabled) {
      _bluetoothDevices.clear();
    } else {
      await Future.delayed(const Duration(seconds: 1));
      await scanBluetooth();
    }
    await _refreshBluetoothStatus();
    notifyListeners();
  }

  Future<bool> connectBluetoothDevice(String macAddress) async {
    final success = await _bluetoothService.connectToDevice(macAddress);
    if (success) {
      await scanBluetooth();
    }
    return success;
  }

  Future<void> disconnectBluetoothDevice(String macAddress) async {
    await _bluetoothService.disconnectDevice(macAddress);
    await scanBluetooth();
  }

  Future<void> forgetBluetoothDevice(String macAddress) async {
    await _bluetoothService.forgetDevice(macAddress);
    await scanBluetooth();
  }

  // --- Volume ---
  Future<void> _refreshVolumeStatus() async {
    _volumeLevel = await _volumeService.getVolume();
    _isMuted = await _volumeService.isMuted();
  }

  Future<void> setVolume(double level) async {
    _volumeLevel = level;
    notifyListeners();
    await _volumeService.setVolume(level);
    _isMuted = await _volumeService.isMuted();
    notifyListeners();
  }

  Future<void> toggleMute() async {
    await _volumeService.toggleMute();
    await _refreshVolumeStatus();
    notifyListeners();
  }

  // --- Brightness ---
  Future<void> _refreshBrightnessStatus() async {
    _brightnessLevel = await _brightnessService.getBrightness();
  }

  Future<void> setBrightness(double level) async {
    _brightnessLevel = level;
    notifyListeners();
    await _brightnessService.setBrightness(level);
  }

  // --- Display (Dual Monitor) ---
  String _displayMode = 'extend'; // Default to Extend (Uzat)
  
  String get displayMode => _displayMode;

  Future<void> setDisplayMode(String mode) async {
    _displayMode = mode;
    notifyListeners();
    
    if (Platform.isLinux) {
      try {
         await Process.run('sh', ['-c', '''
           OUTS=\$(wlr-randr | grep "^[^ ]" | awk '{print \$1}')
           OUT1=\$(echo "\$OUTS" | sed -n '1p')
           OUT2=\$(echo "\$OUTS" | sed -n '2p')
           
           if [ -z "\$OUT2" ]; then exit 0; fi
           
           case "$mode" in
             "pc_only")
               wlr-randr --output "\$OUT1" --on --output "\$OUT2" --off
               ;;
             "duplicate")
               wlr-randr --output "\$OUT1" --on --pos 0,0 --output "\$OUT2" --on --pos 0,0
               ;;
             "extend")
               wlr-randr --output "\$OUT1" --on --pos 0,0 --output "\$OUT2" --on --pos 1920,0
               ;;
             "second_only")
               wlr-randr --output "\$OUT1" --off --output "\$OUT2" --on --pos 0,0
               ;;
           esac
         ''']);
      } catch (e) {
        debugPrint('Failed to set display mode: $e');
      }
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }
}
