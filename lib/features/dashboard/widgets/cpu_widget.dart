import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/providers/system_info_provider.dart';

/// CPU usage monitoring widget with animated circular gauge
/// and real-time percentage display.
class CpuWidget extends StatelessWidget {
  const CpuWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemInfoProvider>(
      builder: (context, provider, _) {
        final metrics = provider.metrics;
        final cpuPercent = metrics?.cpuUsagePercent ?? 0;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.theme.accentCyan.withOpacity(0.06),
                Colors.transparent,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header.
              Row(
                children: [
                  Icon(
                    Icons.memory_rounded,
                    size: 16,
                    color: context.theme.accentCyan,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'İşlemci',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurfaceVariant,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  _StatusDot(color: _getStatusColor(context, cpuPercent)),
                ],
              ),
              const Spacer(),

              // Circular gauge.
              Center(
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Background ring.
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: 1.0,
                          strokeWidth: 8,
                          strokeCap: StrokeCap.round,
                          color: context.theme.surfaceHigh,
                        ),
                      ),
                      // Progress ring.
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: cpuPercent / 100),
                        duration: const Duration(milliseconds: 800),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, _) {
                          return SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              color: _getGaugeColor(context, cpuPercent),
                            ),
                          );
                        },
                      ),
                      // Center text.
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${cpuPercent.toInt()}%',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: _getGaugeColor(context, cpuPercent),
                              height: 1,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Kullanım',
                            style: TextStyle(
                              color: context.theme.outline,
                              fontSize: 10,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),

              // System info footer.
              if (metrics != null)
                Text(
                  metrics.hostname,
                  style: TextStyle(color: context.theme.outline, fontSize: 12),
                ),
            ],
          ),
        );
      },
    );
  }

  Color _getGaugeColor(BuildContext context, double percent) {
    if (percent > 80) return context.theme.accentRed;
    if (percent > 60) return context.theme.accentOrange;
    return context.theme.accentCyan;
  }

  Color _getStatusColor(BuildContext context, double percent) {
    if (percent > 80) return context.theme.accentRed;
    if (percent > 60) return context.theme.accentOrange;
    return context.theme.accentGreen;
  }
}

/// Small colored status dot indicator.
class _StatusDot extends StatelessWidget {
  final Color color;
  const _StatusDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.4),
            blurRadius: 6,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}
