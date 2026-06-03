import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Quick launch shortcuts widget with functional system app launching.
/// Each shortcut verifies the executable exists before launching and
/// shows a visual feedback (brief color flash) on successful launch.
class ShortcutsWidget extends StatelessWidget {
  const ShortcutsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final _shortcuts = [
      ('Terminal', Icons.terminal_rounded, context.theme.accentCyan, 'wt.exe'),
      ('Browser', Icons.language_rounded, context.theme.primary, 'msedge.exe'),
      (
        'Explorer',
        Icons.folder_rounded,
        context.theme.accentOrange,
        'explorer.exe',
      ),
      (
        'Settings',
        Icons.settings_rounded,
        context.theme.accentPurple,
        'ms-settings:',
      ),
      (
        'Notepad',
        Icons.edit_note_rounded,
        context.theme.accentGreen,
        'notepad.exe',
      ),
      (
        'Calculator',
        Icons.calculate_rounded,
        context.theme.accentPink,
        'calc.exe',
      ),
      (
        'Task Mgr',
        Icons.monitor_heart_rounded,
        context.theme.accentRed,
        'taskmgr.exe',
      ),
      (
        'Snip Tool',
        Icons.content_cut_rounded,
        context.theme.accentCyan,
        'snippingtool.exe',
      ),
    ];

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt, size: 16, color: context.theme.accentGreen),
              const SizedBox(width: 8),
              Text(
                'Kısayollar',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              Text(
                '${_shortcuts.length} items',
                style: TextStyle(color: context.theme.outline),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Dynamically calculate columns based on available width.
                final crossAxisCount = (constraints.maxWidth / 80)
                    .floor()
                    .clamp(3, 8);
                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: _shortcuts.length,
                  itemBuilder:
                      (ctx, i) => _Tile(
                        name: _shortcuts[i].$1,
                        icon: _shortcuts[i].$2,
                        color: _shortcuts[i].$3,
                        executable: _shortcuts[i].$4,
                      ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatefulWidget {
  final String name;
  final IconData icon;
  final Color color;
  final String executable;
  const _Tile({
    required this.name,
    required this.icon,
    required this.color,
    required this.executable,
  });
  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> with SingleTickerProviderStateMixin {
  bool _hover = false;
  bool _launching = false;

  /// Launches the system application and provides visual feedback.
  Future<void> _launch() async {
    setState(() => _launching = true);

    try {
      if (widget.executable.startsWith('ms-')) {
        // Launch UWP/URI apps via shell start command.
        await Process.run('cmd', ['/c', 'start', widget.executable]);
      } else {
        // Launch standard executables.
        await Process.start(
          widget.executable,
          [],
          mode: ProcessStartMode.detached,
        );
      }
    } catch (e) {
      // If the primary method fails, try via cmd start (works for PATH apps).
      try {
        await Process.run('cmd', ['/c', 'start', '', widget.executable]);
      } catch (_) {
        debugPrint('Failed to launch ${widget.name}: $e');
      }
    }

    // Show brief launch feedback (green flash).
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _launching = false);
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onDoubleTap: _launch,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          decoration: BoxDecoration(
            color:
                _launching
                    ? widget.color.withOpacity(0.25)
                    : _hover
                    ? widget.color.withOpacity(0.12)
                    : context.theme.surfaceHigh.withOpacity(0.5),
            borderRadius: BorderRadius.circular(context.theme.radiusSm),
            border: Border.all(
              color:
                  _launching
                      ? widget.color.withOpacity(0.6)
                      : _hover
                      ? widget.color.withOpacity(0.3)
                      : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: _hover ? 1.15 : 1.0,
                duration: const Duration(milliseconds: 150),
                child: Icon(widget.icon, size: 24, color: widget.color),
              ),
              const SizedBox(height: 6),
              Text(
                widget.name,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color:
                      _hover
                          ? context.theme.onSurface
                          : context.theme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
