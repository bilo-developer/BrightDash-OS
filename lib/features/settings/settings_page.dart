import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/theme/app_theme.dart';

import '../../core/providers/taskbar_provider.dart';
import '../../core/providers/system_controls_provider.dart';
import '../../core/services/system_info_service.dart';
import '../../core/services/privilege_service.dart';
import '../../core/providers/notification_provider.dart';

/// Winux-style Settings page with left sidebar navigation
/// and right content panel. Sub-pages: System, Personalization, Apps, Security.
class SettingsPage extends StatefulWidget {
  /// Index of the section to show initially (0=System, 1=Network, 2=Personalization, etc.)
  final int initialSection;
  const SettingsPage({super.key, this.initialSection = 0});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late int _selectedIndex;

  static const _sections = [
    ('Sistem', Icons.computer_outlined),
    ('Ağ ve İnternet', Icons.wifi_outlined),
    ('Kişiselleştirme', Icons.palette_outlined),
    ('Uygulamalar', Icons.apps_outlined),
    ('Güvenlik', Icons.shield_outlined),
    ('Hakkında', Icons.info_outline),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialSection;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // ── Left Sidebar ──
        Container(
          width: 260,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.theme.surfaceLow.withOpacity(0.5),
            border: Border(
              right: BorderSide(color: Colors.white.withOpacity(0.05)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Settings header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.settings,
                      size: 22,
                      color: context.theme.primaryContainer,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ayarlar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: context.theme.onSurface,
                          ),
                        ),
                        Text(
                          'Sistem tercihleri',
                          style: TextStyle(
                            fontSize: 11,
                            color: context.theme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Nav items
              Expanded(
                child: ListView.builder(
                  itemCount: _sections.length,
                  itemBuilder:
                      (_, i) => _NavItem(
                        icon: _sections[i].$2,
                        label: _sections[i].$1,
                        isSelected: i == _selectedIndex,
                        onTap: () => setState(() => _selectedIndex = i),
                      ),
                ),
              ),
              // Version info
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: context.theme.accentGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Sürüm 1.0.0 (Winux)',
                      style: TextStyle(
                        fontSize: 11,
                        color: context.theme.outline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // ── Right Content ──
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _buildContent(_selectedIndex),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(int index) {
    switch (index) {
      case 0:
        return const _SystemPage(key: ValueKey('system'));
      case 1:
        return const _NetworkPage(key: ValueKey('network'));
      case 2:
        return const _PersonalizationPage(key: ValueKey('personalization'));
      case 3:
        return const _AppsPage(key: ValueKey('apps'));
      case 4:
        return const _SecurityPage(key: ValueKey('security'));
      case 5:
        return const _AboutPage(key: ValueKey('about'));
      default:
        return const SizedBox.shrink();
    }
  }
}

// ─── Nav Item ───────────────────────────────────────────────────────────────

class _NavItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });
  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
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
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color:
                widget.isSelected
                    ? context.theme.primaryContainer
                    : _hover
                    ? context.theme.surfaceHigh
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(context.theme.radiusMd),
          ),
          child: Row(
            children: [
              // Active indicator
              if (widget.isSelected)
                Container(
                  width: 3,
                  height: 18,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              Icon(
                widget.icon,
                size: 20,
                color:
                    widget.isSelected
                        ? Colors.white
                        : context.theme.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight:
                      widget.isSelected ? FontWeight.w600 : FontWeight.w400,
                  color:
                      widget.isSelected
                          ? Colors.white
                          : context.theme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── System Page ────────────────────────────────────────────────────────────

class _SystemPage extends StatelessWidget {
  const _SystemPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        // Device info card
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.theme.surface,
            borderRadius: BorderRadius.circular(context.theme.radiusXl),
            border: Border.all(
              color: context.theme.outlineVariant.withOpacity(0.5),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: context.theme.primaryContainer.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.computer_rounded,
                  size: 28,
                  color: context.theme.primaryContainer,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: FutureBuilder<Map<String, dynamic>>(
                  future: SystemInfoQuickStats.getQuickStats(),
                  builder: (_, snap) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          snap.data?['cpu_name'] ?? 'Sistem Hazırlanıyor...',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: context.theme.onSurface,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: context.theme.accentGreen,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'BrightDash OS v2.0',
                              style: TextStyle(
                                fontSize: 13,
                                color: context.theme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: context.theme.surfaceHighest,
                  borderRadius: BorderRadius.circular(context.theme.radiusMd),
                ),
                child: Column(
                  children: [
                    Text(
                      'SÜRÜM',
                      style: TextStyle(
                        fontSize: 10,
                        color: context.theme.outline,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '2.0.0',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.theme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Resource gauges
        FutureBuilder<Map<String, dynamic>>(
          future: SystemInfoQuickStats.getQuickStats(),
          builder: (_, snap) {
            final d = snap.data ?? {};
            return Row(
              children: [
                Expanded(
                  child: _ResourceCard(
                    icon: Icons.memory,
                    label: 'CPU',
                    color: context.theme.primaryContainer,
                    value: '${d['cpuPercent'] ?? '--'}%',
                    detail: '${d['cpuName'] ?? 'İşlemci'}',
                    progress:
                        ((d['cpuPercent'] as num?)?.toDouble() ?? 0) / 100,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ResourceCard(
                    icon: Icons.storage,
                    label: 'BELLEK',
                    color: context.theme.accentGreen,
                    value:
                        '${d['ramUsedGb'] ?? '--'} / ${d['ramTotalGb'] ?? '--'} GB',
                    detail: 'RAM',
                    progress:
                        ((d['ramPercent'] as num?)?.toDouble() ?? 0) / 100,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ResourceCard(
                    icon: Icons.disc_full_outlined,
                    label: 'DEPOLAMA',
                    color: context.theme.accentOrange,
                    value:
                        '${d['diskUsedGb'] ?? '--'} / ${d['diskTotalGb'] ?? '--'} GB',
                    detail: 'Disk',
                    progress:
                        ((d['diskPercent'] as num?)?.toDouble() ?? 0) / 100,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 28),

        // System features
        Text(
          'Sistem Özellikleri',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: context.theme.onSurface,
          ),
        ),
        const SizedBox(height: 12),
        _FeatureRow(
          icon: Icons.monitor_outlined,
          title: 'Ekran',
          subtitle: 'Çoklu monitör ve yansıtma ayarları',
          color: context.theme.primaryContainer,
          onTap: () => _showDisplaySettings(context),
        ),
        _FeatureRow(
          icon: Icons.volume_up_outlined,
          title: 'Ses',
          subtitle: 'Ses düzeyleri, çıkış cihazları',
          color: context.theme.accentPurple,
        ),
        _FeatureRow(
          icon: Icons.bolt_outlined,
          title: 'Güç ve Pil',
          subtitle: 'Uyku modu, performans profilleri',
          color: context.theme.accentOrange,
        ),

        const SizedBox(height: 20),
        // Taskbar auto-hide
        Consumer<TaskbarProvider>(
          builder:
              (_, tp, __) => _ToggleRow(
                icon: Icons.dock_outlined,
                title: 'Taskbar Otomatik Gizle',
                subtitle: 'Kullanılmadığında taskbar\'ı gizle',
                value: tp.autoHide,
                onChanged: (_) => tp.toggleAutoHide(),
              ),
        ),
      ],
    );
  }

  void _showDisplaySettings(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.theme.surfaceHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.monitor, color: context.theme.primaryContainer),
            const SizedBox(width: 12),
            Text('Yansıt (Çoklu Monitör)', style: TextStyle(color: context.theme.onSurface, fontSize: 18)),
          ],
        ),
        content: SizedBox(
          width: 320,
          child: Consumer<SystemControlsProvider>(
            builder: (context, provider, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DisplayOptionRow(
                    icon: Icons.computer,
                    title: 'Sadece bilgisayar ekranı',
                    isSelected: provider.displayMode == 'pc_only',
                    onTap: () => provider.setDisplayMode('pc_only'),
                  ),
                  _DisplayOptionRow(
                    icon: Icons.copy,
                    title: 'Yinele',
                    isSelected: provider.displayMode == 'duplicate',
                    onTap: () => provider.setDisplayMode('duplicate'),
                  ),
                  _DisplayOptionRow(
                    icon: Icons.branding_watermark_outlined,
                    title: 'Uzat',
                    isSelected: provider.displayMode == 'extend',
                    onTap: () => provider.setDisplayMode('extend'),
                  ),
                  _DisplayOptionRow(
                    icon: Icons.desktop_windows,
                    title: 'Sadece ikinci ekran',
                    isSelected: provider.displayMode == 'second_only',
                    onTap: () => provider.setDisplayMode('second_only'),
                  ),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Kapat', style: TextStyle(color: context.theme.primary)),
          ),
        ],
      ),
    );
  }
}

class _DisplayOptionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _DisplayOptionRow({
    required this.icon,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isSelected ? context.theme.primaryContainer.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: isSelected ? Border.all(color: context.theme.primaryContainer.withOpacity(0.5)) : Border.all(color: Colors.transparent),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? context.theme.primaryContainer : context.theme.onSurfaceVariant, size: 24),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: isSelected ? context.theme.primaryContainer : context.theme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResourceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String value;
  final String detail;
  final double progress;
  const _ResourceCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.value,
    required this.detail,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: context.theme.surface,
        borderRadius: BorderRadius.circular(context.theme.radiusLg),
        border: Border.all(
          color: context.theme.outlineVariant.withOpacity(0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const Spacer(),
              Text(
                label,
                style: TextStyle(
                  color: context.theme.onSurfaceVariant,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(color: context.theme.onSurface)),
          const SizedBox(height: 4),
          Text(detail, style: TextStyle(color: context.theme.onSurfaceVariant)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: context.theme.surfaceHighest,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureRow extends StatefulWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback? onTap;
  
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    this.onTap,
  });
  @override
  State<_FeatureRow> createState() => _FeatureRowState();
}

class _FeatureRowState extends State<_FeatureRow> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: MouseRegion(
        cursor: widget.onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: _hover ? context.theme.surfaceHigh : context.theme.surface,
          borderRadius: BorderRadius.circular(context.theme.radiusLg),
          border: Border.all(
            color: context.theme.outlineVariant.withOpacity(0.3),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: widget.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, size: 20, color: widget.color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(color: context.theme.onSurface),
                  ),
                  Text(
                    widget.subtitle,
                    style: TextStyle(color: context.theme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.theme.outline),
          ],
        ),
      ),
    ));
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: context.theme.surface,
        borderRadius: BorderRadius.circular(context.theme.radiusLg),
        border: Border.all(
          color: context.theme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.theme.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: context.theme.onSurface)),
                Text(
                  subtitle,
                  style: TextStyle(color: context.theme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

// ─── Stub pages ─────────────────────────────────────────────────────────────

class _NetworkPage extends StatelessWidget {
  const _NetworkPage({super.key});
  @override
  Widget build(BuildContext context) =>
      _StubPage(title: 'Ağ ve İnternet', icon: Icons.wifi);
}

class _PersonalizationPage extends StatefulWidget {
  const _PersonalizationPage({super.key});

  @override
  State<_PersonalizationPage> createState() => _PersonalizationPageState();
}

class _PersonalizationPageState extends State<_PersonalizationPage> {
  List<String> _wallpapers = [];
  bool _isLoading = true;

  final List<Color> _solidColors = [
    const Color(0xFF0078D4), // Blue
    const Color(0xFFE81123), // Red
    const Color(0xFF107C10), // Green
    const Color(0xFF68217A), // Purple
    const Color(0xFF00B294), // Teal
    const Color(0xFFFF8C00), // Orange
    const Color(0xFF2B2B2B), // Dark Gray
    const Color(0xFF000000), // Black
  ];

  @override
  void initState() {
    super.initState();
    _loadWallpapers();
  }

  Future<void> _loadWallpapers() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final assets = manifest.listAssets();

      final wallpaperAssets =
          assets
              .where(
                (String key) =>
                    key.startsWith('assets/wallpaper/thumbnail/') &&
                    (key.endsWith('.jpg') ||
                        key.endsWith('.png') ||
                        key.endsWith('.jpeg')),
              )
              .toList();

      if (mounted) {
        setState(() {
          _wallpapers = wallpaperAssets;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      debugPrint('Failed to load wallpapers: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(32).copyWith(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Kişiselleştirme',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: context.theme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Duvar kağıdını değiştirin. Tema rengi otomatik uyarlanır.',
                style: TextStyle(color: context.theme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Arka planınızı kişiselleştirin',
                    style: TextStyle(
                      color: context.theme.onSurface,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: context.theme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.theme.outlineVariant),
                    ),
                    child: DropdownButton<bool>(
                      value: themeProvider.isSolidColor,
                      dropdownColor: context.theme.surface,
                      underline: const SizedBox(),
                      icon: Icon(
                        Icons.keyboard_arrow_down,
                        color: context.theme.onSurface,
                      ),
                      style: TextStyle(
                        color: context.theme.onSurface,
                        fontSize: 14,
                      ),
                      items: const [
                        DropdownMenuItem(value: false, child: Text('Resim')),
                        DropdownMenuItem(value: true, child: Text('Düz renk')),
                      ],
                      onChanged: (isSolid) {
                        if (isSolid == true) {
                          themeProvider.setSolidColor(
                            themeProvider.primaryColor,
                          );
                        } else {
                          themeProvider.setWallpaper(
                            themeProvider.wallpaperPath,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        Expanded(
          child:
              themeProvider.isSolidColor
                  ? _buildSolidColorGrid(themeProvider)
                  : _isLoading
                  ? Center(
                    child: CircularProgressIndicator(
                      color: context.theme.primary,
                    ),
                  )
                  : _wallpapers.isEmpty
                  ? Center(
                    child: Text(
                      'Duvar kağıdı bulunamadı',
                      style: TextStyle(color: context.theme.outline),
                    ),
                  )
                  : GridView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 16 / 9,
                        ),
                    itemCount: _wallpapers.length,
                    itemBuilder: (context, index) {
                      final thumbnailPath = _wallpapers[index];
                      // The actual wallpaper path doesn't have /thumbnail/
                      final fullPath = thumbnailPath.replaceFirst('assets/wallpaper/thumbnail/', 'assets/wallpaper/');
                      
                      final isSelected =
                          themeProvider.wallpaperPath == fullPath &&
                          !themeProvider.isSolidColor;

                      return GestureDetector(
                        onTap:
                            () => context.read<ThemeProvider>().setWallpaper(
                              fullPath,
                            ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  isSelected
                                      ? context.theme.primary
                                      : context.theme.outlineVariant,
                              width: isSelected ? 3 : 1,
                            ),
                            boxShadow:
                                isSelected
                                    ? [
                                      BoxShadow(
                                        color: context.theme.primary.withValues(
                                          alpha: 0.3,
                                        ),
                                        blurRadius: 12,
                                      ),
                                    ]
                                    : null,
                            image: DecorationImage(
                              image: AssetImage(thumbnailPath),
                              fit: BoxFit.cover,
                            ),
                          ),
                          child:
                              isSelected
                                  ? Align(
                                    alignment: Alignment.bottomRight,
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: context.theme.primary,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.check,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  )
                                  : null,
                        ),
                      );
                    },
                  ),
        ),
      ],
    );
  }

  Widget _buildSolidColorGrid(ThemeProvider themeProvider) {
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.5,
      ),
      itemCount: _solidColors.length,
      itemBuilder: (context, index) {
        final color = _solidColors[index];
        final isSelected =
            themeProvider.isSolidColor && themeProvider.primaryColor == color;

        return GestureDetector(
          onTap: () => themeProvider.setSolidColor(color),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color:
                    isSelected ? context.theme.onSurface : Colors.transparent,
                width: isSelected ? 3 : 0,
              ),
              boxShadow:
                  isSelected
                      ? [
                        BoxShadow(
                          color: color.withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ]
                      : null,
            ),
            child:
                isSelected
                    ? Center(
                      child: Icon(
                        Icons.check,
                        color:
                            color.computeLuminance() > 0.5
                                ? Colors.black
                                : Colors.white,
                      ),
                    )
                    : null,
          ),
        );
      },
    );
  }
}

class _AppsPage extends StatelessWidget {
  const _AppsPage({super.key});
  @override
  Widget build(BuildContext context) =>
      _StubPage(title: 'Uygulamalar', icon: Icons.apps);
}

class _SecurityPage extends StatelessWidget {
  const _SecurityPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        Text(
          'Güvenlik Duvarı & İzinler',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.theme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Uygulama izinlerini ve güvenlik politikalarını yönetin.',
          style: TextStyle(color: context.theme.onSurfaceVariant),
        ),
        const SizedBox(height: 24),
        _FeatureRow(
          icon: Icons.pin_outlined,
          title: 'PIN Değiştir',
          subtitle: 'Kilit ekranı PIN kodunu değiştir',
          color: context.theme.primaryContainer,
        ),
        _FeatureRow(
          icon: Icons.checklist,
          title: 'Beyaz Liste',
          subtitle: 'İzin verilen uygulamaları yönet',
          color: context.theme.accentGreen,
        ),
        _FeatureRow(
          icon: Icons.block,
          title: 'Kara Liste',
          subtitle: 'Engellenen uygulamaları yönet',
          color: context.theme.accentRed,
        ),
        _FeatureRow(
          icon: Icons.security,
          title: 'Firejail',
          subtitle: 'Sandbox profilleri',
          color: context.theme.accentPurple,
        ),
        _FeatureRow(
          icon: Icons.admin_panel_settings_rounded,
          title: 'Yetkilendirme Ekranı Testi (UAC)',
          subtitle: 'Root izin ekranını test et',
          color: context.theme.accentRed,
          onTap: () async {
            // Test root command
            final result = await PrivilegeService.runAsRoot(
              ['echo', 'UAC test basarili'],
              actionDescription: 'Gelişmiş güvenlik ayarlarını değiştirmek için yönetici izni gerekiyor.',
            );
            
            if (context.mounted && result.exitCode == 0) {
              context.read<NotificationProvider>().addNotification(
                category: 'Güvenlik',
                icon: Icons.verified_user_rounded,
                title: 'Yetkilendirme Başarılı',
                body: 'Şifre doğru. Komut root olarak çalıştırıldı.',
              );
            }
          },
        ),
      ],
    );
  }
}

class _AboutPage extends StatelessWidget {
  const _AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        Text(
          'Sistem Hakkında',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: context.theme.onSurface,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: context.theme.surface,
            borderRadius: BorderRadius.circular(context.theme.radiusXl),
            border: Border.all(
              color: context.theme.outlineVariant.withOpacity(0.5),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.terminal_rounded,
                size: 48,
                color: context.theme.primaryContainer,
              ),
              SizedBox(height: 8),
              Text(
                'Sürüm 2.0.0 (Trixie)',
                style: TextStyle(fontSize: 14, color: context.theme.onSurface),
              ),
              SizedBox(height: 4),
              Text(
                'Debian 13 tabanlı güvenli kiosk dağıtımı',
                style: TextStyle(
                  fontSize: 13,
                  color: context.theme.onSurfaceVariant,
                ),
              ),
              SizedBox(height: 16),
              Divider(color: context.theme.outlineVariant),
              SizedBox(height: 16),
              Text(
                'Bileşenler:',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurface,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '• Cage Wayland Compositor',
                style: TextStyle(
                  fontSize: 12,
                  color: context.theme.onSurfaceVariant,
                ),
              ),
              Text(
                '• Flutter Shell (Dart)',
                style: TextStyle(
                  fontSize: 12,
                  color: context.theme.onSurfaceVariant,
                ),
              ),
              Text(
                '• Firejail Sandbox',
                style: TextStyle(
                  fontSize: 12,
                  color: context.theme.onSurfaceVariant,
                ),
              ),
              Text(
                '• GRUB2 UEFI Bootloader',
                style: TextStyle(
                  fontSize: 12,
                  color: context.theme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StubPage extends StatelessWidget {
  final String title;
  final IconData icon;
  const _StubPage({required this.title, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: context.theme.outline),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(fontSize: 20, color: context.theme.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'Bu bölüm yapım aşamasındadır.',
            style: TextStyle(color: context.theme.outline),
          ),
        ],
      ),
    );
  }
}
