import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProgressData {
  const ProgressData({
    this.masteredWordIds = const {},
    this.mistakeCounts = const {},
    this.lastLessonId,
    this.lastWordIndex = 0,
  });

  final Set<String> masteredWordIds;
  final Map<String, int> mistakeCounts;
  final String? lastLessonId;
  final int lastWordIndex;

  int get totalMistakes =>
      mistakeCounts.values.fold(0, (total, count) => total + count);

  ProgressData withMistake(
    String wordId, {
    required String lessonId,
    required int wordIndex,
  }) {
    final mastered = {...masteredWordIds}..remove(wordId);
    return ProgressData(
      masteredWordIds: mastered,
      mistakeCounts: {
        ...mistakeCounts,
        wordId: (mistakeCounts[wordId] ?? 0) + 1,
      },
      lastLessonId: lessonId,
      lastWordIndex: wordIndex,
    );
  }

  ProgressData withCorrectAnswer(
    String wordId, {
    required String lessonId,
    required int wordIndex,
  }) {
    final mistakes = {...mistakeCounts}..remove(wordId);
    return ProgressData(
      masteredWordIds: {...masteredWordIds, wordId},
      mistakeCounts: mistakes,
      lastLessonId: lessonId,
      lastWordIndex: wordIndex,
    );
  }

  ProgressData atPosition(String lessonId, int wordIndex) {
    return ProgressData(
      masteredWordIds: masteredWordIds,
      mistakeCounts: mistakeCounts,
      lastLessonId: lessonId,
      lastWordIndex: wordIndex,
    );
  }

  factory ProgressData.fromJson(Map<String, dynamic> json) {
    final rawMastered = json['masteredWordIds'];
    final rawMistakes = json['mistakeCounts'];
    final rawIndex = json['lastWordIndex'];
    if (rawMastered is! List ||
        rawMastered.any((value) => value is! String) ||
        rawMistakes is! Map<String, dynamic> ||
        rawIndex is! int ||
        rawIndex < 0) {
      throw const FormatException('Saved learning progress is malformed.');
    }
    final mistakes = <String, int>{};
    for (final entry in rawMistakes.entries) {
      if (entry.value is! int || (entry.value as int) < 1) {
        throw const FormatException('Saved mistake counts are malformed.');
      }
      mistakes[entry.key] = entry.value as int;
    }
    final lessonId = json['lastLessonId'];
    if (lessonId != null && lessonId is! String) {
      throw const FormatException('Saved lesson position is malformed.');
    }
    return ProgressData(
      masteredWordIds: rawMastered.cast<String>().toSet(),
      mistakeCounts: mistakes,
      lastLessonId: lessonId as String?,
      lastWordIndex: rawIndex,
    );
  }

  Map<String, Object?> toJson() => {
        'masteredWordIds': masteredWordIds.toList()..sort(),
        'mistakeCounts': mistakeCounts,
        'lastLessonId': lastLessonId,
        'lastWordIndex': lastWordIndex,
      };
}

class ProgressStore {
  static const _storageKey = 'kalima.learning_progress.v1';

  Future<ProgressData> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_storageKey);
    if (raw == null) return const ProgressData();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Saved learning progress is malformed.');
    }
    return ProgressData.fromJson(decoded);
  }

  Future<void> save(ProgressData progress) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _storageKey,
      jsonEncode(progress.toJson()),
    );
    if (!saved) {
      throw StateError('The device could not save learning progress.');
    }
  }
}
