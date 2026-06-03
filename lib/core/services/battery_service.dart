import 'dart:io';
import 'package:flutter/foundation.dart';

class BatteryInfo {
  final int percentage;
  final bool isCharging;
  final bool hasBattery;

  BatteryInfo({
    required this.percentage,
    required this.isCharging,
    required this.hasBattery,
  });
}

class BatteryService {
  /// Reads battery capacity and status directly from Linux sysfs
  Future<BatteryInfo> getBatteryInfo() async {
    if (!Platform.isLinux) {
      // Mock for Windows/Mac testing
      return BatteryInfo(percentage: 85, isCharging: false, hasBattery: true);
    }

    try {
      final powerSupplyDir = Directory('/sys/class/power_supply');
      if (!await powerSupplyDir.exists()) {
        return BatteryInfo(percentage: 100, isCharging: true, hasBattery: false);
      }

      final entities = powerSupplyDir.listSync();
      File? capacityFile;
      File? statusFile;

      // Find the first battery directory (usually BAT0 or BAT1)
      for (final entity in entities) {
        if (entity is Directory && entity.path.split(Platform.pathSeparator).last.startsWith('BAT')) {
          capacityFile = File('\${entity.path}/capacity');
          statusFile = File('\${entity.path}/status');
          break;
        }
      }

      if (capacityFile != null && statusFile != null) {
        if (await capacityFile.exists() && await statusFile.exists()) {
          final capacityStr = (await capacityFile.readAsString()).trim();
          final statusStr = (await statusFile.readAsString()).trim();

          final percentage = int.tryParse(capacityStr) ?? 100;
          final isCharging = statusStr == 'Charging' || statusStr == 'Full';

          return BatteryInfo(
            percentage: percentage.clamp(0, 100),
            isCharging: isCharging,
            hasBattery: true,
          );
        }
      }

      // No battery found (e.g., desktop PC)
      return BatteryInfo(percentage: 100, isCharging: true, hasBattery: false);
    } catch (e) {
      debugPrint('Error getting battery info: \$e');
      return BatteryInfo(percentage: 100, isCharging: true, hasBattery: false);
    }
  }
}
