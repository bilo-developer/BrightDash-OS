import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../core/theme/app_theme.dart';

/// Custom frameless title bar with drag-to-move, and native-feeling
/// minimize, maximize, and close buttons.
///
/// Uses [window_manager] for window control operations.
/// This ensures proper multi-monitor behavior when dragging.
class CustomTitleBar extends StatefulWidget {
  const CustomTitleBar({super.key});

  @override
  State<CustomTitleBar> createState() => _CustomTitleBarState();
}

class _CustomTitleBarState extends State<CustomTitleBar> {
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    _checkMaximized();
  }

  Future<void> _checkMaximized() async {
    _isMaximized = await windowManager.isMaximized();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // Enable window dragging from the title bar area.
      onPanStart: (_) => windowManager.startDragging(),
      // Double-click to toggle maximize/restore.
      onDoubleTap: _toggleMaximize,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: context.theme.borderSubtle, width: 1),
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 16),

            // App icon and title.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    context.theme.primary,
                    context.theme.primaryContainer,
                  ],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'BD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'BrightDash',
              style: TextStyle(
                color: context.theme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),

            const Spacer(),

            // Window control buttons.
            _WindowButton(
              icon: Icons.minimize_rounded,
              onPressed: () => windowManager.minimize(),
              hoverColor: context.theme.surfaceHover,
            ),
            _WindowButton(
              icon:
                  _isMaximized
                      ? Icons.filter_none_rounded
                      : Icons.crop_square_rounded,
              iconSize: _isMaximized ? 14 : 16,
              onPressed: _toggleMaximize,
              hoverColor: context.theme.surfaceHover,
            ),
            _WindowButton(
              icon: Icons.close_rounded,
              onPressed: () => windowManager.close(),
              hoverColor: context.theme.accentRed,
              hoverIconColor: Colors.white,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleMaximize() async {
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
    _checkMaximized();
  }
}

/// An individual window control button with hover effect.
class _WindowButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color hoverColor;
  final Color? hoverIconColor;
  final double iconSize;

  const _WindowButton({
    required this.icon,
    required this.onPressed,
    required this.hoverColor,
    this.hoverIconColor,
    this.iconSize = 16,
  });

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 46,
          height: 38,
          color: _isHovering ? widget.hoverColor : Colors.transparent,
          child: Center(
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color:
                  _isHovering
                      ? (widget.hoverIconColor ?? context.theme.textPrimary)
                      : context.theme.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
