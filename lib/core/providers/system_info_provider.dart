import 'dart:async';
import 'package:flutter/material.dart';

import '../services/system_info_service.dart';

/// Provider exposing system metrics to the UI via [SystemInfoService].
class SystemInfoProvider extends ChangeNotifier {
  final SystemInfoService _service = SystemInfoService();
  SystemMetrics? _metrics;
  StreamSubscription<SystemMetrics>? _subscription;

  SystemMetrics? get metrics => _metrics;
  SystemMetrics? get latestMetrics => _metrics;

  /// Starts listening to the system metrics stream.
  void startMonitoring() {
    _service.startMonitoring();
    _subscription = _service.metricsStream.listen((m) {
      _metrics = m;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _service.dispose();
    super.dispose();
  }
}
