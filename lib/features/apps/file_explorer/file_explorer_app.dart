import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../shell/app_shell.dart';

/// A built-in Flutter file explorer for BrightDash OS.
/// Navigates the Linux filesystem using dart:io.
class FileExplorerApp extends StatefulWidget {
  const FileExplorerApp({super.key});

  @override
  State<FileExplorerApp> createState() => _FileExplorerAppState();
}

class _FileExplorerAppState extends State<FileExplorerApp> {
  String _currentPath = Platform.isLinux ? '/home' : 'C:\\';
  List<FileSystemEntity> _entries = [];
  bool _loading = true;
  String? _errorMessage;
  final List<String> _history = [];

  @override
  void initState() {
    super.initState();
    _navigateTo(_currentPath);
  }

  Future<void> _navigateTo(String path) async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final dir = Directory(path);
      if (!await dir.exists()) {
        setState(() {
          _loading = false;
          _errorMessage = 'Dizin bulunamadı: $path';
        });
        return;
      }

      final entities = await dir.list().toList();
      // Sort: directories first, then files, alphabetically
      entities.sort((a, b) {
        final aIsDir = a is Directory;
        final bIsDir = b is Directory;
        if (aIsDir && !bIsDir) return -1;
        if (!aIsDir && bIsDir) return 1;
        return a.path.split(Platform.pathSeparator).last.toLowerCase().compareTo(
              b.path.split(Platform.pathSeparator).last.toLowerCase(),
            );
      });

