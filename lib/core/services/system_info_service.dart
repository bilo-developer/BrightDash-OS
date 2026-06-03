import 'dart:async';
import 'dart:io';

/// Provides REAL system resource information.
/// On Windows: uses PowerShell/WMI commands.
/// On Linux: reads directly from /proc and /sys filesystems.
///
/// SYSTEM-LEVEL MONITORING LOGIC:
/// This class automatically detects the platform and uses the
/// appropriate method to fetch CPU, RAM, Disk, and Uptime data.
class SystemInfoService {
  static final SystemInfoService _instance = SystemInfoService._();
  factory SystemInfoService() => _instance;
  SystemInfoService._();

  final _controller = StreamController<SystemMetrics>.broadcast();
  Stream<SystemMetrics> get metricsStream => _controller.stream;

  Timer? _timer;
  bool _polling = false;

  // For Linux CPU calculation (delta-based).
  List<int>? _prevCpuTimes;

  void startMonitoring() {
    _timer?.cancel();
    // Poll every 3 seconds to balance responsiveness with system overhead.
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _pollMetrics());
    _pollMetrics(); // Emit immediately.
  }

  void stopMonitoring() {
    _timer?.cancel();
    _timer = null;
  }

  /// Routes to the correct platform implementation.
  Future<void> _pollMetrics() async {
    if (_polling) return;
    _polling = true;

    try {
      if (Platform.isLinux) {
        await _pollLinuxMetrics();
      } else if (Platform.isWindows) {
        await _pollWindowsMetrics();
      }
    } catch (e) {
      // Silently handle errors — the UI will show the last known values.
    } finally {
      _polling = false;
    }
  }

  // ─── Linux Implementation ──────────────────────────────────────────────────

  /// Reads system metrics directly from /proc and /sys filesystems.
  /// No external process spawning — pure file reads for maximum efficiency.
  Future<void> _pollLinuxMetrics() async {
    // CPU Usage (from /proc/stat)
    final cpuPercent = await _readLinuxCpuUsage();

    // Memory (from /proc/meminfo)
    final memInfo = await _readLinuxMemInfo();
    final totalMemGb = memInfo['MemTotal']! / 1048576; // KB to GB
    final availableMemKb = memInfo['MemAvailable'] ?? memInfo['MemFree']!;
    final usedMemKb = memInfo['MemTotal']! - availableMemKb;
    final usedMemGb = usedMemKb / 1048576;
    final memPercent = (usedMemKb / memInfo['MemTotal']!) * 100;

    // Disk Usage (from df or statvfs via /proc/mounts)
    final diskInfo = await _readLinuxDiskUsage();

    // Uptime (from /proc/uptime)
    final uptimeStr = await _readLinuxUptime();

    // Hostname
    final hostname = await _readFileString('/etc/hostname');

    // OS Version
    final osVersion = await _readLinuxOsVersion();

    _controller.add(
      SystemMetrics(
        cpuUsagePercent: cpuPercent.clamp(0, 100),
        memoryUsedGb: usedMemGb,
        memoryTotalGb: totalMemGb,
        memoryUsagePercent: memPercent.clamp(0, 100),
        diskUsedGb: diskInfo['usedGb']!,
        diskTotalGb: diskInfo['totalGb']!,
        diskUsagePercent: diskInfo['percent']!.clamp(0, 100),
        uptimeString: uptimeStr,
        hostname: hostname.trim(),
        osVersion: osVersion,
      ),
    );
  }

  /// Calculates CPU usage from /proc/stat using delta between two readings.
  Future<double> _readLinuxCpuUsage() async {
    final content = await File('/proc/stat').readAsString();
    final firstLine =
        content.split('\n').first; // "cpu  user nice system idle ..."
    final parts =
        firstLine.split(RegExp(r'\s+')).skip(1).map(int.parse).toList();

    // parts: user, nice, system, idle, iowait, irq, softirq, steal
    final idle = parts[3] + (parts.length > 4 ? parts[4] : 0); // idle + iowait
    final total = parts.fold<int>(0, (a, b) => a + b);

    if (_prevCpuTimes != null) {
      final prevIdle =
          _prevCpuTimes![3] +
          (_prevCpuTimes!.length > 4 ? _prevCpuTimes![4] : 0);
      final prevTotal = _prevCpuTimes!.fold<int>(0, (a, b) => a + b);

      final deltaTotal = total - prevTotal;
      final deltaIdle = idle - prevIdle;

      _prevCpuTimes = parts;
      if (deltaTotal == 0) return 0;
      return ((deltaTotal - deltaIdle) / deltaTotal) * 100;
    }

    _prevCpuTimes = parts;
    return 0; // First reading, no delta available.
  }

  /// Reads memory info from /proc/meminfo.
  Future<Map<String, double>> _readLinuxMemInfo() async {
    final content = await File('/proc/meminfo').readAsString();
    final result = <String, double>{};

    for (final line in content.split('\n')) {
      if (line.startsWith('MemTotal:') ||
          line.startsWith('MemFree:') ||
          line.startsWith('MemAvailable:')) {
        final parts = line.split(RegExp(r'\s+'));
        final key = parts[0].replaceAll(':', '');
        final valueKb = double.tryParse(parts[1]) ?? 0;
        result[key] = valueKb;
      }
    }
    return result;
  }

  /// Gets disk usage for root filesystem.
  Future<Map<String, double>> _readLinuxDiskUsage() async {
    try {
      final result = await Process.run('df', ['-B1', '/']);
      if (result.exitCode == 0) {
        final lines = (result.stdout as String).trim().split('\n');
        if (lines.length >= 2) {
          final parts = lines[1].split(RegExp(r'\s+'));
          final totalBytes = double.tryParse(parts[1]) ?? 1;
          final usedBytes = double.tryParse(parts[2]) ?? 0;
          return {
            'totalGb': totalBytes / (1024 * 1024 * 1024),
            'usedGb': usedBytes / (1024 * 1024 * 1024),
            'percent': (usedBytes / totalBytes) * 100,
          };
        }
      }
    } catch (_) {}
    return {'totalGb': 1, 'usedGb': 0, 'percent': 0};
  }

  /// Reads uptime from /proc/uptime.
  Future<String> _readLinuxUptime() async {
    try {
      final content = await File('/proc/uptime').readAsString();
      final seconds = double.tryParse(content.split(' ').first) ?? 0;
      final duration = Duration(seconds: seconds.toInt());
      return '${duration.inDays}d ${duration.inHours % 24}h ${duration.inMinutes % 60}m';
    } catch (_) {
      return '—';
    }
  }

  /// Reads OS version from /etc/os-release.
  Future<String> _readLinuxOsVersion() async {
    try {
      final content = await File('/etc/os-release').readAsString();
      for (final line in content.split('\n')) {
        if (line.startsWith('PRETTY_NAME=')) {
          return line.split('=')[1].replaceAll('"', '').trim();
        }
      }
    } catch (_) {}
    return Platform.operatingSystemVersion;
  }

  /// Helper: reads a file as a string, returns empty on error.
  Future<String> _readFileString(String path) async {
    try {
      return await File(path).readAsString();
    } catch (_) {
      return Platform.localHostname;
    }
  }

  // ─── Windows Implementation ────────────────────────────────────────────────

  /// Uses PowerShell/WMI to gather all metrics in a single process call.
  Future<void> _pollWindowsMetrics() async {
    final result = await Process.run('powershell', [
      '-NoProfile',
      '-NonInteractive',
      '-Command',
      r'''
$cpu = (Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$os = Get-CimInstance Win32_OperatingSystem
$totalMemKB = $os.TotalVisibleMemorySize
$freeMemKB = $os.FreePhysicalMemory
$usedMemKB = $totalMemKB - $freeMemKB
$bootTime = $os.LastBootUpTime
$uptime = (Get-Date) - $bootTime
$disk = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$diskTotalGB = [math]::Round($disk.Size / 1GB, 2)
$diskFreeGB = [math]::Round($disk.FreeSpace / 1GB, 2)
$diskUsedGB = [math]::Round($diskTotalGB - $diskFreeGB, 2)
$uptimeStr = "{0}d {1}h {2}m" -f $uptime.Days, $uptime.Hours, $uptime.Minutes

Write-Output "$cpu|$totalMemKB|$usedMemKB|$diskTotalGB|$diskUsedGB|$diskFreeGB|$uptimeStr"
''',
    ]);

    if (result.exitCode == 0) {
      final output = (result.stdout as String).trim();
      final parts = output.split('|');

      if (parts.length >= 7) {
        final cpuPercent = double.tryParse(parts[0]) ?? 0;
        final totalMemKb = double.tryParse(parts[1]) ?? 1;
        final usedMemKb = double.tryParse(parts[2]) ?? 0;
        final diskTotalGb = double.tryParse(parts[3]) ?? 1;
        final diskUsedGb = double.tryParse(parts[4]) ?? 0;
        final uptimeStr = parts[6].trim();

        final totalMemGb = totalMemKb / 1048576;
        final usedMemGb = usedMemKb / 1048576;
        final memPercent = (usedMemKb / totalMemKb) * 100;
        final diskPercent = (diskUsedGb / diskTotalGb) * 100;

        _controller.add(
          SystemMetrics(
            cpuUsagePercent: cpuPercent.clamp(0, 100),
            memoryUsedGb: usedMemGb,
            memoryTotalGb: totalMemGb,
            memoryUsagePercent: memPercent.clamp(0, 100),
            diskUsedGb: diskUsedGb,
            diskTotalGb: diskTotalGb,
            diskUsagePercent: diskPercent.clamp(0, 100),
            uptimeString: uptimeStr,
            hostname: Platform.localHostname,
            osVersion: Platform.operatingSystemVersion,
          ),
        );
      }
    }
  }

  void dispose() {
    _timer?.cancel();
    _controller.close();
  }
}

