import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Built-in image viewer for BrightDash OS.
class PhotoViewerApp extends StatefulWidget {
  final String? initialPath;
  const PhotoViewerApp({super.key, this.initialPath});

  @override
  State<PhotoViewerApp> createState() => _PhotoViewerAppState();
}

class _PhotoViewerAppState extends State<PhotoViewerApp> {
  String? _imagePath;
  double _scale = 1.0;
  double _rotation = 0.0;
  bool _loading = false;
  String? _error;
  List<String> _folderImages = [];
  int _currentIndex = 0;

  static const _supportedExts = ['.png', '.jpg', '.jpeg', '.gif', '.bmp', '.webp'];

  @override
  void initState() {
    super.initState();
    if (widget.initialPath != null) {
      _loadImage(widget.initialPath!);
    }
  }

  void _loadImage(String path) {
    setState(() {
      _imagePath = path;
      _scale = 1.0;
      _rotation = 0.0;
      _loading = true;
      _error = null;
    });

    // Load sibling images for navigation
    final dir = File(path).parent;
    try {
      final siblings = dir.listSync()
          .whereType<File>()
          .where((f) => _supportedExts.any((ext) => f.path.toLowerCase().endsWith(ext)))
          .map((f) => f.path)
          .toList()
        ..sort();
      _folderImages = siblings;
      _currentIndex = siblings.indexOf(path).clamp(0, siblings.length - 1);
    } catch (_) {}

    setState(() => _loading = false);
  }

  void _prevImage() {
    if (_folderImages.isNotEmpty && _currentIndex > 0) {
      _loadImage(_folderImages[_currentIndex - 1]);
    }
  }

  void _nextImage() {
    if (_folderImages.isNotEmpty && _currentIndex < _folderImages.length - 1) {
      _loadImage(_folderImages[_currentIndex + 1]);
    }
  }

  void _zoomIn() => setState(() => _scale = (_scale * 1.25).clamp(0.1, 10.0));
  void _zoomOut() => setState(() => _scale = (_scale / 1.25).clamp(0.1, 10.0));
  void _resetView() => setState(() { _scale = 1.0; _rotation = 0.0; });
  void _rotate() => setState(() => _rotation += 90);

  String get _fileName => _imagePath?.split(Platform.pathSeparator).last ?? '';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: Column(
        children: [
          // Toolbar
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
              ),
            ),
            child: Row(
              children: [
                _ImgBtn(icon: Icons.arrow_back_ios_rounded, onTap: _prevImage,
                    enabled: _currentIndex > 0),
                _ImgBtn(icon: Icons.arrow_forward_ios_rounded, onTap: _nextImage,
                    enabled: _currentIndex < _folderImages.length - 1),
                const SizedBox(width: 8),
                Container(width: 1, height: 20, color: Colors.white.withOpacity(0.1)),
                const SizedBox(width: 8),
                _ImgBtn(icon: Icons.zoom_in, onTap: _zoomIn),
                _ImgBtn(icon: Icons.zoom_out, onTap: _zoomOut),
                _ImgBtn(icon: Icons.crop_free_rounded, onTap: _resetView),
                _ImgBtn(icon: Icons.rotate_right_rounded, onTap: _rotate),
                const Spacer(),
                if (_folderImages.isNotEmpty)
                  Text(
                    '${_currentIndex + 1} / ${_folderImages.length}',
                    style: TextStyle(fontSize: 11, color: context.theme.outline),
                  ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    _fileName,
                    style: TextStyle(fontSize: 11, color: context.theme.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Image area
          Expanded(
            child: _imagePath == null
                ? _buildEmptyState(context)
                : _loading
                    ? Center(child: CircularProgressIndicator(color: context.theme.primaryContainer, strokeWidth: 2))
                    : _error != null
                        ? Center(child: Text(_error!, style: TextStyle(color: context.theme.accentRed)))
                        : InteractiveViewer(
                            minScale: 0.1,
                            maxScale: 10,
                            child: Center(
                              child: Transform.rotate(
                                angle: _rotation * 3.14159 / 180,
                                child: Transform.scale(
                                  scale: _scale,
                                  child: Image.file(
                                    File(_imagePath!),
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, err, __) => Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.broken_image_outlined, size: 48, color: context.theme.outline),
                                        const SizedBox(height: 8),
                                        Text('Resim yüklenemedi', style: TextStyle(color: context.theme.outline)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_library_outlined, size: 64, color: context.theme.outline.withOpacity(0.3)),
          const SizedBox(height: 16),
          Text('Fotoğraf Görüntüleyici', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: context.theme.onSurface)),
          const SizedBox(height: 8),
          Text(
            'Dosya gezgininden bir resmi açarak görüntüleyin',
            style: TextStyle(fontSize: 13, color: context.theme.outline),
          ),
        ],
      ),
    );
  }
}

class _ImgBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;
  const _ImgBtn({required this.icon, required this.onTap, this.enabled = true});

  @override
  State<_ImgBtn> createState() => _ImgBtnState();
}

class _ImgBtnState extends State<_ImgBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: 30,
          height: 30,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: _hover && widget.enabled ? Colors.white.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            widget.icon,
            size: 16,
            color: widget.enabled ? context.theme.onSurfaceVariant : context.theme.outline.withOpacity(0.3),
          ),
        ),
      ),
    );
  }
}
