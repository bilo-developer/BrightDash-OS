import 'dart:io';
import 'package:flutter/foundation.dart';

class VolumeService {
  /// Gets current volume level (0.0 to 1.0)
  Future<double> getVolume() async {
    if (!Platform.isLinux) return 0.5; // Mock
    
    try {
      final result = await Process.run('wpctl', ['get-volume', '@DEFAULT_AUDIO_SINK@']);
      final output = result.stdout.toString().trim();
      
      // Output format: Volume: 0.50
      if (output.startsWith('Volume:')) {
        final valStr = output.replaceAll('Volume:', '').trim().split(' ')[0];
        return double.tryParse(valStr) ?? 0.0;
      }
      return 0.0;
    } catch (e) {
      debugPrint('Error getting volume: $e');
      return 0.0;
    }
  }

  /// Sets volume level (0.0 to 1.0)
  Future<void> setVolume(double level) async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Setting volume to $level');
      return;
    }
    
    try {
      // wpctl set-volume expects value like 0.5 or 50%
      final formattedLevel = level.toStringAsFixed(2);
      await Process.run('wpctl', ['set-volume', '@DEFAULT_AUDIO_SINK@', formattedLevel]);
    } catch (e) {
      debugPrint('Error setting volume: $e');
    }
  }

  /// Checks if audio is muted
  Future<bool> isMuted() async {
    if (!Platform.isLinux) return false;
    
    try {
      final result = await Process.run('wpctl', ['get-volume', '@DEFAULT_AUDIO_SINK@']);
      final output = result.stdout.toString().trim();
      return output.contains('[MUTED]');
    } catch (e) {
      return false;
    }
  }

  /// Toggles mute status
  Future<void> toggleMute() async {
    if (!Platform.isLinux) {
      debugPrint('Mock: Toggling mute');
      return;
    }
    
    try {
      await Process.run('wpctl', ['set-mute', '@DEFAULT_AUDIO_SINK@', 'toggle']);
    } catch (e) {
      debugPrint('Error toggling mute: $e');
    }
  }
}
