// Prints line coverage without generated files. Run after
// `flutter test --coverage`:  dart run tool/coverage_summary.dart
import 'dart:io';

void main() {
  final generated = RegExp(
    r'(\.g\.dart|\.freezed\.dart|firebase_options\.dart)$',
  );
  var found = 0, hit = 0;
  var skip = false;
  for (final line in File('coverage/lcov.info').readAsLinesSync()) {
    if (line.startsWith('SF:')) skip = generated.hasMatch(line);
    if (skip) continue;
    if (line.startsWith('LF:')) found += int.parse(line.substring(3));
    if (line.startsWith('LH:')) hit += int.parse(line.substring(3));
  }
  final percent = found == 0 ? 0 : 100 * hit / found;
  stdout.writeln('Line coverage: ${percent.toStringAsFixed(1)}% ($hit/$found)');
}
