import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';

class BluetoothDevice {
  final String macAddress;
  final String name;
  final bool isConnected;

  BluetoothDevice({required this.macAddress, required this.name, required this.isConnected});
}

class BluetoothService {
  /// Checks if Bluetooth is powered on
  Future<bool> isBluetoothEnabled() async {
    if (!Platform.isLinux) return true; // Mock for Windows/Mac
    
    try {
      final result = await Process.run('bluetoothctl', ['show']);
      return result.stdout.toString().contains('Powered: yes');
    } catch (e) {
      debugPrint('Error checking Bluetooth status: $e');
      return false;
    }
  }

  /// Turns Bluetooth on or off
  Future<void> setBluetoothEnabled(bool enable) async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Setting Bluetooth to $enable');
      return;
    }
    
    try {
      await Process.run('bluetoothctl', ['power', enable ? 'on' : 'off']);
    } catch (e) {
      debugPrint('Error setting Bluetooth status: $e');
    }
  }

  /// Retrieves paired/known devices
  Future<List<BluetoothDevice>> getPairedDevices() async {
    if (!Platform.isLinux) {
      return [
        BluetoothDevice(macAddress: '00:11:22:33:44', name: 'Wireless Headphones', isConnected: true),
        BluetoothDevice(macAddress: 'AA:BB:CC:DD:EE', name: 'Magic Mouse', isConnected: false),
      ];
    }
    
    try {
      final result = await Process.run('bluetoothctl', ['devices']);
      if (result.exitCode != 0) return [];

      final lines = LineSplitter.split(result.stdout.toString());
      final devices = <BluetoothDevice>[];

      for (var line in lines) {
        // Format: Device MAC Name
        if (line.startsWith('Device ')) {
          final parts = line.split(' ');
          if (parts.length >= 3) {
            final mac = parts[1];
            final name = parts.sublist(2).join(' ');
            
            // Check if connected
            final infoResult = await Process.run('bluetoothctl', ['info', mac]);
            final isConnected = infoResult.stdout.toString().contains('Connected: yes');

            devices.add(BluetoothDevice(macAddress: mac, name: name, isConnected: isConnected));
          }
        }
      }
      
      return devices;
    } catch (e) {
      debugPrint('Error getting paired devices: $e');
      return [];
    }
  }

  /// Connects to a specific device
  Future<bool> connectToDevice(String macAddress) async {
    if (!Platform.isLinux) return true;
    
    try {
      // Before connecting, it's a good practice to try pairing and trusting it
      await Process.run('bluetoothctl', ['pair', macAddress]);
      await Process.run('bluetoothctl', ['trust', macAddress]);
      final result = await Process.run('bluetoothctl', ['connect', macAddress]);
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('Error connecting to Bluetooth device: \$e');
      return false;
    }
  }

  /// Disconnects from a specific device
  Future<bool> disconnectDevice(String macAddress) async {
    if (!Platform.isLinux) return true;
    
    try {
      final result = await Process.run('bluetoothctl', ['disconnect', macAddress]);
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('Error disconnecting Bluetooth device: \$e');
      return false;
    }
  }

  /// Forgets (removes) a specific device
  Future<bool> forgetDevice(String macAddress) async {
    if (!Platform.isLinux) return true;
    
    try {
      final result = await Process.run('bluetoothctl', ['remove', macAddress]);
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('Error removing Bluetooth device: \$e');
      return false;
    }
  }

  /// Starts scanning for devices for 5 seconds
  Future<void> startScan() async {
    if (!Platform.isLinux) return;
    
    try {
      // Using timeout to run the scan command and terminate it cleanly after 5 seconds
      await Process.run('timeout', ['5', 'bluetoothctl', 'scan', 'on']);
    } catch (e) {
      debugPrint('Error scanning Bluetooth devices: \$e');
    }
  }
}
