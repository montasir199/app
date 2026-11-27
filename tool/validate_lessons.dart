import 'dart:convert';
import 'dart:io';

import 'package:kalima/models/curriculum.dart';

void main() {
  final files = Directory('assets/lessons')
      .listSync()
      .whereType<File>()
      .where((file) => file.path.endsWith('.json'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  if (files.isEmpty) {
    stderr.writeln('No lesson JSON files found in assets/lessons.');
    exitCode = 1;
    return;
  }

  final levelIds = <String>{};
  final lessonIds = <String>{};
  final wordIds = <String>{};
  for (final file in files) {
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object.');
      }
      final curriculum = Curriculum.fromJson(decoded);
      if (!levelIds.add(curriculum.lessons.first.levelId)) {
        throw FormatException(
          'Duplicate level id "${curriculum.lessons.first.levelId}".',
        );
      }
      for (final lesson in curriculum.lessons) {
        if (!lessonIds.add(lesson.id)) {
          throw FormatException('Duplicate lesson id "${lesson.id}".');
        }
        for (final word in lesson.words) {
          if (!wordIds.add(word.id)) {
            throw FormatException('Duplicate word id "${word.id}".');
          }
        }
      }
      stdout.writeln(
        '${file.path}: ${curriculum.lessons.length} lessons, '
        '${curriculum.words.length} words — valid',
      );
    } on Object catch (error) {
      stderr.writeln('${file.path}: $error');
      exitCode = 1;
    }
  }
}
