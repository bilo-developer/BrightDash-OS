import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/privilege_service.dart';
import '../../../core/providers/notification_provider.dart';
import 'package:provider/provider.dart';
/// Built-in app store for BrightDash OS.
class AppStoreApp extends StatefulWidget {
  const AppStoreApp({super.key});

  @override
  State<AppStoreApp> createState() => _AppStoreAppState();
}

enum PackageType { apt, flatpak }

class _StoreApp {
  final String name;
  final String description;
  final String category;
  final IconData icon;
  final String package; // apt package name or flatpak app id
  final PackageType type;
  final Color accentColor;
  bool isInstalled;
  bool isInstalling;

  _StoreApp({
    required this.name,
    required this.description,
    required this.category,
    required this.icon,
    required this.package,
    this.type = PackageType.flatpak, // Varsayılan olarak modern Flatpak
    required this.accentColor,
    this.isInstalled = false,
    this.isInstalling = false,
  });
}

class _AppStoreAppState extends State<AppStoreApp> {
  String _selectedCategory = 'Tümü';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();

  final List<_StoreApp> _apps = [
    _StoreApp(name: 'Firefox', description: 'Hızlı ve güvenli web tarayıcı', category: 'İnternet', icon: Icons.language, package: 'org.mozilla.firefox', accentColor: const Color(0xFFFF7139)),
    _StoreApp(name: 'Chromium', description: 'Açık kaynak Chromium tarayıcı', category: 'İnternet', icon: Icons.public, package: 'org.chromium.Chromium', accentColor: const Color(0xFF4285F4)),
    _StoreApp(name: 'Thunderbird', description: 'E-posta istemcisi', category: 'İnternet', icon: Icons.email_outlined, package: 'org.mozilla.Thunderbird', accentColor: const Color(0xFF0A84FF)),
    _StoreApp(name: 'VLC', description: 'Her formatı oynatır', category: 'Multimedya', icon: Icons.play_circle_outline, package: 'org.videolan.VLC', accentColor: const Color(0xFFFF8800)),
    _StoreApp(name: 'Spotify', description: 'Müzik ve Podcast platformu', category: 'Multimedya', icon: Icons.library_music_rounded, package: 'com.spotify.Client', accentColor: const Color(0xFF1DB954)),
    _StoreApp(name: 'GIMP', description: 'Gelişmiş resim düzenleme', category: 'Grafik', icon: Icons.brush_outlined, package: 'org.gimp.GIMP', accentColor: const Color(0xFF84734A)),
    _StoreApp(name: 'Inkscape', description: 'Vektör grafik editörü', category: 'Grafik', icon: Icons.draw_outlined, package: 'org.inkscape.Inkscape', accentColor: const Color(0xFF000000)),
    _StoreApp(name: 'LibreOffice', description: 'Ofis paketi', category: 'Ofis', icon: Icons.description_outlined, package: 'org.libreoffice.LibreOffice', accentColor: const Color(0xFF18A303)),
    _StoreApp(name: 'VS Code', description: 'Kod editörü', category: 'Geliştirme', icon: Icons.code, package: 'com.visualstudio.code', accentColor: const Color(0xFF007ACC)),
    _StoreApp(name: 'Git', description: 'Versiyon kontrol sistemi', category: 'Geliştirme', icon: Icons.merge_type, package: 'git', type: PackageType.apt, accentColor: const Color(0xFFF05032)),
    _StoreApp(name: 'Node.js', description: 'JavaScript runtime', category: 'Geliştirme', icon: Icons.javascript, package: 'nodejs', type: PackageType.apt, accentColor: const Color(0xFF339933)),
    _StoreApp(name: 'Python 3', description: 'Python programlama dili', category: 'Geliştirme', icon: Icons.terminal, package: 'python3', type: PackageType.apt, accentColor: const Color(0xFF3776AB)),
    _StoreApp(name: 'Docker', description: 'Container platformu', category: 'Geliştirme', icon: Icons.inventory_2_outlined, package: 'docker.io', type: PackageType.apt, accentColor: const Color(0xFF2496ED)),
    _StoreApp(name: 'Blender', description: '3D modelleme ve animasyon', category: 'Grafik', icon: Icons.view_in_ar, package: 'org.blender.Blender', accentColor: const Color(0xFFEA7600)),
    _StoreApp(name: 'Audacity', description: 'Ses düzenleme aracı', category: 'Multimedya', icon: Icons.graphic_eq, package: 'org.audacityteam.Audacity', accentColor: const Color(0xFF0000CC)),
    _StoreApp(name: 'Telegram', description: 'Mesajlaşma uygulaması', category: 'İnternet', icon: Icons.send_rounded, package: 'org.telegram.desktop', accentColor: const Color(0xFF0088CC)),
    _StoreApp(name: 'FileZilla', description: 'FTP/SFTP istemcisi', category: 'İnternet', icon: Icons.cloud_upload_outlined, package: 'org.filezillaproject.Filezilla', accentColor: const Color(0xFFBF0000)),
    _StoreApp(name: 'OBS Studio', description: 'Ekran kaydı ve canlı yayın', category: 'Multimedya', icon: Icons.videocam_outlined, package: 'com.obsproject.Studio', accentColor: const Color(0xFF302E31)),
    _StoreApp(name: 'KeePassXC', description: 'Şifre yöneticisi', category: 'Güvenlik', icon: Icons.lock_outlined, package: 'org.keepassxc.KeePassXC', accentColor: const Color(0xFF6CAC4D)),
    _StoreApp(name: 'Wireshark', description: 'Ağ trafik analizi', category: 'Güvenlik', icon: Icons.analytics_outlined, package: 'org.wireshark.Wireshark', accentColor: const Color(0xFF1679A7)),
    _StoreApp(name: 'htop', description: 'İnteraktif süreç izleyici', category: 'Sistem', icon: Icons.monitor_heart_outlined, package: 'htop', type: PackageType.apt, accentColor: const Color(0xFF00AA00)),
    _StoreApp(name: 'neofetch', description: 'Sistem bilgisi aracı', category: 'Sistem', icon: Icons.info_outline, package: 'neofetch', type: PackageType.apt, accentColor: const Color(0xFF7EB8DA)),
    _StoreApp(name: 'Flameshot', description: 'Ekran görüntüsü aracı', category: 'Sistem', icon: Icons.screenshot_outlined, package: 'org.flameshot.Flameshot', accentColor: const Color(0xFF00B4D8)),
  ];

