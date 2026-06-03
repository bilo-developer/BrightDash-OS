import 'dart:ui';
import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

/// A modern calendar & clock flyout panel for the top status bar.
class CalendarClockPanel extends StatefulWidget {
  final VoidCallback onClose;
  const CalendarClockPanel({super.key, required this.onClose});

  @override
  State<CalendarClockPanel> createState() => _CalendarClockPanelState();
}

class _CalendarClockPanelState extends State<CalendarClockPanel> {
  late DateTime _displayMonth;
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _displayMonth = DateTime(_now.year, _now.month);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  void _prevMonth() {
    setState(() {
      _displayMonth = DateTime(_displayMonth.year, _displayMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _displayMonth = DateTime(_displayMonth.year, _displayMonth.month + 1);
    });
  }

  void _goToday() {
    setState(() {
      _displayMonth = DateTime(_now.year, _now.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Backdrop
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onClose,
          child: Container(color: Colors.transparent),
        ),

        // Panel
        Positioned(
          top: 48,
          right: 16,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Transform.translate(
                offset: Offset(0, 8 * (1 - value)),
                child: Opacity(opacity: value, child: child),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: Container(
                  width: 320,
                  decoration: BoxDecoration(
                    color: context.theme.surface.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.1)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.35),
                        blurRadius: 30,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Live Clock Section ──
                      _buildClockSection(context),

                      Divider(height: 1, color: Colors.white.withOpacity(0.06)),

                      // ── Calendar Section ──
                      _buildCalendarSection(context),

                      Divider(height: 1, color: Colors.white.withOpacity(0.06)),

                      // ── Upcoming Events ──
                      _buildEventsSection(context),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClockSection(BuildContext context) {
    final h = _now.hour.toString().padLeft(2, '0');
    final m = _now.minute.toString().padLeft(2, '0');
    final s = _now.second.toString().padLeft(2, '0');

    final dayNames = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
    final monthNames = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
      child: Column(
        children: [
          // Large time display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$h:$m',
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w200,
                  color: context.theme.onSurface,
                  letterSpacing: 2,
                  height: 1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 4),
                child: Text(
                  s,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    color: context.theme.primaryContainer,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Full date string
          Text(
            '${dayNames[_now.weekday - 1]}, ${_now.day} ${monthNames[_now.month - 1]} ${_now.year}',
            style: TextStyle(
              fontSize: 13,
              color: context.theme.onSurfaceVariant,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarSection(BuildContext context) {
    final monthNames = [
      'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    final dayHeaders = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

    final firstDayOfMonth = DateTime(_displayMonth.year, _displayMonth.month, 1);
    final daysInMonth = DateTime(_displayMonth.year, _displayMonth.month + 1, 0).day;
    // Monday = 1, Sunday = 7 → offset from Monday
    final startWeekday = firstDayOfMonth.weekday; // 1=Mon...7=Sun

    final today = DateTime.now();
    final isCurrentMonth = _displayMonth.year == today.year && _displayMonth.month == today.month;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          // Month navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _CalNavButton(icon: Icons.chevron_left_rounded, onTap: _prevMonth),
              GestureDetector(
                onTap: _goToday,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Text(
                    '${monthNames[_displayMonth.month - 1]} ${_displayMonth.year}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurface,
                    ),
                  ),
                ),
              ),
              _CalNavButton(icon: Icons.chevron_right_rounded, onTap: _nextMonth),
            ],
          ),
          const SizedBox(height: 12),

          // Day of week headers
          Row(
            children: dayHeaders.map((d) => Expanded(
              child: Center(
                child: Text(
                  d,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: context.theme.outline,
                  ),
                ),
              ),
            )).toList(),
          ),
          const SizedBox(height: 6),

          // Day grid
          ..._buildWeeks(context, startWeekday, daysInMonth, today, isCurrentMonth),
        ],
      ),
    );
  }

  List<Widget> _buildWeeks(BuildContext context, int startWeekday, int daysInMonth, DateTime today, bool isCurrentMonth) {
    final weeks = <Widget>[];
    int day = 1;

    for (int week = 0; week < 6; week++) {
      if (day > daysInMonth) break;

      final cells = <Widget>[];
      for (int weekday = 1; weekday <= 7; weekday++) {
        if (week == 0 && weekday < startWeekday) {
          // Empty cell before month starts
          final prevMonthDays = DateTime(_displayMonth.year, _displayMonth.month, 0).day;
          final prevDay = prevMonthDays - (startWeekday - weekday - 1);
          cells.add(Expanded(
            child: Center(
              child: SizedBox(
                height: 32,
                child: Center(
                  child: Text(
                    '$prevDay',
                    style: TextStyle(fontSize: 12, color: context.theme.outline.withOpacity(0.3)),
                  ),
                ),
              ),
            ),
          ));
        } else if (day > daysInMonth) {
          // Empty cell after month ends
          final nextDay = day - daysInMonth;
          day++;
          cells.add(Expanded(
            child: Center(
              child: SizedBox(
                height: 32,
                child: Center(
                  child: Text(
                    '$nextDay',
                    style: TextStyle(fontSize: 12, color: context.theme.outline.withOpacity(0.3)),
                  ),
                ),
              ),
            ),
          ));
        } else {
          final isToday = isCurrentMonth && day == today.day;
          final currentDay = day;
          cells.add(Expanded(
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isToday ? context.theme.primaryContainer : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$currentDay',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                      color: isToday
                          ? Colors.white
                          : weekday >= 6
                              ? context.theme.outline
                              : context.theme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ));
          day++;
        }
      }

      weeks.add(Padding(
        padding: const EdgeInsets.only(bottom: 2),
        child: Row(children: cells),
      ));
    }

    return weeks;
  }

  Widget _buildEventsSection(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_outlined, size: 14, color: context.theme.outline),
              const SizedBox(width: 8),
              Text(
                'Yaklaşan Etkinlikler',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.theme.outline,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _EventItem(
            time: '${_now.hour + 1 > 23 ? 0 : _now.hour + 1}:00',
            title: 'Etkinlik yok',
            color: context.theme.outline.withOpacity(0.3),
            isEmpty: true,
          ),
        ],
      ),
    );
  }
}

// ─── Calendar Nav Button ─────────────────────────────────────────────────────

class _CalNavButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CalNavButton({required this.icon, required this.onTap});

  @override
  State<_CalNavButton> createState() => _CalNavButtonState();
}

class _CalNavButtonState extends State<_CalNavButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: _hover ? Colors.white.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(widget.icon, size: 18, color: context.theme.onSurfaceVariant),
        ),
      ),
    );
  }
}

// ─── Event Item ──────────────────────────────────────────────────────────────

class _EventItem extends StatelessWidget {
  final String time;
  final String title;
  final Color color;
  final bool isEmpty;

  const _EventItem({
    required this.time,
    required this.title,
    required this.color,
    this.isEmpty = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isEmpty) {
      return Row(
        children: [
          Container(
            width: 3,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Bugün için planlanmış etkinlik yok',
            style: TextStyle(
              fontSize: 12,
              color: context.theme.outline,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 13, color: context.theme.onSurface, fontWeight: FontWeight.w500),
              ),
              Text(
                time,
                style: TextStyle(fontSize: 11, color: context.theme.outline),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
