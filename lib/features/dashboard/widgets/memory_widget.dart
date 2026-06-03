import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/providers/system_info_provider.dart';

/// Memory usage monitoring widget with animated progress bar
/// and detailed breakdown.
class MemoryWidget extends StatelessWidget {
  const MemoryWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemInfoProvider>(
      builder: (context, provider, _) {
        final metrics = provider.metrics;
        final memPercent = metrics?.memoryUsagePercent ?? 0;
        final usedGb = metrics?.memoryUsedGb ?? 0;
        final totalGb = metrics?.memoryTotalGb ?? 16;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                context.theme.accentPurple.withOpacity(0.06),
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
                    Icons.storage_rounded,
                    size: 16,
                    color: context.theme.accentPurple,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Bellek',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurfaceVariant,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${memPercent.toInt()}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _getMemColor(context, memPercent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Large used value.
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: usedGb.toStringAsFixed(1),
                      style: TextStyle(
                        color: context.theme.onSurface,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        height: 1,
                      ),
                    ),
                    TextSpan(
                      text: ' / ${totalGb.toStringAsFixed(0)} GB',
                      style: TextStyle(
                        color: context.theme.outline,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Kullanılan',
                style: TextStyle(
                  color: context.theme.outline,
                  fontSize: 12,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),

              // Segmented progress bar.
              _SegmentedBar(
                value: memPercent / 100,
                color: _getMemColor(context, memPercent),
                segments: 20,
              ),
              const SizedBox(height: 12),

              // Footer stats.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StatChip(
                    label: 'Available',
                    value: '${(totalGb - usedGb).toStringAsFixed(1)} GB',
                    color: context.theme.accentGreen,
                  ),
                  _StatChip(
                    label: 'Committed',
                    value: '${usedGb.toStringAsFixed(1)} GB',
                    color: context.theme.accentPurple,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Color _getMemColor(BuildContext context, double percent) {
    if (percent > 85) return context.theme.accentRed;
    if (percent > 70) return context.theme.accentOrange;
    return context.theme.accentPurple;
  }
}

/// A segmented progress bar for a modern look.
class _SegmentedBar extends StatelessWidget {
  final double value;
  final Color color;
  final int segments;

  const _SegmentedBar({
    required this.value,
    required this.color,
    required this.segments,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(segments, (i) {
        final threshold = (i + 1) / segments;
        final isFilled = value >= threshold;
        final isPartial = !isFilled && value > (i / segments);

        return Expanded(
          child: Container(
            height: 6,
            margin: EdgeInsets.only(right: i < segments - 1 ? 2 : 0),
            decoration: BoxDecoration(
              color:
                  isFilled
                      ? color
                      : isPartial
                      ? color.withOpacity(0.4)
                      : context.theme.surfaceHigh,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}

/// Small stat chip with colored dot.
class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(color: context.theme.outline, fontSize: 10),
            ),
            Text(
              value,
              style: TextStyle(
                color: context.theme.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
