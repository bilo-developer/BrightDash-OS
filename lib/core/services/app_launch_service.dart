import 'dart:io';
import 'package:flutter/foundation.dart';

import 'process_manager_service.dart';

/// Service responsible for launching external applications.
///
/// SYSTEM-LEVEL LAUNCHING LOGIC:
/// On Windows: Uses Process.start with detached mode.
/// On Linux: Optionally wraps launches with Firejail for sandboxing.
///
/// SECURITY:
/// - Checks whitelist/blacklist before launching.
/// - Registers launched processes with ProcessManagerService.
class AppLaunchService {
  /// Whether to use Firejail sandboxing on Linux.
  static bool useSandbox = true;

  /// Callback for whitelist check — set by the UI layer.
  /// Returns true if the app is allowed to launch.
  static bool Function(String executablePath)? isAllowedCheck;

  /// Callback for blocked app notification.
  static void Function(String appName)? onBlockedApp;

  /// Launches the application at [executablePath].
  ///
  /// Returns `true` if the launch was initiated successfully.
  /// Returns `false` if blocked by whitelist or launch failed.
  static Future<bool> launch(String executablePath, {String? appName}) async {
    // Check whitelist/blacklist if configured.
    if (isAllowedCheck != null && !isAllowedCheck!(executablePath)) {
      debugPrint('BLOCKED by security policy: $executablePath');
      onBlockedApp?.call(appName ?? executablePath);
      return false;
    }

    try {
      if (Platform.isLinux) {
        return await _launchLinux(executablePath, appName: appName);
      } else if (Platform.isWindows) {
        return await _launchWindows(executablePath, appName: appName);
      }
      return false;
    } catch (e) {
      debugPrint('Failed to launch $executablePath: $e');
      return false;
    }
  }

  // ─── Linux Implementation ──────────────────────────────────────────────────

  static Future<bool> _launchLinux(
    String executablePath, {
    String? appName,
  }) async {
    try {
      Process process;
      
      // Clean up executable path (remove %U, %F, etc. from .desktop files)
      String cleanExec = executablePath.replaceAll(RegExp(r'%[UuFf]'), '').trim();
      
      // Inject --disable-gpu for Vivaldi/Chromium to prevent compositor crashes on Wayland VMs
      if (cleanExec.contains('vivaldi')) {
        cleanExec += ' --disable-gpu';
      }

      if (useSandbox && await _isFirejailAvailable()) {
        // Launch inside Firejail sandbox for isolation.
        process = await Process.start(
          'firejail',
          ['--', 'sh', '-c', cleanExec],
          mode: ProcessStartMode.detachedWithStdio,
          environment: {
            'DISPLAY': Platform.environment['DISPLAY'] ?? ':0',
            'WAYLAND_DISPLAY':
                Platform.environment['WAYLAND_DISPLAY'] ?? 'wayland-0',
            'XDG_RUNTIME_DIR':
                Platform.environment['XDG_RUNTIME_DIR'] ?? '/run/user/1000',
          },
        );
        debugPrint(
          'Launched (sandboxed): $executablePath [PID: ${process.pid}]',
        );
      } else {
        // Launch directly without sandbox.
        process = await Process.start(
          'sh',
          ['-c', cleanExec],
          mode: ProcessStartMode.detachedWithStdio,
          environment: {
            'DISPLAY': Platform.environment['DISPLAY'] ?? ':0',
            'WAYLAND_DISPLAY':
                Platform.environment['WAYLAND_DISPLAY'] ?? 'wayland-0',
            'XDG_RUNTIME_DIR':
                Platform.environment['XDG_RUNTIME_DIR'] ?? '/run/user/1000',
          },
        );
        debugPrint('Launched: $cleanExec [PID: ${process.pid}]');
      }

      // Register with ProcessManager for tracking.
      ProcessManagerService().registerProcess(
        pid: process.pid,
        name: appName ?? executablePath.split('/').last,
        executablePath: executablePath,
      );

      return true;
    } catch (e) {
      debugPrint('Linux launch failed for $executablePath: $e');
      return false;
    }
  }

  /// Checks if Firejail is installed on the system.
  static Future<bool> _isFirejailAvailable() async {
    try {
      final result = await Process.run('which', ['firejail']);
      return result.exitCode == 0;
    } catch (_) {
      return false;
    }
  }

  // ─── Windows Implementation ────────────────────────────────────────────────

  static Future<bool> _launchWindows(
    String executablePath, {
    String? appName,
  }) async {
    try {
      final ext = executablePath.split('.').last.toLowerCase();
      Process process;

      if (ext == 'lnk') {
        // Launch .lnk shortcuts via Windows shell.
        process = await Process.start('cmd', [
          '/c',
          'start',
          '',
          executablePath,
        ], mode: ProcessStartMode.detachedWithStdio);
      } else {
        // Launch .exe files directly.
        process = await Process.start(
          executablePath,
          [],
          mode: ProcessStartMode.detachedWithStdio,
        );
      }

      debugPrint('Launched: $executablePath [PID: ${process.pid}]');

      // Register with ProcessManager for tracking.
      ProcessManagerService().registerProcess(
        pid: process.pid,
        name: appName ?? executablePath.split('\\').last.split('.').first,
        executablePath: executablePath,
      );

      return true;
    } catch (e) {
      debugPrint('Windows launch failed for $executablePath: $e');
      return false;
    }
  }
}
