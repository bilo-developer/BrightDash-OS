import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/system_info_service.dart';

/// Manages placeable widgets on the desktop.
/// Users can add, move, and remove widgets via a context menu.
class DesktopWidgetManager extends StatefulWidget {
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenWallpaper;
  const DesktopWidgetManager({super.key, this.onOpenSettings, this.onOpenWallpaper});

  @override
  State<DesktopWidgetManager> createState() => _DesktopWidgetManagerState();
}

class _DesktopWidgetManagerState extends State<DesktopWidgetManager> {
  static const _storageKey = 'desktop_widgets';
  List<_PlacedWidget> _widgets = [];
  bool _editMode = false;

  @override
  void initState() {
    super.initState();
    _loadWidgets();
  }

  Future<void> _loadWidgets() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data != null) {
      final List<dynamic> list = json.decode(data);
      setState(() {
        _widgets = list.map((e) => _PlacedWidget.fromJson(e)).toList();
      });
    }
  }

  Future<void> _saveWidgets() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      json.encode(_widgets.map((w) => w.toJson()).toList()),
    );
  }

  void _addWidget(DesktopWidgetType type) {
    setState(() {
      final defaultSize = type.defaultSize;
      _widgets.add(
        _PlacedWidget(
          type: type,
          x: 200 + (_widgets.length * 30.0),
          y: 100 + (_widgets.length * 30.0),
          width: defaultSize.width,
          height: defaultSize.height,
        ),
      );
    });
    _saveWidgets();
  }

  void _removeWidget(int index) {
    setState(() => _widgets.removeAt(index));
    _saveWidgets();
  }

  void _updatePosition(int index, Offset delta) {
    setState(() {
      _widgets[index] = _widgets[index].copyWith(
        x: _widgets[index].x + delta.dx,
        y: _widgets[index].y + delta.dy,
      );
    });
    _saveWidgets();
  }

  void _updateSize(int index, Offset delta) {
    setState(() {
      final w = _widgets[index];
      _widgets[index] = w.copyWith(
        width: (w.width + delta.dx).clamp(160.0, 480.0), // Min 160, Max 480
        height: (w.height + delta.dy).clamp(100.0, 400.0), // Min 100, Max 400
      );
    });
    _saveWidgets();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // Right-click context menu on desktop
      onSecondaryTapUp:
          (details) => _showContextMenu(context, details.globalPosition),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Edit mode indicator
          if (_editMode)
            Positioned(
              top: 12,
              right: 24,
              child: AppTheme.frostedGlass(
                context,
                blur: 20,
                opacity: 0.7,
                borderRadius: 20,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit, size: 16, color: context.theme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Düzenleme Modu',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.theme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _editMode = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.theme.primaryContainer.withValues(
                              alpha: 0.2,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Tamam',
                            style: TextStyle(
                              fontSize: 12,
                              color: context.theme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Placed widgets
          for (int i = 0; i < _widgets.length; i++)
            Positioned(
              left: _widgets[i].x,
              top: _widgets[i].y,
              child: SizedBox(
                width: _widgets[i].width,
                height: _widgets[i].height,
                child: _DraggableDesktopWidget(
                  widget: _widgets[i],
                  editMode: _editMode,
                  onDrag: (delta) => _updatePosition(i, delta),
                  onResize: (delta) => _updateSize(i, delta),
                  onRemove: () => _removeWidget(i),
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showContextMenu(BuildContext context, Offset position) {
    showMenu(
      context: context,
      position: RelativeRect.fromLTRB(
        position.dx,
        position.dy,
        position.dx,
        position.dy,
      ),
      color: context.theme.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.theme.radiusLg),
        side: BorderSide(color: context.theme.outlineVariant, width: 1),
      ),
      items: <PopupMenuEntry<dynamic>>[
        _menuItem(
          Icons.dashboard_customize_outlined,
          'Widget Ekle',
          () => _showWidgetPicker(context),
        ),
        _menuItem(
          _editMode ? Icons.check_circle_outline : Icons.edit_outlined,
          _editMode ? 'Düzenlemeyi Bitir' : 'Widget\'ları Düzenle',
          () => setState(() => _editMode = !_editMode),
        ),
        const PopupMenuDivider(),
        _menuItem(Icons.wallpaper_outlined, 'Duvar Kağıdı', () {
          widget.onOpenWallpaper?.call();
        }),
        _menuItem(Icons.settings_outlined, 'Ayarlar', () {
          widget.onOpenSettings?.call();
        }),
      ],
    );
  }

  PopupMenuItem _menuItem(IconData icon, String label, VoidCallback onTap) {
    return PopupMenuItem(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 18, color: context.theme.onSurfaceVariant),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: context.theme.onSurface)),
        ],
      ),
    );
  }

  void _showWidgetPicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => _WidgetPickerDialog(onAdd: _addWidget),
    );
  }
}