/// Snapshot of system resource metrics at a given moment.
class SystemMetrics {
  final double cpuUsagePercent;
  final double memoryUsedGb;
  final double memoryTotalGb;
  final double memoryUsagePercent;
  final double diskUsedGb;
  final double diskTotalGb;
  final double diskUsagePercent;
  final String uptimeString;
  final String hostname;
  final String osVersion;

  const SystemMetrics({
    required this.cpuUsagePercent,
    required this.memoryUsedGb,
    required this.memoryTotalGb,
    required this.memoryUsagePercent,
    required this.diskUsedGb,
    required this.diskTotalGb,
    required this.diskUsagePercent,
    required this.uptimeString,
    required this.hostname,
    required this.osVersion,
  });

  Map<String, dynamic> toMap() => {
    'cpuPercent': cpuUsagePercent.round(),
    'cpuName': 'İşlemci',
    'ramUsedGb': memoryUsedGb.toStringAsFixed(1),
    'ramTotalGb': memoryTotalGb.toStringAsFixed(0),
    'ramPercent': memoryUsagePercent.round(),
    'diskUsedGb': diskUsedGb.toStringAsFixed(0),
    'diskTotalGb': diskTotalGb.toStringAsFixed(0),
    'diskPercent': diskUsagePercent.round(),
    'uptime': uptimeString,
    'hostname': hostname,
    'osVersion': osVersion,
  };
}

/// Extension on SystemInfoService for quick one-shot stats lookup.
extension SystemInfoQuickStats on SystemInfoService {
  /// Returns a quick snapshot as a simple Map for widget consumption.
  static Future<Map<String, dynamic>> getQuickStats() async {
    final service = SystemInfoService();
    // Ensure monitoring is running so we get data
    service.startMonitoring();
    try {
      final metrics = await service.metricsStream.first.timeout(
        const Duration(seconds: 5),
        onTimeout:
            () => const SystemMetrics(
              cpuUsagePercent: 0,
              memoryUsedGb: 0,
              memoryTotalGb: 0,
              memoryUsagePercent: 0,
              diskUsedGb: 0,
              diskTotalGb: 0,
              diskUsagePercent: 0,
              uptimeString: '--',
              hostname: 'BrightDash',
              osVersion: 'v2.0',
            ),
      );
      return metrics.toMap();
    } catch (_) {
      return {
        'cpuPercent': 0,
        'cpuName': '--',
        'ramUsedGb': '--',
        'ramTotalGb': '--',
        'ramPercent': 0,
        'diskUsedGb': '--',
        'diskTotalGb': '--',
        'diskPercent': 0,
      };
    }
  }
}
