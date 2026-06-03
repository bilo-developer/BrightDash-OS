import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    if (file.path.contains('app_theme.dart') || file.path.contains('theme_provider.dart')) continue;

    String content = file.readAsStringSync();
    if (!content.contains('context.theme')) continue;

    // Replace `const ` with nothing if it's right before a widget or class that now has context.theme
    // This is a naive but effective approach:
    // If a line has `const ` and `context.theme`, remove `const `
    // Exception: sometimes `const` is inside a list `[const SizedBox()]`.
    
    // A better approach is regex: replace `const ([a-zA-Z0-9_]+\(.*context\.theme)` with `$1`
    // but flutter can have `const` deeply nested.
    // The easiest fix is just removing all `const ` on lines that contain `context.theme`.
    // And also `const` before something that CONTAINS `context.theme` in multiple lines.
    
    // Let's do a simple replace first:
    content = content.replaceAll(RegExp(r'const\s+([A-Z][a-zA-Z0-9_]*\([^)]*context\.theme)'), r'$1');
    content = content.replaceAll(RegExp(r'const\s+(TextStyle\([^)]*context\.theme)'), r'$1');
    content = content.replaceAll(RegExp(r'const\s+(BoxDecoration\([^)]*context\.theme)'), r'$1');
    content = content.replaceAll(RegExp(r'const\s+(Icon\([^)]*context\.theme)'), r'$1');
    content = content.replaceAll(RegExp(r'const\s+(BorderSide\([^)]*context\.theme)'), r'$1');
    
    // Catch-all for line-by-line:
    final lines = content.split('\n');
    for (int i = 0; i < lines.length; i++) {
      if (lines[i].contains('context.theme')) {
        lines[i] = lines[i].replaceAll('const ', '');
      }
    }
    content = lines.join('\n');

    // Also need to make sure AppTheme.micaDecoration uses context:
    // AppTheme.micaDecoration( -> AppTheme.micaDecoration(context, 
    content = content.replaceAll('AppTheme.micaDecoration(', 'AppTheme.micaDecoration(context, ');
    content = content.replaceAll('AppTheme.glassDecoration(', 'AppTheme.glassDecoration(context, ');
    content = content.replaceAll('AppTheme.frostedGlass(', 'AppTheme.frostedGlass(context, ');
    
    // We already replaced frostedGlass in desktop_widget_manager.dart so we might get AppTheme.frostedGlass(context, context,
    content = content.replaceAll('AppTheme.frostedGlass(context, context, ', 'AppTheme.frostedGlass(context, ');
    content = content.replaceAll('AppTheme.micaDecoration(context, context, ', 'AppTheme.micaDecoration(context, ');
    content = content.replaceAll('AppTheme.glassDecoration(context, context, ', 'AppTheme.glassDecoration(context, ');

    file.writeAsStringSync(content);
  }
}