// ─── Widget Picker Dialog ────────────────────────────────────────────────────

class _WidgetPickerDialog extends StatelessWidget {
  final void Function(DesktopWidgetType) onAdd;
  const _WidgetPickerDialog({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.theme.surfaceHigh,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(context.theme.radiusXl),
        side: BorderSide(color: context.theme.outlineVariant),
      ),
      child: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Text(
                'Widget Ekle',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurface,
                ),
              ),
            ),
            ...DesktopWidgetType.values.map(
              (type) => _WidgetOption(
                type: type,
                onTap: () {
                  onAdd(type);
                  Navigator.pop(context);
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _WidgetOption extends StatefulWidget {
  final DesktopWidgetType type;
  final VoidCallback onTap;
  const _WidgetOption({required this.type, required this.onTap});
  @override
  State<_WidgetOption> createState() => _WidgetOptionState();
}

class _WidgetOptionState extends State<_WidgetOption> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: _hover ? context.theme.surfaceHighest : Colors.transparent,
            borderRadius: BorderRadius.circular(context.theme.radiusMd),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: widget.type.color(context).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.type.icon,
                  color: widget.type.color(context),
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.type.label,
                      style: TextStyle(color: context.theme.onSurface),
                    ),
                    Text(
                      widget.type.description,
                      style: TextStyle(color: context.theme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.add_circle_outline,
                color: context.theme.primaryContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Draggable Widget Wrapper ────────────────────────────────────────────────

class _DraggableDesktopWidget extends StatelessWidget {
  final _PlacedWidget widget;
  final bool editMode;
  final void Function(Offset) onDrag;
  final void Function(Offset) onResize;
  final VoidCallback onRemove;

  const _DraggableDesktopWidget({
    required this.widget,
    required this.editMode,
    required this.onDrag,
    required this.onResize,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final content = _buildWidgetContent(context);

    if (!editMode) return content;

    return GestureDetector(
      onPanUpdate: (d) => onDrag(d.delta),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Drag border
          Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: context.theme.primaryContainer.withOpacity(0.5),
                width: 2,
              ),
              borderRadius: BorderRadius.circular(context.theme.radiusXl + 2),
            ),
            child: content,
          ),
          // Remove button
          Positioned(
            top: -8,
            right: -8,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onRemove,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: context.theme.accentRed,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
          // Resize handle
          Positioned(
            bottom: -5,
            right: -5,
            child: GestureDetector(
              onPanUpdate: (d) => onResize(d.delta),
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeDownRight,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: context.theme.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.5)),
                  ),
                  child: const Icon(Icons.open_in_full_rounded, size: 12, color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWidgetContent(BuildContext context) {
    switch (widget.type) {
      case DesktopWidgetType.clock:
        return const _ClockWidget();
      case DesktopWidgetType.cpuMonitor:
        return const _SystemGaugeWidget(title: 'CPU', icon: Icons.memory);
      case DesktopWidgetType.ramMonitor:
        return const _SystemGaugeWidget(title: 'RAM', icon: Icons.storage);
      case DesktopWidgetType.diskMonitor:
        return const _SystemGaugeWidget(
          title: 'Disk',
          icon: Icons.disc_full_outlined,
        );
      case DesktopWidgetType.quickNotes:
        return const _QuickNotesWidget();
      case DesktopWidgetType.networkPing:
        return const _NetworkPingWidget();
      case DesktopWidgetType.pomodoro:
        return const _PomodoroWidget();
      case DesktopWidgetType.mediaControl:
        return const _MediaControllerWidget();
      case DesktopWidgetType.agenda:
        return const _AgendaWidget();
    }
  }
}

// ─── Widget Content Implementations ─────────────────────────────────────────

class _ClockWidget extends StatelessWidget {
  const _ClockWidget();
  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: StreamBuilder(
          stream: Stream.periodic(const Duration(seconds: 1)),
          builder: (_, __) {
            final now = DateTime.now();
            final h = now.hour.toString().padLeft(2, '0');
            final m = now.minute.toString().padLeft(2, '0');
            final months = [
              'Oca',
              'Şub',
              'Mar',
              'Nis',
              'May',
              'Haz',
              'Tem',
              'Ağu',
              'Eyl',
              'Eki',
              'Kas',
              'Ara',
            ];
            final days = [
              'Pazartesi',
              'Salı',
              'Çarşamba',
              'Perşembe',
              'Cuma',
              'Cumartesi',
              'Pazar',
            ];
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$h:$m',
                    style: TextStyle(
                      color: context.theme.onSurface,
                      letterSpacing: -1.5,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}',
                    style: TextStyle(color: context.theme.onSurfaceVariant),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SystemGaugeWidget extends StatefulWidget {
  final String title;
  final IconData icon;
  const _SystemGaugeWidget({required this.title, required this.icon});

  @override
  State<_SystemGaugeWidget> createState() => _SystemGaugeWidgetState();
}

class _SystemGaugeWidgetState extends State<_SystemGaugeWidget> {
  final List<double> _history = [];
  String _currentValueStr = '--';
  double _currentProgress = 0.0;
  Color _barColor = Colors.grey;

  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: StreamBuilder(
          stream: Stream.periodic(const Duration(seconds: 2)),
          builder: (_, __) {
            return FutureBuilder<Map<String, dynamic>>(
              future: SystemInfoQuickStats.getQuickStats(),
              builder: (_, snap) {
                if (snap.hasData) {
                  final d = snap.data!;
                  if (widget.title == 'CPU') {
                    _currentValueStr = '${d['cpuPercent']}%';
                    _currentProgress = (d['cpuPercent'] as num).toDouble() / 100;
                    _barColor = context.theme.primaryContainer;
                  } else if (widget.title == 'RAM') {
                    _currentValueStr = '${d['ramUsedGb']} / ${d['ramTotalGb']} GB';
                    _currentProgress = (d['ramPercent'] as num).toDouble() / 100;
                    _barColor = context.theme.accentGreen;
                  } else {
                    _currentValueStr = '${d['diskUsedGb']} / ${d['diskTotalGb']} GB';
                    _currentProgress = (d['diskPercent'] as num).toDouble() / 100;
                    _barColor = context.theme.accentOrange;
                  }
                  
                  // Only add to history if we have valid data
                  if (snap.connectionState == ConnectionState.done) {
                    _history.add(_currentProgress);
                    if (_history.length > 60) _history.removeAt(0);
                  }
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final bool showChart = constraints.maxHeight > 140 && constraints.maxWidth > 220;

                    return Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(widget.icon, size: 16, color: _barColor),
                              const SizedBox(width: 8),
                              Text(
                                widget.title,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: context.theme.onSurfaceVariant,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _currentValueStr,
                            style: TextStyle(
                              color: context.theme.onSurface,
                              fontSize: showChart ? 24 : 14,
                              fontWeight: showChart ? FontWeight.w300 : FontWeight.normal,
                            ),
                          ),
                          const Spacer(),
                          if (showChart)
                            Expanded(
                              flex: 4,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: widget.title == 'Disk'
                                    ? CustomPaint(
                                        size: Size.infinite,
                                        painter: _CircularGaugePainter(_currentProgress, _barColor),
                                      )
                                    : CustomPaint(
                                        size: Size.infinite,
                                        painter: _LineChartPainter(_history, _barColor),
                                      ),
                              ),
                            )
                          else
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: _currentProgress,
                                minHeight: 4,
                                backgroundColor: context.theme.surfaceHighest,
                                color: _barColor,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> history;
  final Color color;

  _LineChartPainter(this.history, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (history.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    final maxPoints = 60;
    final dx = size.width / (maxPoints - 1);

    for (int i = 0; i < history.length; i++) {
      final x = size.width - ((history.length - 1 - i) * dx);
      final y = size.height - (history[i] * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, paint);

    if (history.length > 1) {
      final fillPath = Path.from(path)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width - ((history.length - 1) * dx), size.height)
        ..close();

      final fillPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withOpacity(0.3), color.withOpacity(0.0)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawPath(fillPath, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) => true;
}

class _CircularGaugePainter extends CustomPainter {
  final double progress;
  final Color color;

  _CircularGaugePainter(this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width < size.height ? size.width : size.height) / 2 - 12;
    
    // Background track (full circle)
    final bgPaint = Paint()
      ..color = color.withOpacity(0.15)
      ..strokeWidth = 24
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
      
    canvas.drawCircle(center, radius, bgPaint);
    
    // Foreground progress
    final fgPaint = Paint()
      ..color = color
      ..strokeWidth = 24
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
      
    // -pi / 2 is top center.
    // 2 * pi is full circle.
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.5708, // Start angle (top)
      6.2832 * progress, // Sweep angle based on progress
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularGaugePainter old) => old.progress != progress || old.color != color;
}

class _QuickNotesWidget extends StatefulWidget {
  const _QuickNotesWidget();
  @override
  State<_QuickNotesWidget> createState() => _QuickNotesWidgetState();
}

class _QuickNotesWidgetState extends State<_QuickNotesWidget> {
  final _ctrl = TextEditingController();
  static const _key = 'desktop_quick_note';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      _ctrl.text = p.getString(_key) ?? '';
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save(String val) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, val);
  }

  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.sticky_note_2_outlined,
                    size: 16,
                    color: context.theme.tertiary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Hızlı Not',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  onChanged: _save,
                  maxLines: null,
                  expands: true,
                  style: TextStyle(color: context.theme.onSurface, height: 1.5),
                  decoration: InputDecoration(
                    hintText: 'Bir şeyler yazın...',
                    hintStyle: TextStyle(
                      color: context.theme.outline,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NetworkPingWidget extends StatelessWidget {
  const _NetworkPingWidget();

  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: StreamBuilder(
          stream: Stream.periodic(const Duration(seconds: 1)),
          builder: (_, __) {
            // Simulated ping between 15ms and 45ms
            final int ping = 15 + (DateTime.now().millisecondsSinceEpoch % 30);
            return Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Icon(Icons.wifi, size: 16, color: context.theme.accentBlue),
                      const SizedBox(width: 8),
                      Text(
                        'Ağ Gecikmesi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: context.theme.onSurfaceVariant,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '$ping',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w300,
                          color: context.theme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'ms',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.theme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Bağlantı Kararlı',
                    style: TextStyle(fontSize: 12, color: context.theme.accentGreen),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PomodoroWidget extends StatefulWidget {
  const _PomodoroWidget();
  @override
  State<_PomodoroWidget> createState() => _PomodoroWidgetState();
}

class _PomodoroWidgetState extends State<_PomodoroWidget> {
  int _secondsLeft = 25 * 60;
  bool _isRunning = false;

  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Icon(Icons.timer_outlined, size: 16, color: context.theme.accentRed),
                  const SizedBox(width: 8),
                  Text(
                    'Pomodoro',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurfaceVariant,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(_secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w300,
                      color: context.theme.onSurface,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _isRunning = !_isRunning),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _isRunning ? context.theme.surfaceHigh : context.theme.accentRed.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isRunning ? Icons.pause : Icons.play_arrow,
                        color: _isRunning ? context.theme.onSurface : context.theme.accentRed,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: 1 - (_secondsLeft / (25 * 60)),
                backgroundColor: context.theme.surfaceHighest,
                color: context.theme.accentRed,
                minHeight: 4,
                borderRadius: BorderRadius.circular(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MediaControllerWidget extends StatefulWidget {
  const _MediaControllerWidget();
  @override
  State<_MediaControllerWidget> createState() => _MediaControllerWidgetState();
}

class _MediaControllerWidgetState extends State<_MediaControllerWidget> {
  bool _isPlaying = true;

  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: context.theme.primaryContainer.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      image: const DecorationImage(
                        image: AssetImage('assets/wallpaper/codioful-formerly-gradienta-bKESVqfxass-unsplash.jpg'),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Starboy',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: context.theme.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          'The Weeknd',
                          style: TextStyle(
                            fontSize: 12,
                            color: context.theme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Icon(Icons.skip_previous_rounded, color: context.theme.onSurface),
                  GestureDetector(
                    onTap: () => setState(() => _isPlaying = !_isPlaying),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: context.theme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(Icons.skip_next_rounded, color: context.theme.onSurface),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgendaWidget extends StatelessWidget {
  const _AgendaWidget();

  @override
  Widget build(BuildContext context) {
    return AppTheme.frostedGlass(
      context,
      blur: 20,
      opacity: 0.5,
      borderRadius: context.theme.radiusXl,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_month_outlined, size: 16, color: context.theme.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Bugün',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.theme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildAgendaItem(context, '10:00', 'Takım Toplantısı', context.theme.accentBlue),
              const SizedBox(height: 8),
              _buildAgendaItem(context, '13:30', 'Öğle Yemeği', context.theme.accentOrange),
              const SizedBox(height: 8),
              _buildAgendaItem(context, '15:00', 'Proje Sunumu', context.theme.primaryContainer),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAgendaItem(BuildContext context, String time, String title, Color color) {
    return Row(
      children: [
        Container(
          width: 2,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          time,
          style: TextStyle(fontSize: 12, color: context.theme.onSurfaceVariant),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(fontSize: 13, color: context.theme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─── Data Models ────────────────────────────────────────────────────────────

enum DesktopWidgetType {
  clock(Icons.schedule, 'Saat', 'Tarih ve saat'),
  cpuMonitor(Icons.memory, 'CPU Monitör', 'İşlemci kullanımı'),
  ramMonitor(Icons.storage, 'RAM Monitör', 'Bellek kullanımı'),
  diskMonitor(Icons.disc_full_outlined, 'Disk Monitör', 'Depolama durumu'),
  quickNotes(Icons.sticky_note_2_outlined, 'Hızlı Not', 'Masaüstü not defteri'),
  networkPing(Icons.wifi, 'Ağ İzleyici', 'Ping durumu'),
  pomodoro(Icons.timer, 'Pomodoro', 'Odaklanma zamanlayıcı'),
  mediaControl(Icons.music_note, 'Medya Kontrolü', 'Müzik oynatıcı'),
  agenda(Icons.calendar_month, 'Ajanda', 'Etkinlik takvimi');

  final IconData icon;
  final String label;
  final String description;
  const DesktopWidgetType(this.icon, this.label, this.description);
}

extension DesktopWidgetTypeExt on DesktopWidgetType {
  Color color(BuildContext context) {
    switch (this) {
      case DesktopWidgetType.clock:
        return context.theme.primaryContainer;
      case DesktopWidgetType.cpuMonitor:
        return context.theme.primaryContainer;
      case DesktopWidgetType.ramMonitor:
        return context.theme.accentGreen;
      case DesktopWidgetType.diskMonitor:
        return context.theme.accentOrange;
      case DesktopWidgetType.quickNotes:
        return context.theme.tertiary;
      case DesktopWidgetType.networkPing:
        return context.theme.accentBlue;
      case DesktopWidgetType.pomodoro:
        return context.theme.accentRed;
      case DesktopWidgetType.mediaControl:
        return context.theme.primary;
      case DesktopWidgetType.agenda:
        return context.theme.primary;
    }
  }

  Size get defaultSize {
    switch (this) {
      case DesktopWidgetType.clock:
        return const Size(200, 120);
      case DesktopWidgetType.cpuMonitor:
      case DesktopWidgetType.ramMonitor:
      case DesktopWidgetType.diskMonitor:
      case DesktopWidgetType.networkPing:
        return const Size(180, 100);
      case DesktopWidgetType.pomodoro:
        return const Size(200, 120);
      case DesktopWidgetType.mediaControl:
        return const Size(260, 130);
      case DesktopWidgetType.agenda:
        return const Size(240, 160);
      case DesktopWidgetType.quickNotes:
        return const Size(220, 160);
    }
  }
}

class _PlacedWidget {
  final DesktopWidgetType type;
  final double x;
  final double y;
  final double width;
  final double height;

  const _PlacedWidget({
    required this.type, 
    required this.x, 
    required this.y,
    required this.width,
    required this.height,
  });

  _PlacedWidget copyWith({double? x, double? y, double? width, double? height}) =>
      _PlacedWidget(
        type: type, 
        x: x ?? this.x, 
        y: y ?? this.y,
        width: width ?? this.width,
        height: height ?? this.height,
      );

  Map<String, dynamic> toJson() => {
    'type': type.name, 
    'x': x, 
    'y': y,
    'width': width,
    'height': height,
  };

  factory _PlacedWidget.fromJson(Map<String, dynamic> json) => _PlacedWidget(
    type: DesktopWidgetType.values.firstWhere((e) => e.name == json['type']),
    x: (json['x'] as num).toDouble(),
    y: (json['y'] as num).toDouble(),
    width: (json['width'] as num?)?.toDouble() ?? 
           DesktopWidgetType.values.firstWhere((e) => e.name == json['type']).defaultSize.width,
    height: (json['height'] as num?)?.toDouble() ?? 
            DesktopWidgetType.values.firstWhere((e) => e.name == json['type']).defaultSize.height,
  );
}
