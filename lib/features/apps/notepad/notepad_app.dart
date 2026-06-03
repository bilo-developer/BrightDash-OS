import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

/// Built-in notepad application for BrightDash OS.
class NotepadApp extends StatefulWidget {
  const NotepadApp({super.key});

  @override
  State<NotepadApp> createState() => _NotepadAppState();
}

class _NotepadAppState extends State<NotepadApp> {
  final TextEditingController _controller = TextEditingController();
  String? _currentFilePath;
  bool _modified = false;
  int _wordCount = 0;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final text = _controller.text;
    setState(() {
      _modified = true;
      _charCount = text.length;
      _wordCount = text.trim().isEmpty ? 0 : text.trim().split(RegExp(r'\s+')).length;
    });
  }

  Future<void> _newFile() async {
    _controller.clear();
    setState(() {
      _currentFilePath = null;
      _modified = false;
    });
  }

  Future<void> _saveFile() async {
    if (_currentFilePath == null) {
      // Save to default location
      final home = Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '/tmp';
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _currentFilePath = '$home${Platform.pathSeparator}note_$timestamp.txt';
    }
    try {
      await File(_currentFilePath!).writeAsString(_controller.text);
      setState(() => _modified = false);
    } catch (e) {
      debugPrint('Save failed: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF1A1A2E),
      child: Column(
        children: [
          // Toolbar
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF16213E),
              border: Border(
                bottom: BorderSide(color: Colors.white.withOpacity(0.06)),
              ),
            ),
            child: Row(
              children: [
                _ToolBtn(icon: Icons.note_add_outlined, tooltip: 'Yeni', onTap: _newFile),
                _ToolBtn(icon: Icons.save_outlined, tooltip: 'Kaydet', onTap: _saveFile),
                const SizedBox(width: 8),
                Container(width: 1, height: 20, color: Colors.white.withOpacity(0.1)),
                const SizedBox(width: 8),
                _ToolBtn(icon: Icons.undo_rounded, tooltip: 'Geri Al', onTap: () {
                  // Basic undo via controller
                }),
                _ToolBtn(icon: Icons.redo_rounded, tooltip: 'Yinele', onTap: () {}),
                const Spacer(),
                if (_modified)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: context.theme.accentOrange.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text('Değiştirildi', style: TextStyle(fontSize: 10, color: context.theme.accentOrange)),
                  ),
              ],
            ),
          ),

          // Editor area
          Expanded(
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 14,
                color: Color(0xFFE6EDF3),
                height: 1.6,
              ),
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.all(20),
                border: InputBorder.none,
                hintText: 'Yazmaya başlayın...',
                hintStyle: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  color: Colors.white.withOpacity(0.15),
                ),
              ),
              cursorColor: context.theme.primaryContainer,
            ),
          ),

          // Status bar
          Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: const Color(0xFF16213E),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.06)),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '$_wordCount kelime  |  $_charCount karakter',
                  style: TextStyle(fontSize: 10, color: context.theme.outline),
                ),
                const Spacer(),
                Text(
                  _currentFilePath ?? 'Kaydedilmemiş',
                  style: TextStyle(fontSize: 10, color: context.theme.outline),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolBtn extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _ToolBtn({required this.icon, required this.tooltip, required this.onTap});

  @override
  State<_ToolBtn> createState() => _ToolBtnState();
}

class _ToolBtnState extends State<_ToolBtn> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 100),
            width: 30,
            height: 30,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: _hover ? Colors.white.withOpacity(0.08) : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(widget.icon, size: 16, color: context.theme.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}
