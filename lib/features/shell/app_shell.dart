import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/providers/system_controls_provider.dart';
import '../../core/providers/app_launcher_provider.dart';
import '../desktop/desktop_page.dart';
import '../desktop/start_menu.dart';
import '../desktop/notification_center.dart';
import '../desktop/notification_overlay.dart';
import '../desktop/uac_dialog.dart';
import '../../core/services/privilege_service.dart';
import '../settings/settings_page.dart';
import '../control_center/control_center.dart';
import '../apps/file_explorer/file_explorer_app.dart';
import '../apps/terminal/terminal_app.dart';
import '../apps/notepad/notepad_app.dart';
import '../apps/photo_viewer/photo_viewer_app.dart';
import '../apps/video_player/video_player_app.dart';
import '../apps/store/app_store_app.dart';
import '../../core/providers/notification_provider.dart';
import '../../core/services/ocr_service.dart';
import 'calendar_clock_panel.dart';
import 'taskbar.dart';
import '../setup/setup_screen.dart';
import '../apps/phone_link/phone_link_app.dart';

enum _AppType { settings, fileExplorer, terminal, notepad, photoViewer, videoPlayer, appStore, phoneLink }

/// Top-level shell: Desktop + overlays + floating taskbar.
class AppShell extends StatefulWidget {
  final VoidCallback onLock;
  final bool showSetupOnStart;
  static void Function(String type, String? data)? openApp;

  const AppShell({super.key, required this.onLock, this.showSetupOnStart = false});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _OpenWindow {
  final _AppType type;
  final String title;
  final int initialData;
  final String? stringData;
  Offset pos;
  Size size;
  bool maximized;
  bool minimized;
  Offset? restorePos;
  Size? restoreSize;

  _OpenWindow({
    required this.type,
    required this.title,
    this.initialData = 0,
    this.stringData,
    this.pos = const Offset(80, 60),
    this.size = const Size(900, 600),
    this.maximized = false,
    this.minimized = false,
  });
}

class _AppShellState extends State<AppShell> {
  bool _startMenuOpen = false;
  bool _notificationOpen = false;
  bool _controlCenterOpen = false;
  bool _calendarOpen = false;
  bool _altTabOpen = false;
  int _altTabIndex = 0;

  final List<_OpenWindow> _openWindows = [];

  bool _setupOpen = false;

  @override
  void initState() {
    super.initState();
    _setupOpen = widget.showSetupOnStart;
    HardwareKeyboard.instance.addHandler(_handleGlobalKey);
    AppShell.openApp = _handleOpenApp;
    
    // Register the UAC (Polkit) dialog handler
    PrivilegeService.requestPasswordDialog = (desc) async {
      if (!mounted) return null;
      return await UacDialog.show(context, desc);
    };
  }

  void _handleOpenApp(String type, String? data) {
    if (!mounted) return;
    switch (type) {
      case 'photoViewer':
        _openPhotoViewer(data);
        break;
      case 'videoPlayer':
        _openVideoPlayer(data);
        break;
      case 'notepad':
        _openNotepad(); // you can pass data if notepad supports it
        break;
      case 'terminal':
        _openTerminal();
        break;
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleGlobalKey);
    super.dispose();
  }

