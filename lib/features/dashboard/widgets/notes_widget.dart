import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/theme/app_theme.dart';

/// Notes widget with PERSISTENT STORAGE.
/// Notes are saved to shared_preferences on every change and
/// restored when the widget is recreated.
class NotesWidget extends StatefulWidget {
  const NotesWidget({super.key});
  @override
  State<NotesWidget> createState() => _NotesWidgetState();
}

class _NotesWidgetState extends State<NotesWidget> {
  static const _storageKey = 'dashboard_notes';
  final _controller = TextEditingController();
  bool _loaded = false;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  /// Loads saved notes from shared_preferences.
  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);
    _controller.text =
        saved ?? 'Welcome to BrightDash!\nAdd your notes here...';
    _charCount = _controller.text.length;
    _loaded = true;
    if (mounted) setState(() {});
  }

  /// Saves notes to shared_preferences whenever text changes.
  void _onTextChanged() {
    setState(() => _charCount = _controller.text.length);
    _saveNotes();
  }

  Future<void> _saveNotes() async {
    if (!_loaded) return; // Don't save before initial load completes.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.edit_note,
                size: 16,
                color: context.theme.accentOrange,
              ),
              const SizedBox(width: 8),
              Text(
                'Notlar',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: context.theme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              // Live character count indicator.
              Text(
                '$_charCount chars',
                style: TextStyle(color: context.theme.outline),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: TextField(
              controller: _controller,
              maxLines: null,
              expands: true,
              style: TextStyle(color: context.theme.onSurface, height: 1.6),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
