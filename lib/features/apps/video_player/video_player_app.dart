import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Built-in video player for BrightDash OS.
/// Uses system's native video player (mpv/vlc) since Flutter desktop
/// doesn't have a built-in video widget. Shows a beautiful UI wrapper.
class VideoPlayerApp extends StatefulWidget {
  final String? initialPath;
  const VideoPlayerApp({super.key, this.initialPath});

  @override
  State<VideoPlayerApp> createState() => _VideoPlayerAppState();
}

class _VideoPlayerAppState extends State<VideoPlayerApp> {
  String? _videoPath;
  bool _isPlaying = false;
  List<String> _folderVideos = [];
  int _currentIndex = 0;

  static const _supportedExts = ['.mp4', '.mkv', '.avi', '.webm', '.mov', '.flv', '.wmv'];

  @override
  void initState() {
    super.initState();
    if (widget.initialPath != null) {
      _loadVideo(widget.initialPath!);
    }
  }

  void _loadVideo(String path) {
    setState(() {
      _videoPath = path;
      _isPlaying = false;
    });

    final dir = File(path).parent;
    try {
      final siblings = dir.listSync()
          .whereType<File>()
          .where((f) => _supportedExts.any((ext) => f.path.toLowerCase().endsWith(ext)))
          .map((f) => f.path)
          .toList()
        ..sort();
      _folderVideos = siblings;
      _currentIndex = siblings.indexOf(path).clamp(0, siblings.length - 1);
    } catch (_) {}

    setState(() {});
  }

  void _playVideo() {
    if (_videoPath == null) return;
    setState(() => _isPlaying = true);
    try {
      if (Platform.isLinux) {
        Process.start('mpv', ['--force-window', _videoPath!], mode: ProcessStartMode.detached);
      } else if (Platform.isWindows) {
        Process.start('cmd', ['/c', 'start', '', _videoPath!], mode: ProcessStartMode.detached);
      }
    } catch (e) {
      debugPrint('Video play failed: $e');
    }
  }

  void _prevVideo() {
    if (_folderVideos.isNotEmpty && _currentIndex > 0) {
      _loadVideo(_folderVideos[_currentIndex - 1]);
    }
  }

  void _nextVideo() {
    if (_folderVideos.isNotEmpty && _currentIndex < _folderVideos.length - 1) {
      _loadVideo(_folderVideos[_currentIndex + 1]);
    }
  }

  String get _fileName => _videoPath?.split(Platform.pathSeparator).last ?? '';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0A0A0A),
      child: _videoPath == null ? _buildEmptyState(context) : _buildPlayerUI(context),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [context.theme.primaryContainer, context.theme.accentPurple],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.play_arrow_rounded, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 20),
          Text('Video Oynatıcı', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: context.theme.onSurface)),
          const SizedBox(height: 8),
          Text(
            'Dosya gezgininden bir video açarak izleyin',
            style: TextStyle(fontSize: 13, color: context.theme.outline),
          ),
          const SizedBox(height: 4),
          Text(
            'MP4, MKV, AVI, WebM desteklenir',
            style: TextStyle(fontSize: 11, color: context.theme.outline.withOpacity(0.5)),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerUI(BuildContext context) {
    return Column(
      children: [
        // Toolbar
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            border: Border(
              bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _fileName,
                  style: TextStyle(fontSize: 12, color: context.theme.onSurface, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_folderVideos.length > 1)
                Text(
                  '${_currentIndex + 1} / ${_folderVideos.length}',
                  style: TextStyle(fontSize: 11, color: context.theme.outline),
                ),
            ],
          ),
        ),

        // Video thumbnail / play area
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Large play button
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.03),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white.withOpacity(0.06)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _getVideoIcon(_fileName),
                        size: 48,
                        color: context.theme.primaryContainer.withOpacity(0.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _fileName,
                        style: TextStyle(fontSize: 13, color: context.theme.onSurface),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      FutureBuilder<FileStat>(
                        future: File(_videoPath!).stat(),
                        builder: (_, snap) {
                          if (!snap.hasData) return const SizedBox.shrink();
                          final mb = snap.data!.size / (1024 * 1024);
                          return Text(
                            '${mb.toStringAsFixed(1)} MB',
                            style: TextStyle(fontSize: 11, color: context.theme.outline),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Play controls
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ControlBtn(
                      icon: Icons.skip_previous_rounded,
                      onTap: _prevVideo,
                      enabled: _currentIndex > 0,
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: _playVideo,
                      child: MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [context.theme.primaryContainer, context.theme.accentPurple],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: context.theme.primaryContainer.withOpacity(0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.play_arrow_rounded, size: 30, color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    _ControlBtn(
                      icon: Icons.skip_next_rounded,
                      onTap: _nextVideo,
                      enabled: _currentIndex < _folderVideos.length - 1,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  IconData _getVideoIcon(String name) {
    final ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'mp4':
      case 'webm':
        return Icons.movie_rounded;
      case 'mkv':
        return Icons.video_file_rounded;
      default:
        return Icons.videocam_rounded;
    }
  }
}

class _ControlBtn extends StatefulWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;
  const _ControlBtn({required this.icon, required this.onTap, this.enabled = true});

  @override
  State<_ControlBtn> createState() => _ControlBtnState();
}

class _ControlBtnState extends State<_ControlBtn> {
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
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _hover && widget.enabled ? Colors.white.withOpacity(0.08) : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            widget.icon,
            size: 24,
            color: widget.enabled ? context.theme.onSurface : context.theme.outline.withOpacity(0.3),
          ),
        ),
      ),
    );
  }
}
