import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/providers/system_info_provider.dart';

/// Disk usage monitoring widget with visual storage bar.
class DiskWidget extends StatelessWidget {
  const DiskWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemInfoProvider>(
      builder: (context, provider, _) {
        final metrics = provider.metrics;
        final usedGb = metrics?.diskUsedGb ?? 234.5;
        final totalGb = metrics?.diskTotalGb ?? 512;
        final percent = metrics?.diskUsagePercent ?? 45.8;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.theme.accentOrange.withOpacity(0.06),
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
                    Icons.disc_full_rounded,
                    size: 16,
                    color: context.theme.accentOrange,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Depolama',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurfaceVariant,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: context.theme.surfaceHigh,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '${percent.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 10,
                        color: context.theme.outline,
                        fontFamily: 'Consolas',
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Storage visual bar.
              Container(
                height: 32,
                decoration: BoxDecoration(
                  color: context.theme.surfaceHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: percent / 100),
                    duration: const Duration(milliseconds: 1000),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                context.theme.accentOrange,
                                context.theme.accentOrange.withValues(
                                  alpha: 0.7,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Stats row.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${usedGb.toStringAsFixed(0)} GB used',
                        style: TextStyle(color: context.theme.onSurface),
                      ),
                      Text(
                        'of ${totalGb.toStringAsFixed(0)} GB total',
                        style: TextStyle(color: context.theme.outline),
                      ),
                    ],
                  ),
                  Text(
                    '${(totalGb - usedGb).toStringAsFixed(0)} GB free',
                    style: TextStyle(color: context.theme.accentGreen),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