  List<String> get _categories {
    final cats = _apps.map((a) => a.category).toSet().toList()..sort();
    return ['Tümü', ...cats];
  }

  List<_StoreApp> get _filteredApps {
    var results = _apps.toList();
    if (_selectedCategory != 'Tümü') {
      results = results.where((a) => a.category == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      results = results.where((a) =>
          a.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.description.toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    return results;
  }

  Future<void> _installApp(_StoreApp app) async {
    setState(() => app.isInstalling = true);
    try {
      if (Platform.isLinux) {
        ProcessResult result;
        if (app.type == PackageType.flatpak) {
          // Ensure flathub repo exists
          await Process.run('flatpak', ['remote-add', '--if-not-exists', '--user', 'flathub', 'https://dl.flathub.org/repo/flathub.flatpakrepo']);
          result = await Process.run('flatpak', ['install', '--user', '-y', 'flathub', app.package]);
        } else {
          result = await PrivilegeService.runAsRoot(
            ['apt-get', 'install', '-y', app.package],
            actionDescription: '${app.name} uygulamasını kurmak için yönetici izni gerekiyor.',
          );
        }
        if (result.exitCode == 0) {
          setState(() => app.isInstalled = true);
          if (mounted) {
            context.read<NotificationProvider>().addNotification(
              category: 'Mağaza',
              icon: Icons.check_circle_rounded,
              title: 'Kurulum Tamamlandı',
              body: '${app.name} başarıyla sisteme yüklendi.',
            );
          }
        } else {
          debugPrint('Install failed: ${result.stderr}');
        }
      } else {
        // Mock success for Windows UI test
        await Future.delayed(const Duration(seconds: 2));
        setState(() => app.isInstalled = true);
        if (mounted) {
          context.read<NotificationProvider>().addNotification(
            category: 'Mağaza',
            icon: Icons.check_circle_rounded,
            title: 'Kurulum Tamamlandı',
            body: '${app.name} başarıyla (Mock) sisteme yüklendi.',
          );
        }
      }
    } catch (e) {
      debugPrint('Install exception: $e');
    }
    if (mounted) setState(() => app.isInstalling = false);
  }

  Future<void> _removeApp(_StoreApp app) async {
    setState(() => app.isInstalling = true);
    try {
      if (Platform.isLinux) {
        ProcessResult result;
        if (app.type == PackageType.flatpak) {
          result = await Process.run('flatpak', ['uninstall', '--user', '-y', app.package]);
        } else {
          result = await PrivilegeService.runAsRoot(
            ['apt-get', 'remove', '-y', app.package],
            actionDescription: '${app.name} uygulamasını sistemden kaldırmak için yönetici izni gerekiyor.',
          );
        }
        if (result.exitCode == 0) {
          setState(() => app.isInstalled = false);
        } else {
          debugPrint('Remove failed: ${result.stderr}');
        }
      } else {
        // Mock success for Windows UI test
        await Future.delayed(const Duration(seconds: 1));
        setState(() => app.isInstalled = false);
      }
    } catch (e) {
      debugPrint('Remove exception: $e');
    }
    if (mounted) setState(() => app.isInstalling = false);
  }

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() => _searchQuery = _searchCtrl.text));
    _checkInstalled();
  }

