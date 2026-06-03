import 'dart:convert';
import 'dart:io';

void main() {
  final file = File(r'C:\Users\bcbil\AppData\Roaming\com.brightdash\bright_dash\shared_preferences.json');
  final String content = file.readAsStringSync();
  final Map<String, dynamic> data = jsonDecode(content);

  final StringBuffer colors = StringBuffer('  static const Map<String, int> _precomputedColors = {\n');
  final StringBuffer darks = StringBuffer('  static const Map<String, bool> _precomputedDark = {\n');

  for (var key in data.keys) {
    if (key.startsWith('flutter.color_cache_')) {
      final p = key.replaceFirst('flutter.color_cache_', '');
      colors.writeln("    '$p': ${data[key]},");
    } else if (key.startsWith('flutter.dark_cache_')) {
      final p = key.replaceFirst('flutter.dark_cache_', '');
      darks.writeln("    '$p': ${data[key]},");
    }
  }

  colors.writeln('  };');
  darks.writeln('  };');

  print(colors.toString());
  print(darks.toString());
}
