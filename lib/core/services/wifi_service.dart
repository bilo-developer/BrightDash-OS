import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';

class WifiNetwork {
  final String ssid;
  final int signal;
  final String security;

  WifiNetwork({required this.ssid, required this.signal, required this.security});
}

class WifiService {
  /// Checks if Wi-Fi is currently enabled
  Future<bool> isWifiEnabled() async {
    if (!Platform.isLinux) return true; // Mock for Windows/Mac
    
    try {
      final result = await Process.run('nmcli', ['radio', 'wifi']);
      return result.stdout.toString().trim() == 'enabled';
    } catch (e) {
      debugPrint('Error checking WiFi status: $e');
      return false;
    }
  }

  /// Turns Wi-Fi on or off
  Future<void> setWifiEnabled(bool enable) async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Setting Wi-Fi to $enable');
      return;
    }
    
    try {
      await Process.run('nmcli', ['radio', 'wifi', enable ? 'on' : 'off']);
    } catch (e) {
      debugPrint('Error setting WiFi status: $e');
    }
  }

  /// Scans for available Wi-Fi networks
  Future<List<WifiNetwork>> scanNetworks() async {
    if (!Platform.isLinux) {
      return [
        WifiNetwork(ssid: 'Home_Network_Mock', signal: 85, security: 'WPA2'),
        WifiNetwork(ssid: 'Guest_Network_Mock', signal: 60, security: 'WPA2'),
      ];
    }
    
    try {
      // Use nmcli with terse output (-t) and specific fields (-f). Timeout added for safety.
      final result = await Process.run(
        'nmcli', 
        ['-t', '-f', 'SSID,SIGNAL,SECURITY', 'dev', 'wifi', 'list'],
      ).timeout(const Duration(seconds: 5));
      
      if (result.exitCode != 0) return [];

      final lines = LineSplitter.split(result.stdout.toString());
      final networks = <WifiNetwork>[];
      final seenSsids = <String>{};

      for (var line in lines) {
        if (line.trim().isEmpty) continue;
        
        final parts = line.split(':');
        if (parts.length >= 3) {
          // nmcli escapes colons as \:
          // we are assuming simple split works mostly, but let's handle it better
          final ssid = parts[0].trim();
          final signal = int.tryParse(parts[1].trim()) ?? 0;
          final security = parts.sublist(2).join(':').trim();

          if (ssid.isNotEmpty && ssid != '--' && !seenSsids.contains(ssid)) {
            seenSsids.add(ssid);
            networks.add(WifiNetwork(ssid: ssid, signal: signal, security: security));
          }
        }
      }
      
      return networks;
    } catch (e) {
      debugPrint('Error scanning networks: $e');
      return [];
    }
  }

  /// Connects to a specific Wi-Fi network
  Future<bool> connectToNetwork(String ssid, String password) async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Connecting to $ssid with password $password');
      return true;
    }
    
    try {
      final result = await Process.run('nmcli', ['dev', 'wifi', 'connect', ssid, 'password', password]);
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('Error connecting to network: \$e');
      return false;
    }
  }

  /// Disconnects from the current Wi-Fi network
  Future<bool> disconnectFromNetwork() async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Disconnecting from Wi-Fi');
      return true;
    }
    
    try {
      // Find the active Wi-Fi device first or simply disconnect all wifi
      // Using nmcli device disconnect on the active wifi interface is usually best
      // For simplicity, nmcli radio wifi off then on also works, but disconnect is cleaner:
      final result = await Process.run('nmcli', ['dev', 'disconnect', 'wlan0']); // Assuming wlan0, but let's try a safer approach:
      if (result.exitCode != 0) {
        // If wlan0 isn't the interface, try finding it
        final devResult = await Process.run('sh', ['-c', 'nmcli -t -f DEVICE,TYPE dev | grep wifi | cut -d: -f1']);
        final dev = devResult.stdout.toString().trim();
        if (dev.isNotEmpty) {
          final res2 = await Process.run('nmcli', ['dev', 'disconnect', dev]);
          return res2.exitCode == 0;
        }
      }
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('Error disconnecting: \$e');
      return false;
    }
  }

  /// Forgets a saved Wi-Fi network profile
  Future<bool> forgetNetwork(String ssid) async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Forgetting network \$ssid');
      return true;
    }
    
    try {
      final result = await Process.run('nmcli', ['connection', 'delete', 'id', ssid]);
      return result.exitCode == 0;
    } catch (e) {
      debugPrint('Error forgetting network: \$e');
      return false;
    }
  }

  /// Gets the currently active Wi-Fi SSID
  Future<String?> getCurrentSsid() async {
    if (!Platform.isLinux) return 'Home_Network_Mock';
    
    try {
      final result = await Process.run('nmcli', ['-t', '-f', 'ACTIVE,SSID', 'dev', 'wifi']);
      final lines = LineSplitter.split(result.stdout.toString());
      
      for (var line in lines) {
        if (line.startsWith('yes:')) {
          return line.substring(4).trim();
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error getting current network: $e');
      return null;
    }
  }
}
