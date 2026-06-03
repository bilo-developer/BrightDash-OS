import 'dart:io';
import 'package:flutter/foundation.dart';

class BrightnessService {
  /// We attempt to read from sysfs backlights. 
  /// Find the first available backlight device.
  Future<String?> _getBacklightDevice() async {
    try {
      final dir = Directory('/sys/class/backlight');
      if (await dir.exists()) {
        final list = await dir.list().toList();
        if (list.isNotEmpty) {
          return list.first.path;
        }
      }
    } catch (e) {
      debugPrint('Error finding backlight device: $e');
    }
    return null;
  }

  /// Gets current brightness level (0.0 to 1.0)
  Future<double> getBrightness() async {
    if (!Platform.isLinux) return 0.8; // Mock
    
    try {
      final device = await _getBacklightDevice();
      if (device == null) return 1.0;

      final maxFile = File('$device/max_brightness');
      final currentFile = File('$device/brightness');

      if (await maxFile.exists() && await currentFile.exists()) {
        final maxVal = double.parse(await maxFile.readAsString());
        final currentVal = double.parse(await currentFile.readAsString());

        if (maxVal > 0) {
          return currentVal / maxVal;
        }
      }
      return 1.0;
    } catch (e) {
      debugPrint('Error getting brightness: $e');
      return 1.0;
    }
  }

  /// Sets brightness level (0.0 to 1.0)
  Future<void> setBrightness(double level) async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Setting brightness to $level');
      return;
    }
    
    try {
      // NOTE: Writing to /sys/class/backlight/*/brightness usually requires root privileges or udev rules.
      // Another option is to use `brightnessctl` if installed. We will try brightnessctl first.
      
      final result = await Process.run('brightnessctl', ['set', '${(level * 100).toInt()}%']);
      if (result.exitCode != 0) {
        debugPrint('brightnessctl failed, attempting sysfs write (might need root/udev)');
        
        final device = await _getBacklightDevice();
        if (device != null) {
          final maxFile = File('$device/max_brightness');
          if (await maxFile.exists()) {
            final maxVal = double.parse(await maxFile.readAsString());
            final targetVal = (maxVal * level).toInt();
            
            final currentFile = File('$device/brightness');
            await currentFile.writeAsString(targetVal.toString());
          }
        }
      }
    } catch (e) {
      debugPrint('Error setting brightness: $e');
    }
  }
}