  Future<void> _checkInstalled() async {
    if (!Platform.isLinux) return;
    
    // 1. Check flatpak apps
    try {
      final flatpakResult = await Process.run('flatpak', ['list', '--app', '--columns=application']);
      if (flatpakResult.exitCode == 0) {
        final installedFlatpaks = flatpakResult.stdout.toString().split('\n').map((s) => s.trim()).toList();
        for (final app in _apps.where((a) => a.type == PackageType.flatpak)) {
          if (installedFlatpaks.contains(app.package)) {
            setState(() => app.isInstalled = true);
          }
        }
      }
    } catch (_) {}

    // 2. Check apt apps
    for (final app in _apps.where((a) => a.type == PackageType.apt)) {
      try {
        final result = await Process.run('which', [app.package.split('.').first]);
        if (result.exitCode == 0) {
          setState(() => app.isInstalled = true);
        } else {
          final dpkg = await Process.run('dpkg', ['-s', app.package]);
          if (dpkg.exitCode == 0) {
            setState(() => app.isInstalled = true);
          }
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.background,
      child: Column(
        children: [
          // Header
          _buildHeader(context),
          // Body
          Expanded(
            child: Row(
              children: [
                // Sidebar categories
                _buildSidebar(context),
                // App grid
                Expanded(child: _buildAppGrid(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      decoration: BoxDecoration(
        color: context.theme.surface.withOpacity(0.4),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [context.theme.primaryContainer, context.theme.accentPurple],
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.store_rounded, size: 20, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Text('Uygulama Mağazası', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.theme.onSurface)),
          const Spacer(),
          // Search
          SizedBox(
            width: 260,
            height: 36,
            child: TextField(
              controller: _searchCtrl,
              style: TextStyle(fontSize: 13, color: context.theme.onSurface),
              decoration: InputDecoration(
                hintText: 'Uygulama ara...',
                hintStyle: TextStyle(fontSize: 13, color: context.theme.outline),
                prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.theme.outline),
                filled: true,
                fillColor: context.theme.surfaceHigh,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: context.theme.outlineVariant),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: context.theme.outlineVariant.withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: context.theme.primaryContainer),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    return Container(
      width: 160,
      decoration: BoxDecoration(
        color: context.theme.surface.withOpacity(0.2),
        border: Border(
          right: BorderSide(color: Colors.white.withOpacity(0.05)),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        children: _categories.map((cat) {
          final selected = cat == _selectedCategory;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: selected ? context.theme.primaryContainer.withOpacity(0.15) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? context.theme.primaryContainer.withOpacity(0.3) : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _getCategoryIcon(cat),
                      size: 16,
                      color: selected ? context.theme.primaryContainer : context.theme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      cat,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                        color: selected ? context.theme.primaryContainer : context.theme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  IconData _getCategoryIcon(String cat) {
    switch (cat) {
      case 'Tümü': return Icons.apps_rounded;
      case 'İnternet': return Icons.language;
      case 'Multimedya': return Icons.play_circle_outline;
      case 'Grafik': return Icons.brush_outlined;
      case 'Geliştirme': return Icons.code;
      case 'Ofis': return Icons.description_outlined;
      case 'Güvenlik': return Icons.shield_outlined;
      case 'Sistem': return Icons.settings_outlined;
      default: return Icons.extension;
    }
  }

  Widget _buildAppGrid(BuildContext context) {
    final apps = _filteredApps;
    if (apps.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off_rounded, size: 48, color: context.theme.outline.withOpacity(0.3)),
            const SizedBox(height: 12),
            Text('Uygulama bulunamadı', style: TextStyle(color: context.theme.outline)),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 300,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.0,
      ),
      itemCount: apps.length,
      itemBuilder: (context, index) => _AppCard(
        app: apps[index],
        onInstall: () => _installApp(apps[index]),
        onRemove: () => _removeApp(apps[index]),
      ),
    );
  }
}

class _AppCard extends StatefulWidget {
  final _StoreApp app;
  final VoidCallback onInstall;
  final VoidCallback onRemove;

  const _AppCard({required this.app, required this.onInstall, required this.onRemove});

  @override
  State<_AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<_AppCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _hover
              ? context.theme.surfaceHigh
              : context.theme.surface.withOpacity(0.5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: _hover
                ? app.accentColor.withOpacity(0.3)
                : context.theme.outlineVariant.withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            // App Icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: app.accentColor.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(app.icon, size: 24, color: app.accentColor),
            ),
            const SizedBox(width: 12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    app.name,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: context.theme.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    app.description,
                    style: TextStyle(fontSize: 11, color: context.theme.outline),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  // Install button
                  GestureDetector(
                    onTap: app.isInstalling ? null : (app.isInstalled ? widget.onRemove : widget.onInstall),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: app.isInstalled
                              ? Colors.white.withOpacity(0.05)
                              : app.accentColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: app.isInstalled
                                ? context.theme.outlineVariant.withOpacity(0.3)
                                : app.accentColor.withOpacity(0.3),
                          ),
                        ),
                        child: app.isInstalling
                            ? SizedBox(
                                width: 12,
                                height: 12,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: app.accentColor,
                                ),
                              )
                            : Text(
                                app.isInstalled ? 'Kaldır' : 'Yükle',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: app.isInstalled
                                      ? context.theme.outline
                                      : app.accentColor,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
