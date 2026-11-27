import 'lesson.dart';
import 'word.dart';

class Curriculum {
  const Curriculum({required this.lessons});

  final List<Lesson> lessons;

  List<Word> get words => [
        for (final lesson in lessons) ...lesson.words,
      ];

  factory Curriculum.fromJson(Map<String, dynamic> json) {
    if (json['schemaVersion'] != 1) {
      throw const FormatException('Unsupported lesson schema version.');
    }
    final level = json['level'];
    final rawLessons = json['lessons'];
    if (level is! Map<String, dynamic> ||
        rawLessons is! List ||
        rawLessons.isEmpty) {
      throw const FormatException('A curriculum needs a level and lessons.');
    }

    final lessons = rawLessons.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Each lesson must be a JSON object.');
      }
      return Lesson.fromJson(item, level);
    }).toList(growable: false);

    final lessonIds = <String>{};
    final wordIds = <String>{};
    for (final lesson in lessons) {
      if (!lessonIds.add(lesson.id)) {
        throw FormatException('Duplicate lesson id "${lesson.id}".');
      }
      for (final word in lesson.words) {
        if (!wordIds.add(word.id)) {
          throw FormatException('Duplicate word id "${word.id}".');
        }
      }
    }
    return Curriculum(lessons: lessons);
  }
}
