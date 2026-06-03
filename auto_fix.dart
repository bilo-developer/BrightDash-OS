import 'dart:io';

void main() {
  final dir = Directory('lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    if (file.path.contains('app_theme.dart') || file.path.contains('theme_provider.dart')) continue;

    String content = file.readAsStringSync();
    if (!content.contains(r'$1')) continue;

    final lines = content.split('\n');
    bool modified = false;

    for (int i = 0; i < lines.length; i++) {
      String line = lines[i];
      if (!line.contains(r'$1')) continue;

      // Extract the property name after $1.
      final match = RegExp(r'\$1\.([a-zA-Z0-9_]+)').firstMatch(line);
      if (match == null) continue;

      final prop = match.group(1)!;

      // Guess the widget type based on surrounding context
      if (line.contains('style: ')) {
        // Probably TextStyle
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'TextStyle(color: context.theme.$prop)');
      } else if (line.contains('decoration: ')) {
        // Probably BoxDecoration
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'BoxDecoration(color: context.theme.$prop)');
      } else if (line.contains('color: ')) {
        // Just a color parameter
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'context.theme.$prop');
      } else if (line.contains('icon: ')) {
        // Probably an Icon widget inside a generic component
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'Icon(Icons.circle, color: context.theme.$prop)');
      } else if (line.contains('side: ')) {
        // Probably BorderSide
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'BorderSide(color: context.theme.$prop)');
      } else if (line.contains('child: ')) {
        // Could be anything, usually Icon or Text or Container
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'Container(color: context.theme.$prop)');
      } else {
        // Default fallback, just supply the color
        line = line.replaceAll(RegExp(r'\$1\.[a-zA-Z0-9_]+'), 'context.theme.$prop');
      }
      
      lines[i] = line;
      modified = true;
    }

    if (modified) {
      file.writeAsStringSync(lines.join('\n'));
    }
  }
}
