import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';

/// A built-in Flutter terminal emulator for BrightDash OS.
/// Spawns a real shell process (bash on Linux, powershell on Windows)
/// and streams stdin/stdout/stderr.
class TerminalApp extends StatefulWidget {
  const TerminalApp({super.key});

  @override
  State<TerminalApp> createState() => _TerminalAppState();
}

class _TerminalAppState extends State<TerminalApp> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final List<_TerminalLine> _lines = [];
  final List<String> _commandHistory = [];
  int _historyIndex = -1;
  Process? _shellProcess;
  bool _isRunning = false;
  StreamSubscription? _stdoutSub;
  StreamSubscription? _stderrSub;

  @override
  void initState() {
    super.initState();
    _startShell();
  }

  Future<void> _startShell() async {
    try {
      final shell = Platform.isLinux ? '/bin/bash' : 'powershell.exe';
      _shellProcess = await Process.start(
        shell,
        Platform.isLinux ? ['--login'] : ['-NoLogo'],
        workingDirectory: Platform.environment['HOME'] ?? (Platform.isLinux ? '/root' : 'C:\\'),
        environment: Platform.isLinux
            ? {
                'TERM': 'xterm-256color',
                'HOME': Platform.environment['HOME'] ?? '/root',
                'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin:/usr/local/bin',
              }
            : null,
      );

      if (!mounted) return;
      setState(() => _isRunning = true);

      _addLine('BrightDash Terminal v2.0', _LineType.system);
      _addLine('Type commands below. Press Enter to execute.', _LineType.system);
      _addLine('', _LineType.system);

      _stdoutSub = _shellProcess!.stdout.transform(utf8.decoder).listen((data) {
        _addLine(data, _LineType.stdout);
      });

      _stderrSub = _shellProcess!.stderr.transform(utf8.decoder).listen((data) {
        _addLine(data, _LineType.stderr);
      });

      _shellProcess!.exitCode.then((code) {
        if (!mounted) return;
        _addLine('\n[Process exited with code $code]', _LineType.system);
        setState(() => _isRunning = false);
      });
    } catch (e) {
      _addLine('Failed to start shell: $e', _LineType.stderr);
    }
  }

  void _addLine(String text, _LineType type) {
    if (!mounted) return;
    setState(() {
      // Split multiline output into separate lines
      final parts = text.split('\n');
      for (var part in parts) {
        if (part.isNotEmpty) {
          _lines.add(_TerminalLine(text: part, type: type));
        }
      }
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendCommand(String command) {
    if (_shellProcess == null || !_isRunning) return;

    _addLine('\$ $command', _LineType.input);
    _shellProcess!.stdin.writeln(command);
    _commandHistory.insert(0, command);
    _historyIndex = -1;
    _inputController.clear();
  }

  void _navigateHistory(bool up) {
    if (_commandHistory.isEmpty) return;
    if (up) {
      if (_historyIndex < _commandHistory.length - 1) _historyIndex++;
    } else {
      if (_historyIndex > 0) {
        _historyIndex--;
      } else {
        _historyIndex = -1;
        _inputController.text = '';
        return;
      }
    }
    if (_historyIndex >= 0 && _historyIndex < _commandHistory.length) {
      _inputController.text = _commandHistory[_historyIndex];
      _inputController.selection = TextSelection.fromPosition(
        TextPosition(offset: _inputController.text.length),
      );
    }
  }

  @override
  void dispose() {
    _stdoutSub?.cancel();
    _stderrSub?.cancel();
    _shellProcess?.kill();
    _scrollController.dispose();
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D1117),
      child: Column(
        children: [
          // Terminal output
          Expanded(
            child: GestureDetector(
              onTap: () => _focusNode.requestFocus(),
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(12),
                itemCount: _lines.length,
                itemBuilder: (context, index) {
                  final line = _lines[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 1),
                    child: SelectableText(
                      line.text,
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        height: 1.5,
                        color: _getLineColor(line.type, context),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Input bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              border: Border(
                top: BorderSide(color: Colors.white.withOpacity(0.06)),
              ),
            ),
            child: Row(
              children: [
                Text(
                  '\$ ',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    color: context.theme.accentGreen,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Expanded(
                child: KeyboardListener(
                    focusNode: FocusNode(),
                    onKeyEvent: (event) {
                      if (event is KeyDownEvent) {
                        // Handle Ctrl+C
                        if (event.logicalKey == LogicalKeyboardKey.keyC &&
                            HardwareKeyboard.instance.isControlPressed) {
                          _shellProcess?.stdin.writeln('\x03');
                        }
                        // Handle Up/Down for history
                        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                          _navigateHistory(true);
                        }
                        if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                          _navigateHistory(false);
                        }
                      }
                    },
                    child: TextField(
                      controller: _inputController,
                      focusNode: _focusNode,
                      autofocus: true,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        color: Color(0xFFE6EDF3),
                      ),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintText: 'Komut girin...',
                        hintStyle: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 13,
                          color: Color(0xFF484F58),
                        ),
                      ),
                      cursorColor: context.theme.accentGreen,
                      onSubmitted: (cmd) {
                        if (cmd.trim().isNotEmpty) {
                          _sendCommand(cmd.trim());
                        }
                        _focusNode.requestFocus();
                      },
                    ),
                  ),
                ),
                if (!_isRunning)
                  GestureDetector(
                    onTap: _startShell,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: context.theme.accentGreen.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Yeniden Başlat',
                        style: TextStyle(
                          fontSize: 11,
                          color: context.theme.accentGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getLineColor(_LineType type, BuildContext context) {
    switch (type) {
      case _LineType.input:
        return context.theme.accentGreen;
      case _LineType.stdout:
        return const Color(0xFFE6EDF3);
      case _LineType.stderr:
        return context.theme.accentRed;
      case _LineType.system:
        return context.theme.accentCyan;
    }
  }
}

enum _LineType { input, stdout, stderr, system }

class _TerminalLine {
  final String text;
  final _LineType type;

  _TerminalLine({required this.text, required this.type});
}
