import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/taskbar_provider.dart';

/// Winux-style centered floating pill taskbar.
///
/// Auto-hide behavior: When enabled and mouse is away, taskbar collapses
/// to a small circle (the start button logo). On hover, it expands back.
class WinuxTaskbar extends StatefulWidget {
  final VoidCallback onStartTap;
  final VoidCallback onSettingsTap;
  final VoidCallback? onFileTap;
  final VoidCallback? onTerminalTap;
  final VoidCallback? onWebTap;
  final bool hasFileExplorer;
  final bool hasTerminal;
  final bool hasSettings;

  const WinuxTaskbar({
    super.key,
    required this.onStartTap,
    required this.onSettingsTap,
    this.onFileTap,
    this.onTerminalTap,
    this.onWebTap,
    this.hasFileExplorer = false,
    this.hasTerminal = false,
    this.hasSettings = false,
  });

  @override
  State<WinuxTaskbar> createState() => _WinuxTaskbarState();
}

class _WinuxTaskbarState extends State<WinuxTaskbar> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Consumer<TaskbarProvider>(
      builder: (_, provider, __) {
        final autoHide = provider.autoHide;
        final collapsed = autoHide && !_hovered;

        return Positioned(
          bottom: 12,
          left: 0,
          right: 0,
          child: Center(
            child: MouseRegion(
              onEnter: (_) {
                setState(() => _hovered = true);
                if (autoHide) provider.showTaskbar();
              },
              onExit: (_) {
                setState(() => _hovered = false);
                provider.onMouseExit();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 350),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(100),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: collapsed ? 10 : 20,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(100),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      height: 48,
                      padding: EdgeInsets.symmetric(
                        horizontal: collapsed ? 3 : 6,
                      ),
                      decoration: BoxDecoration(
                        color: context.theme.surface.withValues(
                          alpha: collapsed ? 0.8 : 0.6,
                        ),
                        border: Border.all(
                          color: Colors.white.withValues(
                            alpha: collapsed ? 0.15 : 0.1,
                          ),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Left side
                          AnimatedSize(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.centerRight,
                            child:
                                collapsed
                                    ? const SizedBox(width: 0, height: 42)
                                    : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _TaskbarIcon(
                                          icon: Icons.folder_open_outlined,
                                          label: 'Files',
                                          hasActivity: widget.hasFileExplorer,
                                          onTap: () => widget.onFileTap?.call(),
                                        ),
                                        _TaskbarIcon(
                                          icon: Icons.terminal_outlined,
                                          label: 'Terminal',
                                          hasActivity: widget.hasTerminal,
                                          onTap: () => widget.onTerminalTap?.call(),
                                        ),
                                        _Separator(),
                                      ],
                                    ),
                          ),

                          // Center Start Button
                          _StartButton(onTap: widget.onStartTap),

                          // Right side
                          AnimatedSize(
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.centerLeft,
                            child:
                                collapsed
                                    ? const SizedBox(width: 0, height: 42)
                                    : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _Separator(),
                                        _TaskbarIcon(
                                          icon: Icons.language_outlined,
                                          label: 'Web',
                                          hasActivity: false,
                                          onTap: () => widget.onWebTap?.call(),
                                        ),
                                        _TaskbarIcon(
                                          icon: Icons.settings_outlined,
                                          label: 'Settings',
                                          hasActivity: widget.hasSettings,
                                          onTap: widget.onSettingsTap,
                                        ),
                                      ],
                                    ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Start Button ──────────────────────────────────────────────────────────

class _StartButton extends StatefulWidget {
  final VoidCallback onTap;
  const _StartButton({required this.onTap});
  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton>
    with SingleTickerProviderStateMixin {
  bool _hover = false;
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scale = Tween<double>(
      begin: 1.0,
      end: 0.92,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTapDown: (_) => _ctrl.forward(),
        onTapUp: (_) {
          _ctrl.reverse();
          widget.onTap();
        },
        onTapCancel: () => _ctrl.reverse(),
        child: ScaleTransition(
          scale: _scale,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color:
                  _hover
                      ? context.theme.primaryContainer.withOpacity(0.9)
                      : context.theme.primaryContainer,
              shape: BoxShape.circle,
              boxShadow:
                  _hover
                      ? [
                        BoxShadow(
                          color: context.theme.primaryContainer.withValues(
                            alpha: 0.4,
                          ),
                          blurRadius: 12,
                        ),
                      ]
                      : null,
            ),
            child: const Icon(
              Icons.widgets_rounded,
              size: 22,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Taskbar Icon ──────────────────────────────────────────────────────────

class _TaskbarIcon extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool hasActivity;
  final VoidCallback onTap;

  const _TaskbarIcon({
    required this.icon,
    required this.label,
    required this.hasActivity,
    required this.onTap,
  });

  @override
  State<_TaskbarIcon> createState() => _TaskbarIconState();
}

class _TaskbarIconState extends State<_TaskbarIcon> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Tooltip(
        message: widget.label,
        preferBelow: false,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 42,
            height: 42,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color:
                  _hover
                      ? Colors.white.withOpacity(0.1)
                      : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedSlide(
                  duration: const Duration(milliseconds: 200),
                  offset: _hover ? const Offset(0, -0.08) : Offset.zero,
                  child: Icon(
                    widget.icon,
                    size: 22,
                    color:
                        _hover
                            ? context.theme.onSurface
                            : context.theme.onSurfaceVariant,
                  ),
                ),
                if (widget.hasActivity)
                  Positioned(
                    bottom: 2,
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.theme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Separator ─────────────────────────────────────────────────────────────

class _Separator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: Colors.white.withOpacity(0.1),
    );
  }
}
