import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/models/curriculum.dart';

void main() {
  const lesson = {
    'schemaVersion': 1,
    'level': {
      'id': 'a1',
      'title': 'A1 Beginner',
      'titleArabic': 'مبتدئ',
    },
    'lessons': [
      {
        'id': 'greetings',
        'title': 'Greetings',
        'titleArabic': 'التحيات',
        'topic': 'Basics',
        'topicArabic': 'الأساسيات',
        'order': 1,
        'words': [
          {
            'id': 'hello',
            'english': 'hello',
            'arabic': 'مرحبًا',
            'pronunciation': 'heh-LOH',
            'example': 'Hello, Sara.',
            'exampleArabic': 'مرحبًا يا سارة.',
          },
        ],
      },
    ],
  };

  test('parses a lesson and its vocabulary', () {
    final curriculum = Curriculum.fromJson(
      jsonDecode(jsonEncode(lesson)) as Map<String, dynamic>,
    );

    expect(curriculum.lessons.single.titleArabic, 'التحيات');
    expect(curriculum.words.single.english, 'hello');
  });

  test('rejects duplicate word identifiers', () {
    final duplicate = jsonDecode(jsonEncode(lesson)) as Map<String, dynamic>;
    final lessons = duplicate['lessons'] as List;
    final firstLesson = lessons.single as Map<String, dynamic>;
    (firstLesson['words'] as List).add({
      'id': 'hello',
      'english': 'hi',
      'arabic': 'أهلًا',
      'pronunciation': 'hy',
      'example': 'Hi, Sara.',
      'exampleArabic': 'أهلًا يا سارة.',
    });

    expect(
      () => Curriculum.fromJson(duplicate),
      throwsA(isA<FormatException>()),
    );
  });

  test('rejects lesson data with an unsupported schema version', () {
    final unsupported = jsonDecode(jsonEncode(lesson)) as Map<String, dynamic>
      ..['schemaVersion'] = 2;

    expect(
      () => Curriculum.fromJson(unsupported),
      throwsA(isA<FormatException>()),
    );
  });
}
