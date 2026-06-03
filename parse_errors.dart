import 'dart:io';

void main() {
  final content = File('analyze_out.txt').readAsStringSync();
  final regex = RegExp(r' - (lib\\[^:]+\.dart):\d+:\d+ - ');
  final counts = <String, int>{};

  for (final match in regex.allMatches(content)) {
    final file = match.group(1)!;
    counts[file] = (counts[file] ?? 0) + 1;
  }

  final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  for (final entry in sorted) {
    print('${entry.value} errors in ${entry.key}');
  }
}
