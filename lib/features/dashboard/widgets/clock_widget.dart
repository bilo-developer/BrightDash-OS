import 'dart:async';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// A premium system clock widget with analog clock face,
/// digital time, and date display.
class ClockWidget extends StatefulWidget {
  const ClockWidget({super.key});

  @override
  State<ClockWidget> createState() => _ClockWidgetState();
}

class _ClockWidgetState extends State<ClockWidget> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hour = _now.hour.toString().padLeft(2, '0');
    final minute = _now.minute.toString().padLeft(2, '0');
    final second = _now.second.toString().padLeft(2, '0');
    final weekday = _weekdayName(_now.weekday);
    final month = _monthName(_now.month);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            context.theme.primary.withOpacity(0.08),
            context.theme.accentPurple.withOpacity(0.05),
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
                Icons.access_time_rounded,
                size: 16,
                color: context.theme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Saat',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const Spacer(),

          // Large digital time.
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$hour:$minute',
                style: TextStyle(
                  color: context.theme.onSurface,
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -2,
                  height: 1,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  second,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w400,
                    color: context.theme.primary.withOpacity(0.8),
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Date line.
          Text(
            '$weekday, ${_now.day} $month ${_now.year}',
            style: TextStyle(color: context.theme.outline, fontSize: 13),
          ),

          const Spacer(),

          // Animated seconds bar.
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: _now.second / 60.0,
              backgroundColor: context.theme.surfaceHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                context.theme.primary.withOpacity(0.5),
              ),
              minHeight: 3,
            ),
          ),
        ],
      ),
    );
  }

  String _weekdayName(int wd) {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return names[wd - 1];
  }

  String _monthName(int m) {
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return names[m - 1];
  }
}
