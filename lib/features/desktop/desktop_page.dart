import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers/theme_provider.dart';
import '../../core/theme/app_theme.dart';
import 'desktop_icon.dart';
import 'desktop_widget_manager.dart';

/// Main desktop page: wallpaper background + desktop icons + placeable widgets.
class DesktopPage extends StatelessWidget {
  final void Function(String appId)? onAppLaunch;
  const DesktopPage({super.key, this.onAppLaunch});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Layer 0: Wallpaper
        const _WallpaperBackground(),

        // Layer 1: Desktop Icons
        _DesktopIcons(onAppLaunch: onAppLaunch),

        // Layer 2: Placeable widgets
        DesktopWidgetManager(
          onOpenSettings: () => onAppLaunch?.call('settings'),
          onOpenWallpaper: () => onAppLaunch?.call('wallpaper'),
        ),
      ],
    );
  }
}

// ─── Wallpaper ──────────────────────────────────────────────────────────────

class _WallpaperBackground extends StatelessWidget {
  const _WallpaperBackground();

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final isSolidColor = themeProvider.isSolidColor;
    final wallpaperPath = themeProvider.wallpaperPath;

    if (isSolidColor) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        color: themeProvider.primaryColor,
      );
    }

    if (wallpaperPath.isNotEmpty) {
      return Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(wallpaperPath),
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    // Default procedural wallpaper
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment(-0.8, -0.6),
          end: Alignment(0.8, 0.8),
          colors: [
            Color(0xFF1A1510), // warm dark
            Color(0xFF0D1117), // cool dark center
            Color(0xFF131820), // deep blue-black
            Color(0xFF1A1510), // warm edge
          ],
          stops: [0.0, 0.35, 0.65, 1.0],
        ),
      ),
      child: CustomPaint(painter: _WallpaperPainter(), size: Size.infinite),
    );
  }
}

/// Procedural wallpaper with flowing golden/amber curves like the Winux mockup.
class _WallpaperPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Large flowing amber curve (top-right)
    final amberPaint =
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFD4A574).withOpacity(0.3),
              const Color(0xFFB8860B).withOpacity(0.15),
              const Color(0xFF8B6914).withOpacity(0.05),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
          ..style = PaintingStyle.fill;

    final path1 =
        Path()
          ..moveTo(size.width * 0.3, 0)
          ..cubicTo(
            size.width * 0.5,
            size.height * 0.15,
            size.width * 0.9,
            size.height * 0.1,
            size.width,
            size.height * 0.3,
          )
          ..lineTo(size.width, 0)
          ..close();
    canvas.drawPath(path1, amberPaint);

    // Second wave (mid-section flowing)
    final wave2 =
        Paint()
          ..shader = LinearGradient(
            begin: const Alignment(-0.5, -0.3),
            end: const Alignment(0.8, 0.5),
            colors: [
              const Color(0xFFCD853F).withOpacity(0.2),
              const Color(0xFFA0522D).withOpacity(0.08),
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
          ..style = PaintingStyle.fill;

    final path2 =
        Path()
          ..moveTo(0, size.height * 0.7)
          ..cubicTo(
            size.width * 0.25,
            size.height * 0.5,
            size.width * 0.5,
            size.height * 0.65,
            size.width,
            size.height * 0.55,
          )
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
    canvas.drawPath(path2, wave2);

    // Subtle blue undertone (bottom-left)
    final bluePaint =
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.6, 0.8),
            radius: 1.2,
            colors: [
              const Color(0xFF1E3A5F).withOpacity(0.15),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
          ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bluePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Desktop Icons ──────────────────────────────────────────────────────────

/// Callback type for launching built-in apps from desktop icons.
typedef DesktopAppLauncher = void Function(String appId);

class _DesktopIcons extends StatefulWidget {
  final void Function(String appId)? onAppLaunch;
  const _DesktopIcons({this.onAppLaunch});

  @override
  State<_DesktopIcons> createState() => _DesktopIconsState();
}

class _PlacedIcon {
  final String id;
  final IconData icon;
  final String label;
  final Color color;
  double x;
  double y;

  _PlacedIcon({
    required this.id,
    required this.icon,
    required this.label,
    required this.color,
    required this.x,
    required this.y,
  });

  _PlacedIcon copyWith({double? x, double? y}) {
    return _PlacedIcon(
      id: id,
      icon: icon,
      label: label,
      color: color,
      x: x ?? this.x,
      y: y ?? this.y,
    );
  }
}

class _DesktopIconsState extends State<_DesktopIcons> {
  static const _storageKey = 'desktop_icons_positions';
  
  late List<_PlacedIcon> _icons;

  @override
  void initState() {
    super.initState();
    _icons = [];
    _loadPositions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_icons.isEmpty) {
      _icons = [
        _PlacedIcon(
          id: 'home',
          icon: Icons.folder_outlined,
          label: 'Dosyalar',
          color: context.theme.accentOrange,
          x: 24,
          y: 16,
        ),
        _PlacedIcon(
          id: 'terminal',
          icon: Icons.terminal_outlined,
          label: 'Terminal',
          color: context.theme.accentGreen,
          x: 24,
          y: 116,
        ),
        _PlacedIcon(
          id: 'browser',
          icon: Icons.language_outlined,
          label: 'Firefox',
          color: context.theme.accentCyan,
          x: 24,
          y: 216,
        ),
        _PlacedIcon(
          id: 'settings',
          icon: Icons.settings_outlined,
          label: 'Ayarlar',
          color: context.theme.accentPurple,
          x: 24,
          y: 316,
        ),
        _PlacedIcon(
          id: 'trash',
          icon: Icons.delete_outline_rounded,
          label: 'Çöp Kutusu',
          color: context.theme.secondary,
          x: 24,
          y: 416,
        ),
      ];
    }
  }

  Future<void> _loadPositions() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);
    if (data != null) {
      final Map<String, dynamic> positions = json.decode(data);
      setState(() {
        for (int i = 0; i < _icons.length; i++) {
          final id = _icons[i].id;
          if (positions.containsKey(id)) {
            _icons[i] = _icons[i].copyWith(
              x: (positions[id]['x'] as num).toDouble(),
              y: (positions[id]['y'] as num).toDouble(),
            );
          }
        }
      });
    }
  }

  Future<void> _savePositions() async {
    final prefs = await SharedPreferences.getInstance();
    final Map<String, dynamic> positions = {};
    for (var icon in _icons) {
      positions[icon.id] = {'x': icon.x, 'y': icon.y};
    }
    await prefs.setString(_storageKey, json.encode(positions));
  }

  void _updatePosition(int index, Offset delta) {
    setState(() {
      _icons[index] = _icons[index].copyWith(
        x: _icons[index].x + delta.dx,
        y: _icons[index].y + delta.dy,
      );
    });
    _savePositions();
  }

  void _handleIconDoubleTap(String id) {
    widget.onAppLaunch?.call(id);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (int i = 0; i < _icons.length; i++)
          Positioned(
            left: _icons[i].x,
            top: _icons[i].y,
            child: GestureDetector(
              onPanUpdate: (d) => _updatePosition(i, d.delta),
              child: DesktopIcon(
                icon: _icons[i].icon,
                label: _icons[i].label,
                color: _icons[i].color,
                onDoubleTap: () => _handleIconDoubleTap(_icons[i].id),
              ),
            ),
          ),
      ],
    );
  }
}

