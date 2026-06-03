import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Represents a running process tracked by BrightDash.
class TrackedProcess {
  final int pid;
  final String name;
  final String executablePath;
  final DateTime startedAt;
  double cpuPercent;
  double memoryMb;

  TrackedProcess({
    required this.pid,
    required this.name,
    required this.executablePath,
    required this.startedAt,
    this.cpuPercent = 0,
    this.memoryMb = 0,
  });
}

/// Service for tracking and managing processes launched by BrightDash.
///
/// SYSTEM-LEVEL PROCESS MANAGEMENT:
/// Linux: Reads /proc/[pid]/stat and /proc/[pid]/status for metrics.
/// Windows: Uses tasklist for process info.
/// Tracks only processes launched through BrightDash, not all system processes.
class ProcessManagerService {
  static final ProcessManagerService _instance = ProcessManagerService._();
  factory ProcessManagerService() => _instance;
  ProcessManagerService._();

  final Map<int, TrackedProcess> _processes = {};
  Timer? _updateTimer;

  final _controller = StreamController<List<TrackedProcess>>.broadcast();
  Stream<List<TrackedProcess>> get processStream => _controller.stream;

  List<TrackedProcess> get trackedProcesses => _processes.values.toList();

  /// Starts periodic process monitoring.
  void startMonitoring() {
    _updateTimer?.cancel();
    _updateTimer = Timer.periodic(const Duration(seconds: 5), (_) => _update());
  }

  void stopMonitoring() {
    _updateTimer?.cancel();
    _updateTimer = null;
  }

  // ─── Process Registration ───────────────────────────────────────────────────

  /// Registers a newly launched process for tracking.
  void registerProcess({
    required int pid,
    required String name,
    required String executablePath,
  }) {
    _processes[pid] = TrackedProcess(
      pid: pid,
      name: name,
      executablePath: executablePath,
      startedAt: DateTime.now(),
    );
    _controller.add(trackedProcesses);
  }

  /// Removes a process from tracking.
  void unregisterProcess(int pid) {
    _processes.remove(pid);
    _controller.add(trackedProcesses);
  }

  // ─── Process Control ────────────────────────────────────────────────────────

  /// Terminates a tracked process.
  Future<bool> killProcess(int pid) async {
    try {
      if (Platform.isLinux) {
        final result = await Process.run('kill', ['-TERM', pid.toString()]);
        if (result.exitCode == 0) {
          _processes.remove(pid);
          _controller.add(trackedProcesses);
          return true;
        }
      } else if (Platform.isWindows) {
        final result = await Process.run('taskkill', [
          '/PID',
          pid.toString(),
          '/F',
        ]);
        if (result.exitCode == 0) {
          _processes.remove(pid);
          _controller.add(trackedProcesses);
          return true;
        }
      }
    } catch (e) {
      debugPrint('Failed to kill process $pid: $e');
    }
    return false;
  }

  // ─── Process Status Update ──────────────────────────────────────────────────

  Future<void> _update() async {
    final toRemove = <int>[];

    for (final entry in _processes.entries) {
      final pid = entry.key;
      final alive = await _isProcessAlive(pid);

      if (!alive) {
        toRemove.add(pid);
      } else {
        // Update resource metrics.
        if (Platform.isLinux) {
          await _updateLinuxMetrics(entry.value);
        }
      }
    }

    for (final pid in toRemove) {
      _processes.remove(pid);
    }

    if (toRemove.isNotEmpty || _processes.isNotEmpty) {
      _controller.add(trackedProcesses);
    }
  }

  /// Checks if a process is still running.
  Future<bool> _isProcessAlive(int pid) async {
    try {
      if (Platform.isLinux) {
        return Directory('/proc/$pid').existsSync();
      } else if (Platform.isWindows) {
        final result = await Process.run('tasklist', [
          '/FI',
          'PID eq $pid',
          '/NH',
        ]);
        return (result.stdout as String).contains(pid.toString());
      }
    } catch (_) {}
    return false;
  }

  /// Reads CPU and memory from /proc/[pid]/status on Linux.
  Future<void> _updateLinuxMetrics(TrackedProcess process) async {
    try {
      final statusFile = File('/proc/${process.pid}/status');
      if (!await statusFile.exists()) return;

      final content = await statusFile.readAsString();
      for (final line in content.split('\n')) {
        if (line.startsWith('VmRSS:')) {
          // Resident memory in kB.
          final parts = line.split(RegExp(r'\s+'));
          process.memoryMb = (double.tryParse(parts[1]) ?? 0) / 1024;
        }
      }
    } catch (e) {
      debugPrint('Failed to read metrics for PID ${process.pid}: $e');
    }
  }

  void dispose() {
    _updateTimer?.cancel();
    _controller.close();
  }
}
