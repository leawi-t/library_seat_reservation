// Prints line coverage without generated files. Run after
// `flutter test --coverage`:  dart run tool/coverage_summary.dart
// Add `--min=60` to exit with an error below that percentage.
import 'dart:io';

void main(List<String> args) {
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

  for (final arg in args.where((a) => a.startsWith('--min='))) {
    final min = double.parse(arg.substring('--min='.length));
    if (percent < min) {
      stderr.writeln('Coverage is below the required $min%');
      exitCode = 1;
    }
  }
}