  bool _handleGlobalKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.tab && HardwareKeyboard.instance.isAltPressed) {
      if (_openWindows.isEmpty) return false;
      setState(() {
        _altTabOpen = true;
        _altTabIndex = (_altTabIndex + 1) % _openWindows.length;
      });
      return true;
    }
    if (event is KeyUpEvent && event.logicalKey == LogicalKeyboardKey.altLeft) {
      if (_altTabOpen && _openWindows.isNotEmpty) {
        final win = _openWindows[_altTabIndex];
        win.minimized = false;
        _bringToFront(win);
      }
      setState(() => _altTabOpen = false);
      return false;
    }
    // Alt+S → OCR capture
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyS && HardwareKeyboard.instance.isAltPressed) {
      _triggerOcr();
      return true;
    }
    return false;
  }

  Future<void> _triggerOcr() async {
    final text = await OcrService.captureAndRecognize();
    if (text != null && text.isNotEmpty && mounted) {
      final notifProvider = Provider.of<NotificationProvider>(context, listen: false);
      notifProvider.addNotification(
        category: 'Sistem',
        title: 'OCR Tamamlandı',
        body: '${text.length} karakter panoya kopyalandı.',
        icon: Icons.document_scanner_outlined,
      );
    }
  }

  void _toggleStartMenu() {
    setState(() {
      _startMenuOpen = !_startMenuOpen;
      if (_startMenuOpen) {
        _notificationOpen = false;
        _controlCenterOpen = false;
      }
    });
  }

  void _closeStartMenu() => setState(() => _startMenuOpen = false);

  void _toggleNotifications() {
    setState(() {
      _notificationOpen = !_notificationOpen;
      if (_notificationOpen) {
        _startMenuOpen = false;
        _controlCenterOpen = false;
      }
    });
  }

  void _closeNotifications() => setState(() => _notificationOpen = false);

  void _toggleControlCenter() {
    setState(() {
      _controlCenterOpen = !_controlCenterOpen;
      if (_controlCenterOpen) {
        _startMenuOpen = false;
        _notificationOpen = false;
      }
    });
  }

  void _closeControlCenter() => setState(() => _controlCenterOpen = false);

  void _toggleCalendar() {
    setState(() {
      _calendarOpen = !_calendarOpen;
      if (_calendarOpen) {
        _startMenuOpen = false;
        _notificationOpen = false;
        _controlCenterOpen = false;
      }
    });
  }

  void _closeCalendar() => setState(() => _calendarOpen = false);

  void _openApp(_AppType type, String title, {Size? size, int initialData = 0, String? stringData}) {
    setState(() {
      // Don't open duplicate windows of the same type
      final existing = _openWindows.indexWhere((w) => w.type == type);
      if (existing != -1) {
        // Unminimize and bring to front
        final win = _openWindows.removeAt(existing);
        win.minimized = false;
        if (stringData != null) {
          // Replace window data if opening a new file
          _openWindows.add(_OpenWindow(
            type: type,
            title: title,
            initialData: initialData,
            stringData: stringData,
            pos: win.pos,
            size: win.size,
          ));
        } else {
          _openWindows.add(win);
        }
      } else {
        final offset = Offset(80.0 + _openWindows.length * 30, 60.0 + _openWindows.length * 30);
        _openWindows.add(_OpenWindow(
          type: type,
          title: title,
          initialData: initialData,
          stringData: stringData,
          pos: offset,
          size: size ?? const Size(900, 600),
        ));
      }
      _startMenuOpen = false;
      _notificationOpen = false;
      _controlCenterOpen = false;
    });
  }

  void _openSettings() => _openApp(_AppType.settings, 'Ayarlar');
  void _openWallpaperSettings() => _openApp(_AppType.settings, 'Ayarlar', initialData: 2);
  void _openFileExplorer() => _openApp(_AppType.fileExplorer, 'Dosyalar');
  void _openTerminal() => _openApp(_AppType.terminal, 'Terminal', size: const Size(800, 500));
  void _openNotepad() => _openApp(_AppType.notepad, 'Not Defteri', size: const Size(700, 500));
  void _openPhotoViewer([String? path]) => _openApp(_AppType.photoViewer, 'Fotoğraf', stringData: path);
  void _openVideoPlayer([String? path]) => _openApp(_AppType.videoPlayer, 'Video Oynatıcı', size: const Size(800, 550), stringData: path);
  void _openAppStore() => _openApp(_AppType.appStore, 'Mağaza', size: const Size(1000, 650));
  void _openPhoneLink() => _openApp(_AppType.phoneLink, 'Telefon Bağlantısı', size: const Size(850, 600));

  void _closeWindow(_OpenWindow win) {
    setState(() => _openWindows.remove(win));
  }

  void _minimizeWindow(_OpenWindow win) {
    setState(() => win.minimized = true);
  }

  void _toggleMaximize(_OpenWindow win) {
    setState(() {
      if (win.maximized) {
        win.pos = win.restorePos ?? const Offset(80, 60);
        win.size = win.restoreSize ?? const Size(900, 600);
        win.maximized = false;
      } else {
        win.restorePos = win.pos;
        win.restoreSize = win.size;
        win.pos = Offset.zero;
        final screen = MediaQuery.of(context).size;
        win.size = Size(screen.width, screen.height - 70);
        win.maximized = true;
      }
    });
  }

  void _bringToFront(_OpenWindow win) {
    setState(() {
      _openWindows.remove(win);
      _openWindows.add(win);
    });
  }

  void _launchWebBrowser() async {
    try {
      if (Platform.isLinux) {
        // Launch Firefox directly (bypasses whitelist since this is a built-in OS action)
        await Process.start('firefox', [], mode: ProcessStartMode.detached, environment: {
          'WAYLAND_DISPLAY': Platform.environment['WAYLAND_DISPLAY'] ?? 'wayland-0',
          'XDG_RUNTIME_DIR': Platform.environment['XDG_RUNTIME_DIR'] ?? '/run/user/1000',
        });
      } else {
        // Windows: open default browser
        await Process.start('cmd', ['/c', 'start', 'https://google.com'], mode: ProcessStartMode.detached);
      }
    } catch (e) {
      debugPrint('Failed to launch browser: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.theme.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Layer 0: Top Status Bar ──
          _TopStatusBar(
            openWindows: _openWindows,
            onWindowTap: (win) {
              if (win.minimized) {
                setState(() => win.minimized = false);
                _bringToFront(win);
              } else {
                _minimizeWindow(win);
              }
            },
            onSystemTrayTap: _toggleControlCenter,
            onNotificationTap: _toggleNotifications,
            onClockTap: _toggleCalendar,
          ),

          // ── Layer 1: Desktop ──
          Positioned.fill(
            top: 40,
            child: DesktopPage(
              onAppLaunch: (appId) {
                switch (appId) {
                  case 'home':
                    _openFileExplorer();
                    break;
                  case 'terminal':
                    _openTerminal();
                    break;
                  case 'browser':
                    _launchWebBrowser();
                    break;
                  case 'settings':
                    _openSettings();
                    break;
                  case 'wallpaper':
                    _openWallpaperSettings();
                    break;
                }
              },
            ),
          ),

          // ── Layer 2: Open Windows ──
          for (final win in _openWindows)
            _buildFloatingWindow(context, win),

          // ── Layer 2.5: Setup Screen (OOBE) ──
          if (_setupOpen)
            Positioned.fill(
              top: 40,
              child: SetupScreen(
                onComplete: () {
                  setState(() => _setupOpen = false);
                  // Reload apps to show newly installed ones (Vivaldi, Telegram) on desktop
                  if (mounted) {
                    context.read<AppLauncherProvider>().scanInstalledApps();
                  }
                },
              ),
            ),

          // ── Layer 3: Start Menu ──
          if (_startMenuOpen)
            Positioned.fill(
              child: StartMenu(
                onClose: _closeStartMenu,
                onSettingsOpen: _openSettings,
                onLock: widget.onLock,
                onBuiltinLaunch: (id) {
                  switch (id) {
                    case 'files': _openFileExplorer(); break;
                    case 'terminal': _openTerminal(); break;
                    case 'settings': _openSettings(); break;
                    case 'notepad': _openNotepad(); break;
                    case 'phonelink': _openPhoneLink(); break;
                    case 'photos': _openPhotoViewer(); break;
                    case 'video': _openVideoPlayer(); break;
                    case 'store': _openAppStore(); break;
                  }
                },
              ),
            ),

          // ── Layer 4: Notification Center ──
          if (_notificationOpen)
            Positioned.fill(
              child: NotificationCenter(onClose: _closeNotifications),
            ),

          // ── Layer 5: Control Center ──
          if (_controlCenterOpen)
            Positioned.fill(
              child: ControlCenter(
                onClose: _closeControlCenter,
                onLock: widget.onLock,
                onOpenSettings: _openSettings,
              ),
            ),

          // ── Layer 5b: Calendar Clock Panel ──
          if (_calendarOpen)
            Positioned.fill(
              child: CalendarClockPanel(onClose: _closeCalendar),
            ),

          // ── Layer 6: Taskbar ──
          WinuxTaskbar(
            onStartTap: _toggleStartMenu,
            onSettingsTap: _openSettings,
            onFileTap: _openFileExplorer,
            onTerminalTap: _openTerminal,
            onWebTap: _launchWebBrowser,
            hasFileExplorer: _openWindows.any((w) => w.type == _AppType.fileExplorer),
            hasTerminal: _openWindows.any((w) => w.type == _AppType.terminal),
            hasSettings: _openWindows.any((w) => w.type == _AppType.settings),
          ),

          // ── Layer 7: Alt+Tab Overlay ──
          if (_altTabOpen && _openWindows.isNotEmpty)
            _AltTabOverlay(
              windows: _openWindows,
              selectedIndex: _altTabIndex,
            ),

          // ── Layer 8: Notification Overlay (Toasts) ──
          const NotificationOverlay(),
        ],
      ),
    );
  }

  Widget _buildWindowContent(_OpenWindow win) {
    switch (win.type) {
      case _AppType.settings:
        return SettingsPage(initialSection: win.initialData);
      case _AppType.fileExplorer:
        return const FileExplorerApp();
      case _AppType.terminal:
        return const TerminalApp();
      case _AppType.notepad:
        return const NotepadApp();
      case _AppType.photoViewer:
        return PhotoViewerApp(initialPath: win.stringData);
      case _AppType.videoPlayer:
        return VideoPlayerApp(initialPath: win.stringData);
      case _AppType.appStore:
        return const AppStoreApp();
      case _AppType.phoneLink:
        return const PhoneLinkApp();
    }
  }

  Widget _buildFloatingWindow(BuildContext context, _OpenWindow win) {
    final screen = MediaQuery.of(context).size;

    return AnimatedPositioned(
      duration: win.maximized ? const Duration(milliseconds: 250) : Duration.zero,
      curve: Curves.easeOutCubic,
      left: win.pos.dx.clamp(0, (screen.width - 200).clamp(0, double.infinity)),
      top: (win.pos.dy + 40).clamp(40, (screen.height - 100).clamp(40, double.infinity)),
      child: Offstage(
        offstage: win.minimized,
        child: GestureDetector(
          onTap: () => _bringToFront(win),
          child: AnimatedContainer(
          duration: win.maximized ? const Duration(milliseconds: 250) : Duration.zero,
          curve: Curves.easeOutCubic,
          width: win.size.width.clamp(400, screen.width),
          height: win.size.height.clamp(300, screen.height - 40),
          decoration: BoxDecoration(
            color: context.theme.surfaceLow.withOpacity(0.95),
            borderRadius: win.maximized
                ? BorderRadius.zero
                : BorderRadius.circular(context.theme.radiusXl),
            border: Border.all(
              color: context.theme.outlineVariant.withOpacity(0.5),
            ),
            boxShadow: win.maximized
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 40,
                      offset: const Offset(0, 12),
                    ),
                  ],
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  // Draggable Title Bar
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanUpdate: win.maximized
                        ? null
                        : (d) {
                            setState(() => win.pos += d.delta);
                          },
                    onDoubleTap: () => _toggleMaximize(win),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: context.theme.surface.withOpacity(0.5),
                        borderRadius: win.maximized
                            ? BorderRadius.zero
                            : BorderRadius.vertical(
                                top: Radius.circular(context.theme.radiusXl),
                              ),
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.white.withOpacity(0.05),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Text(
                            win.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: context.theme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          _WindowButton(
                            Icons.remove,
                            () => _minimizeWindow(win),
                            context.theme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          _WindowButton(
                            win.maximized ? Icons.filter_none : Icons.crop_square,
                            () => _toggleMaximize(win),
                            context.theme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          _WindowButton(
                            Icons.close,
                            () => _closeWindow(win),
                            context.theme.accentRed,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Content
                  Expanded(
                    child: ClipRRect(
                      borderRadius: win.maximized
                          ? BorderRadius.zero
                          : BorderRadius.vertical(
                              bottom: Radius.circular(context.theme.radiusXl),
                            ),
                      child: _buildWindowContent(win),
                    ),
                  ),
                ],
              ),

              // Resize Handle
              if (!win.maximized)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        win.size = Size(
                          (win.size.width + details.delta.dx).clamp(400.0, screen.width),
                          (win.size.height + details.delta.dy).clamp(300.0, screen.height - 40.0),
                        );
                      });
                    },
                    child: MouseRegion(
                      cursor: SystemMouseCursors.resizeDownRight,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: const BoxDecoration(color: Colors.transparent),
                        child: Center(
                          child: Icon(
                            Icons.drag_indicator,
                            size: 12,
                            color: context.theme.outlineVariant,
                          ),
                        ),
                      ),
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

// ─── Top Status Bar ──────────────────────────────────────────────────────────

class _TopStatusBar extends StatelessWidget {
  final List<_OpenWindow> openWindows;
  final void Function(_OpenWindow) onWindowTap;
  final VoidCallback onSystemTrayTap;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onClockTap;
  
  const _TopStatusBar({
    required this.openWindows,
    required this.onWindowTap,
    required this.onSystemTrayTap, 
    this.onNotificationTap, 
    this.onClockTap
  });

  IconData _getIconForType(_AppType type) {
    switch (type) {
      case _AppType.settings: return Icons.settings_outlined;
      case _AppType.fileExplorer: return Icons.folder_outlined;
      case _AppType.terminal: return Icons.terminal_rounded;
      case _AppType.notepad: return Icons.edit_document;
      case _AppType.photoViewer: return Icons.image_outlined;
      case _AppType.videoPlayer: return Icons.movie_outlined;
      case _AppType.appStore: return Icons.shopping_bag_outlined;
      case _AppType.phoneLink: return Icons.smartphone_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 40,
        padding: EdgeInsets.symmetric(horizontal: context.theme.marginDesktop),
        decoration: BoxDecoration(
          color: context.theme.surface.withOpacity(0.2),
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.05)),
          ),
        ),
        child: Row(
          children: [
            Text(
              'BrightDash OS',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.theme.primaryContainer,
              ),
            ),
            const SizedBox(width: 24),
            // Open Windows List
            Expanded(
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: openWindows.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final win = openWindows[index];
                  return GestureDetector(
                    onTap: () => onWindowTap(win),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: win.minimized ? Colors.transparent : context.theme.primaryContainer.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(context.theme.radiusMd),
                        border: Border.all(
                          color: win.minimized ? context.theme.outlineVariant.withOpacity(0.3) : context.theme.primaryContainer.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _getIconForType(win.type),
                            size: 14,
                            color: win.minimized ? context.theme.outline : context.theme.primaryContainer,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            win.title,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: win.minimized ? FontWeight.normal : FontWeight.w600,
                              color: win.minimized ? context.theme.outline : context.theme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            // Notification bell with badge
            if (onNotificationTap != null)
              Consumer<NotificationProvider>(
                builder: (context, notifProvider, _) {
                  return GestureDetector(
                    onTap: onNotificationTap,
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: Stack(
                          children: [
                            Center(
                              child: Icon(
                                Icons.notifications_none_rounded,
                                size: 18,
                                color: context.theme.onSurfaceVariant,
                              ),
                            ),
                            if (notifProvider.hasUnread)
                              Positioned(
                                right: 4,
                                top: 4,
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: context.theme.accentRed,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: context.theme.surface, width: 1),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(width: 8),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSystemTrayTap,
                child: Consumer<SystemControlsProvider>(
                  builder: (context, provider, _) {
                    return Row(
                      children: [
                        _StatusIcon(
                          provider.isWifiEnabled ? Icons.wifi : Icons.wifi_off,
                          provider.isWifiEnabled,
                        ),
                        const SizedBox(width: 6),
                        _StatusIcon(
                          provider.isBluetoothEnabled ? Icons.bluetooth : Icons.bluetooth_disabled,
                          provider.isBluetoothEnabled,
                        ),
                        const SizedBox(width: 6),
                        _StatusIcon(
                          provider.isMuted || provider.volumeLevel == 0 
                              ? Icons.volume_off 
                              : Icons.volume_up,
                          !provider.isMuted && provider.volumeLevel > 0,
                        ),
                        if (provider.batteryInfo.hasBattery) ...[
                          const SizedBox(width: 6),
                          Builder(
                            builder: (context) {
                              final bat = provider.batteryInfo;
                              IconData batIcon = Icons.battery_full;
                              if (bat.percentage <= 20) batIcon = Icons.battery_alert;
                              else if (bat.percentage <= 50) batIcon = Icons.battery_4_bar;
                              else if (bat.percentage <= 80) batIcon = Icons.battery_5_bar;
                              if (bat.isCharging) batIcon = Icons.battery_charging_full;

                              return Row(
                                children: [
                                  _StatusIcon(batIcon, true),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${bat.percentage}%', 
                                    style: TextStyle(
                                      fontSize: 12, 
                                      fontWeight: FontWeight.w600, 
                                      color: context.theme.onSurfaceVariant
                                    )
                                  ),
                                ],
                              );
                            }
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Clock area — separate tap target for calendar
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onClockTap,
                child: StreamBuilder(
                  stream: Stream.periodic(const Duration(seconds: 1)),
                  builder: (_, __) {
                    final now = DateTime.now();
                    final h = now.hour.toString().padLeft(2, '0');
                    final m = now.minute.toString().padLeft(2, '0');
                    final months = [
                      'OCA', 'ŞUB', 'MAR', 'NİS', 'MAY', 'HAZ',
                      'TEM', 'AĞU', 'EYL', 'EKİ', 'KAS', 'ARA',
                    ];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '$h:$m',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: context.theme.onSurfaceVariant,
                            letterSpacing: 0.3,
                          ),
                        ),
                        Text(
                          '${months[now.month - 1]} ${now.day}, ${now.year}',
                          style: TextStyle(
                            fontSize: 9,
                            color: context.theme.onSurfaceVariant.withValues(
                              alpha: 0.7,
                            ),
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  const _StatusIcon(this.icon, this.active);
  @override
  Widget build(BuildContext context) {
    return Icon(
      icon,
      size: 16,
      color: active ? context.theme.onSurfaceVariant : context.theme.outline,
    );
  }
}

// ─── Window Button ──────────────────────────────────────────────────────────

class _WindowButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color hoverColor;
  const _WindowButton(this.icon, this.onTap, this.hoverColor);
  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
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
          duration: const Duration(milliseconds: 100),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color:
                _hover
                    ? (widget.hoverColor == context.theme.accentRed
                        ? context.theme.accentRed.withOpacity(0.9)
                        : Colors.white.withOpacity(0.1))
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            widget.icon,
            size: 16,
            color:
                _hover && widget.hoverColor == context.theme.accentRed
                    ? Colors.white
                    : context.theme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

// ─── Alt+Tab Overlay ──────────────────────────────────────────────────────────

class _AltTabOverlay extends StatelessWidget {
  final List<_OpenWindow> windows;
  final int selectedIndex;

  const _AltTabOverlay({required this.windows, required this.selectedIndex});

  IconData _getAppIcon(_AppType type) {
    switch (type) {
      case _AppType.settings: return Icons.settings_outlined;
      case _AppType.fileExplorer: return Icons.folder_open_outlined;
      case _AppType.terminal: return Icons.terminal_outlined;
      case _AppType.notepad: return Icons.edit_note_outlined;
      case _AppType.photoViewer: return Icons.photo_outlined;
      case _AppType.videoPlayer: return Icons.play_circle_outline;
      case _AppType.appStore: return Icons.store_outlined;
      case _AppType.phoneLink: return Icons.phonelink_ring_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.5),
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: context.theme.surface.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 40,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(windows.length, (i) {
                        final win = windows[i];
                        final selected = i == selectedIndex;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: 120,
                          height: 100,
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: selected
                                ? context.theme.primaryContainer.withOpacity(0.2)
                                : context.theme.surfaceHigh,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected
                                  ? context.theme.primaryContainer
                                  : context.theme.outlineVariant.withOpacity(0.3),
                              width: selected ? 2 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _getAppIcon(win.type),
                                size: 28,
                                color: selected
                                    ? context.theme.primaryContainer
                                    : context.theme.onSurfaceVariant,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                win.title,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                                  color: selected
                                      ? context.theme.onSurface
                                      : context.theme.onSurfaceVariant,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      windows[selectedIndex].title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: context.theme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
