import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/app_launcher_provider.dart';
import '../../core/models/app_entry.dart';

/// A modern, Raycast/Spotlight-style app launcher for BrightDash OS.
///
/// Discards the traditional Windows "Grid + Footer" design in favor of a
/// sleek, keyboard-friendly command palette style.
class StartMenu extends StatefulWidget {
  final VoidCallback onClose;
  final VoidCallback onSettingsOpen;
  final VoidCallback onLock;
  final void Function(String builtinId)? onBuiltinLaunch;

  const StartMenu({
    super.key,
    required this.onClose,
    required this.onSettingsOpen,
    required this.onLock,
    this.onBuiltinLaunch,
  });

  @override
  State<StartMenu> createState() => _StartMenuState();
}

class _StartMenuState extends State<StartMenu>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;
  
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _scaleAnim = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _animCtrl.forward();

    _searchCtrl.addListener(() {
      setState(() {
        _searchQuery = _searchCtrl.text;
      });
    });
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _closeMenu() async {
    await _animCtrl.reverse();
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Backdrop
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _closeMenu,
          child: FadeTransition(
            opacity: _fadeAnim,
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),
        ),

        // Raycast-style floating palette
        Align(
          alignment: Alignment.center,
          child: AnimatedBuilder(
            animation: _animCtrl,
            builder: (_, child) {
              return Transform.scale(
                scale: _scaleAnim.value,
                child: Opacity(opacity: _fadeAnim.value, child: child),
              );
            },
            child: Padding(
              padding: const EdgeInsets.only(bottom: 60), // slightly above center
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                  child: Container(
                    width: 650,
                    height: 500,
                    decoration: BoxDecoration(
                      color: context.theme.surface.withOpacity(0.75),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.15),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.5),
                          blurRadius: 40,
                          offset: const Offset(0, 15),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Large Search Header
                        _buildSearchHeader(context),
                        
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.white.withOpacity(0.1),
                        ),

                        // App List Body
                        Expanded(
                          child: _buildAppList(context),
                        ),

                        Divider(
                          height: 1,
                          thickness: 1,
                          color: Colors.white.withOpacity(0.1),
                        ),

                        // Minimal Footer
                        _buildFooter(context),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: context.theme.surface.withOpacity(0.3),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            size: 28,
            color: context.theme.primary.withOpacity(0.8),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              autofocus: true,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                color: context.theme.onSurface,
              ),
              decoration: InputDecoration(
                hintText: 'Uygulama ara veya komut yaz...',
                hintStyle: TextStyle(
                  color: context.theme.onSurfaceVariant.withOpacity(0.5),
                  fontSize: 22,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              onTap: () => _searchCtrl.clear(),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: context.theme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAppList(BuildContext context) {
    return Consumer<AppLauncherProvider>(
      builder: (context, provider, _) {
        final allApps = provider.allApps;
        List<AppEntry> results = allApps;

        if (_searchQuery.isNotEmpty) {
          results = allApps
              .where((a) => a.name.toLowerCase().contains(_searchQuery.toLowerCase()))
              .toList();
        }

        if (results.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 48,
                  color: context.theme.onSurfaceVariant.withOpacity(0.2),
                ),
                const SizedBox(height: 16),
                Text(
                  'Sonuç bulunamadı',
                  style: TextStyle(
                    fontSize: 16,
                    color: context.theme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final app = results[index];
            return _AppListItem(
              app: app,
              onTap: () {
                if (app.executablePath.startsWith('__builtin:')) {
                  final id = app.executablePath.replaceFirst('__builtin:', '');
                  _closeMenu();
                  widget.onBuiltinLaunch?.call(id);
                } else {
                  provider.launchApp(app);
                  _closeMenu();
                }
              },
            );
          },
        );
      },
    );
  }

  Widget _buildFooter(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: context.theme.surface.withOpacity(0.4),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [context.theme.primary, context.theme.primaryContainer],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: const Icon(Icons.person_outline_rounded, size: 16, color: Colors.white),
              ),
              const SizedBox(width: 12),
              Text(
                'Sistem Yönetimi',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurface,
                ),
              ),
            ],
          ),
          Row(
            children: [
              _FooterIconButton(
                icon: Icons.settings_outlined,
                tooltip: 'Ayarlar',
                onTap: () {
                  _closeMenu();
                  widget.onSettingsOpen();
                },
              ),
              const SizedBox(width: 8),
              _FooterIconButton(
                icon: Icons.power_settings_new_rounded,
                tooltip: 'Kilitle',
                color: Colors.redAccent,
                onTap: () {
                  _closeMenu();
                  widget.onLock();
                },
              ),
            ],
          )
        ],
      ),
    );
  }
}

class _AppListItem extends StatefulWidget {
  final AppEntry app;
  final VoidCallback onTap;

  const _AppListItem({required this.app, required this.onTap});

  @override
  State<_AppListItem> createState() => _AppListItemState();
}

class _AppListItemState extends State<_AppListItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.symmetric(vertical: 2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _hover
                ? context.theme.primaryContainer.withOpacity(0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _hover
                  ? context.theme.primaryContainer.withOpacity(0.3)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.theme.primaryContainer.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  widget.app.fallbackIcon,
                  size: 20,
                  color: context.theme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.app.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.theme.onSurface,
                      ),
                    ),
                    if (widget.app.executablePath.isNotEmpty)
                      Text(
                        widget.app.executablePath,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.theme.onSurfaceVariant.withOpacity(0.7),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.app.category.isNotEmpty ? widget.app.category : 'Uygulama',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: context.theme.onSurfaceVariant,
                  ),
                ),
              ),
              if (_hover) ...[
                const SizedBox(width: 12),
                Icon(
                  Icons.keyboard_return_rounded,
                  size: 16,
                  color: context.theme.primary.withOpacity(0.6),
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final Color? color;

  const _FooterIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.color,
  });

  @override
  State<_FooterIconButton> createState() => _FooterIconButtonState();
}

class _FooterIconButtonState extends State<_FooterIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = widget.color ?? context.theme.onSurfaceVariant;
    
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _hover
                  ? iconColor.withOpacity(0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              widget.icon,
              size: 20,
              color: _hover ? iconColor : context.theme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