      setState(() {
        _history.add(_currentPath);
        _currentPath = path;
        _entries = entities;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _errorMessage = 'Erişim reddedildi: $e';
      });
    }
  }

  void _goBack() {
    if (_history.isNotEmpty) {
      final prev = _history.removeLast();
      setState(() => _currentPath = prev);
      // Navigate without adding to history again
      _loadDirectory(prev);
    }
  }

  void _goUp() {
    final parent = Directory(_currentPath).parent.path;
    if (parent != _currentPath) {
      _navigateTo(parent);
    }
  }

  Future<void> _loadDirectory(String path) async {
    setState(() => _loading = true);
    try {
      final dir = Directory(path);
      final entities = await dir.list().toList();
      entities.sort((a, b) {
        final aIsDir = a is Directory;
        final bIsDir = b is Directory;
        if (aIsDir && !bIsDir) return -1;
        if (!aIsDir && bIsDir) return 1;
        return a.path.split(Platform.pathSeparator).last.toLowerCase().compareTo(
              b.path.split(Platform.pathSeparator).last.toLowerCase(),
            );
      });
      setState(() {
        _entries = entities;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _errorMessage = 'Hata: $e';
      });
    }
  }

  IconData _getFileIcon(String name) {
    final ext = name.split('.').last.toLowerCase();
    switch (ext) {
      case 'dart':
      case 'py':
      case 'js':
      case 'ts':
      case 'sh':
        return Icons.code;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'gif':
      case 'svg':
      case 'webp':
        return Icons.image_outlined;
      case 'mp4':
      case 'mkv':
      case 'avi':
        return Icons.movie_outlined;
      case 'mp3':
      case 'wav':
      case 'flac':
        return Icons.music_note_outlined;
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'zip':
      case 'tar':
      case 'gz':
      case 'rar':
        return Icons.folder_zip_outlined;
      case 'txt':
      case 'md':
      case 'log':
        return Icons.description_outlined;
      case 'iso':
        return Icons.album_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  void _openFile(String path) {
    try {
      final ext = path.split('.').last.toLowerCase();
      // Try to open using internal BrightDash apps first
      if (['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext)) {
        if (AppShell.openApp != null) {
          AppShell.openApp!('photoViewer', path);
          return;
        }
      } else if (['mp4', 'avi', 'mkv', 'mov', 'webm'].contains(ext)) {
        if (AppShell.openApp != null) {
          AppShell.openApp!('videoPlayer', path);
          return;
        }
      } else if (['txt', 'md', 'json', 'csv', 'yaml', 'xml'].contains(ext)) {
        if (AppShell.openApp != null) {
          AppShell.openApp!('notepad', path);
          return;
        }
      } else if (ext == 'deb' && Platform.isLinux) {
        // Install deb package using sudo apt-get install
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${path.split(Platform.pathSeparator).last} kuruluyor, lütfen bekleyin...'),
            backgroundColor: context.theme.primary,
          ),
        );
        Process.run('sudo', ['apt-get', 'install', '-y', path]).then((result) {
          if (!mounted) return;
          if (result.exitCode == 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Kurulum başarıyla tamamlandı!'),
                backgroundColor: context.theme.accentGreen,
              ),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Kurulum başarısız: ${result.stderr}'),
                backgroundColor: context.theme.accentRed,
              ),
            );
          }
        });
        return;
      }

      // Fallback to system default
      if (Platform.isLinux) {
        Process.start('xdg-open', [path], mode: ProcessStartMode.detached);
      } else if (Platform.isWindows) {
        Process.start('cmd', ['/c', 'start', '', path], mode: ProcessStartMode.detached);
      } else if (Platform.isMacOS) {
        Process.start('open', [path], mode: ProcessStartMode.detached);
      }
    } catch (e) {
      debugPrint('Failed to open file: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.theme.background,
      child: Column(
        children: [
          // Toolbar
          _buildToolbar(context),

          // Breadcrumb / Path bar
          _buildPathBar(context),

          // File list
          Expanded(
            child: _loading
                ? Center(
                    child: CircularProgressIndicator(
                      color: context.theme.primaryContainer,
                      strokeWidth: 2,
                    ),
                  )
                : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.lock_outline, size: 48, color: context.theme.accentRed),
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              style: TextStyle(color: context.theme.onSurfaceVariant, fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : _entries.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.folder_open, size: 48, color: context.theme.outline),
                                const SizedBox(height: 8),
                                Text(
                                  'Bu klasör boş',
                                  style: TextStyle(color: context.theme.outline, fontSize: 13),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            itemCount: _entries.length,
                            itemBuilder: (context, index) => _buildFileItem(context, _entries[index]),
                          ),
          ),

          // Status bar
          _buildStatusBar(context),
        ],
      ),
    );
  }

  Widget _buildToolbar(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.theme.surface.withOpacity(0.5),
        border: Border(
          bottom: BorderSide(color: context.theme.outlineVariant.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          _ToolbarButton(
            icon: Icons.arrow_back_rounded,
            onTap: _history.isNotEmpty ? _goBack : null,
          ),
          const SizedBox(width: 4),
          _ToolbarButton(icon: Icons.arrow_upward_rounded, onTap: _goUp),
          const SizedBox(width: 4),
          _ToolbarButton(
            icon: Icons.refresh_rounded,
            onTap: () => _loadDirectory(_currentPath),
          ),
          const Spacer(),
          _ToolbarButton(
            icon: Icons.create_new_folder_outlined,
            onTap: () => _showCreateFolderDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildPathBar(BuildContext context) {
    final parts = _currentPath.split(Platform.pathSeparator).where((p) => p.isNotEmpty).toList();

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.theme.surfaceLow.withOpacity(0.5),
        border: Border(
          bottom: BorderSide(color: context.theme.outlineVariant.withOpacity(0.2)),
        ),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => _navigateTo(Platform.isLinux ? '/' : 'C:\\'),
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(Icons.computer, size: 16, color: context.theme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: parts.length,
              itemBuilder: (context, i) {
                final targetPath = Platform.isLinux
                    ? '/${parts.sublist(0, i + 1).join('/')}'
                    : '${parts.sublist(0, i + 1).join('\\')}\\';
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.chevron_right, size: 16, color: context.theme.outline),
                    InkWell(
                      onTap: () => _navigateTo(targetPath),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Text(
                          parts[i],
                          style: TextStyle(
                            fontSize: 12,
                            color: i == parts.length - 1
                                ? context.theme.onSurface
                                : context.theme.onSurfaceVariant,
                            fontWeight: i == parts.length - 1 ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileItem(BuildContext context, FileSystemEntity entity) {
    final name = entity.path.split(Platform.pathSeparator).last;
    final isDir = entity is Directory;
    final isHidden = name.startsWith('.');

    return InkWell(
      onTap: isDir ? () => _navigateTo(entity.path) : () => _openFile(entity.path),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            Icon(
              isDir ? Icons.folder_rounded : _getFileIcon(name),
              size: 20,
              color: isDir
                  ? context.theme.accentOrange
                  : isHidden
                      ? context.theme.outline
                      : context.theme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  color: isHidden ? context.theme.outline : context.theme.onSurface,
                  fontWeight: FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!isDir)
              FutureBuilder<FileStat>(
                future: entity.stat(),
                builder: (context, snap) {
                  if (!snap.hasData) return const SizedBox.shrink();
                  return Text(
                    _formatSize(snap.data!.size),
                    style: TextStyle(fontSize: 11, color: context.theme.outline),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBar(BuildContext context) {
    final dirs = _entries.whereType<Directory>().length;
    final files = _entries.whereType<File>().length;

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: context.theme.surfaceLow.withOpacity(0.5),
        border: Border(
          top: BorderSide(color: context.theme.outlineVariant.withOpacity(0.2)),
        ),
      ),
      child: Row(
        children: [
          Text(
            '$dirs klasör, $files dosya',
            style: TextStyle(fontSize: 11, color: context.theme.outline),
          ),
          const Spacer(),
          Text(
            _currentPath,
            style: TextStyle(fontSize: 11, color: context.theme.outline),
          ),
        ],
      ),
    );
  }

  void _showCreateFolderDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.theme.surface,
        title: Text('Yeni Klasör', style: TextStyle(color: context.theme.onSurface, fontSize: 16)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: context.theme.onSurface),
          decoration: InputDecoration(
            hintText: 'Klasör adı',
            hintStyle: TextStyle(color: context.theme.outline),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('İptal', style: TextStyle(color: context.theme.onSurfaceVariant)),
          ),
          TextButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                try {
                  await Directory('$_currentPath${Platform.pathSeparator}$name').create();
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadDirectory(_currentPath);
                } catch (e) {
                  debugPrint('Failed to create folder: $e');
                }
              }
            },
            child: Text('Oluştur', style: TextStyle(color: context.theme.primaryContainer)),
          ),
        ],
      ),
    );
  }
}

class _ToolbarButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _ToolbarButton({required this.icon, this.onTap});

  @override
  State<_ToolbarButton> createState() => _ToolbarButtonState();
}

class _ToolbarButtonState extends State<_ToolbarButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onTap == null;
    return MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: _hover && !disabled ? Colors.white.withOpacity(0.08) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            widget.icon,
            size: 18,
            color: disabled ? context.theme.outline.withOpacity(0.4) : context.theme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
