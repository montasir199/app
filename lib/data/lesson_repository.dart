import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/curriculum.dart';

class LessonRepository {
  static const lessonAssets = [
    'assets/lessons/a1_everyday.json',
    'assets/lessons/a2_routines.json',
  ];

  Future<List<Curriculum>> loadCatalog() async {
    final curricula = <Curriculum>[];
    for (final asset in lessonAssets) {
      final raw = await rootBundle.loadString(asset);
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw FormatException('Lesson file "$asset" must contain a JSON object.');
      }
      curricula.add(Curriculum.fromJson(decoded));
    }
    return curricula;
  }
}
