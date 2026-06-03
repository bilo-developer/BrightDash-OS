import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Collapsible sidebar navigation with animated width transitions
/// and hover-highlighted navigation items.
class SidebarNav extends StatelessWidget {
  final int currentIndex;
  final bool isCollapsed;
  final ValueChanged<int> onPageSelected;
  final VoidCallback onToggleCollapse;

  const SidebarNav({
    super.key,
    required this.currentIndex,
    required this.isCollapsed,
    required this.onPageSelected,
    required this.onToggleCollapse,
  });

  static const _navItems = [
    _NavItem(icon: Icons.dashboard_rounded, label: 'Dashboard'),
    _NavItem(icon: Icons.apps_rounded, label: 'Applications'),
    _NavItem(icon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      width: isCollapsed ? 64 : 200,
      color: context.theme.surfaceDark,
      child: Column(
        children: [
          const SizedBox(height: 12),

          // Navigation items.
          ..._navItems.asMap().entries.map((entry) {
            return _SidebarItem(
              icon: entry.value.icon,
              label: entry.value.label,
              isSelected: currentIndex == entry.key,
              isCollapsed: isCollapsed,
              onTap: () => onPageSelected(entry.key),
            );
          }),

          const Spacer(),

          // Collapse/expand toggle.
          _SidebarItem(
            icon:
                isCollapsed
                    ? Icons.keyboard_double_arrow_right_rounded
                    : Icons.keyboard_double_arrow_left_rounded,
            label: isCollapsed ? 'Expand' : 'Collapse',
            isSelected: false,
            isCollapsed: isCollapsed,
            onTap: onToggleCollapse,
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}

/// An individual sidebar navigation item with selection indicator and hover effect.
class _SidebarItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isCollapsed;
  final VoidCallback onTap;

  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.isCollapsed,
    required this.onTap,
  });

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final isActive = widget.isSelected;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 44,
            decoration: BoxDecoration(
              color:
                  isActive
                      ? context.theme.accentBlue.withOpacity(0.12)
                      : _isHovering
                      ? context.theme.surfaceHover
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(context.theme.radiusSm),
              border:
                  isActive
                      ? Border.all(
                        color: context.theme.accentBlue.withOpacity(0.2),
                        width: 1,
                      )
                      : null,
            ),
            child: Row(
              children: [
                // Active indicator bar.
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 3,
                  height: isActive ? 20 : 0,
                  margin: const EdgeInsets.only(right: 9),
                  decoration: BoxDecoration(
                    color: context.theme.accentBlue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),

                Icon(
                  widget.icon,
                  size: 20,
                  color:
                      isActive
                          ? context.theme.accentBlue
                          : context.theme.textMuted,
                ),

                if (!widget.isCollapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.w400,
                        color:
                            isActive
                                ? context.theme.textPrimary
                                : context.theme.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
