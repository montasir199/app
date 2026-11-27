import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ProgressData {
  const ProgressData({
    this.masteredWordIds = const {},
    this.mistakeCounts = const {},
    this.reviewDueAt = const {},
    this.correctStreaks = const {},
    this.studyDates = const {},
    this.lastLessonId,
    this.lastWordIndex = 0,
  });

  static const _reviewIntervalsDays = [1, 3, 7, 14, 30];

  final Set<String> masteredWordIds;
  final Map<String, int> mistakeCounts;
  final Map<String, DateTime> reviewDueAt;
  final Map<String, int> correctStreaks;
  final Set<String> studyDates;
  final String? lastLessonId;
  final int lastWordIndex;

  int get totalMistakes =>
      mistakeCounts.values.fold(0, (total, count) => total + count);

  Set<String> reviewWordIdsAt(DateTime now) => {
        ...mistakeCounts.keys,
        for (final entry in reviewDueAt.entries)
          if (!entry.value.isAfter(now)) entry.key,
      };

  int get dueReviewCount => reviewWordIdsAt(DateTime.now()).length;

  int studyStreakAt(DateTime now) {
    var day = DateTime(now.year, now.month, now.day);
    if (!studyDates.contains(_dayKey(day))) {
      day = day.subtract(const Duration(days: 1));
    }

    var streak = 0;
    while (studyDates.contains(_dayKey(day))) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  ProgressData withMistake(
    String wordId, {
    required String lessonId,
    required int wordIndex,
    DateTime? at,
  }) {
    final now = at ?? DateTime.now();
    final mastered = {...masteredWordIds}..remove(wordId);
    final streaks = {...correctStreaks}..remove(wordId);
    return ProgressData(
      masteredWordIds: mastered,
      mistakeCounts: {
        ...mistakeCounts,
        wordId: (mistakeCounts[wordId] ?? 0) + 1,
      },
      reviewDueAt: {...reviewDueAt, wordId: now},
      correctStreaks: streaks,
      studyDates: {...studyDates, _dayKey(now)},
      lastLessonId: lessonId,
      lastWordIndex: wordIndex,
    );
  }

  ProgressData withCorrectAnswer(
    String wordId, {
    required String lessonId,
    required int wordIndex,
    DateTime? at,
  }) {
    final now = at ?? DateTime.now();
    final mistakes = {...mistakeCounts}..remove(wordId);
    final streak = (correctStreaks[wordId] ?? 0) + 1;
    final intervalIndex = streak - 1 < _reviewIntervalsDays.length
        ? streak - 1
        : _reviewIntervalsDays.length - 1;
    return ProgressData(
      masteredWordIds: {...masteredWordIds, wordId},
      mistakeCounts: mistakes,
      reviewDueAt: {
        ...reviewDueAt,
        wordId: now.add(Duration(days: _reviewIntervalsDays[intervalIndex])),
      },
      correctStreaks: {...correctStreaks, wordId: streak},
      studyDates: {...studyDates, _dayKey(now)},
      lastLessonId: lessonId,
      lastWordIndex: wordIndex,
    );
  }

  ProgressData atPosition(String lessonId, int wordIndex) {
    return ProgressData(
      masteredWordIds: masteredWordIds,
      mistakeCounts: mistakeCounts,
      reviewDueAt: reviewDueAt,
      correctStreaks: correctStreaks,
      studyDates: studyDates,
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
    final reviewDueAt = _parseReviewDueAt(json['reviewDueAt']);
    final correctStreaks = _parseCorrectStreaks(json['correctStreaks']);
    final rawStudyDates = json['studyDates'] ?? const [];
    if (rawStudyDates is! List ||
        rawStudyDates.any((value) => value is! String)) {
      throw const FormatException('Saved study dates are malformed.');
    }
    final lessonId = json['lastLessonId'];
    if (lessonId != null && lessonId is! String) {
      throw const FormatException('Saved lesson position is malformed.');
    }
    return ProgressData(
      masteredWordIds: rawMastered.cast<String>().toSet(),
      mistakeCounts: mistakes,
      reviewDueAt: reviewDueAt,
      correctStreaks: correctStreaks,
      studyDates: rawStudyDates.cast<String>().toSet(),
      lastLessonId: lessonId as String?,
      lastWordIndex: rawIndex,
    );
  }

  Map<String, Object?> toJson() => {
        'masteredWordIds': masteredWordIds.toList()..sort(),
        'mistakeCounts': mistakeCounts,
        'reviewDueAt': {
          for (final entry in reviewDueAt.entries)
            entry.key: entry.value.toIso8601String(),
        },
        'correctStreaks': correctStreaks,
        'studyDates': studyDates.toList()..sort(),
        'lastLessonId': lastLessonId,
        'lastWordIndex': lastWordIndex,
      };

  static Map<String, DateTime> _parseReviewDueAt(Object? value) {
    if (value == null) return {};
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Saved review schedule is malformed.');
    }
    final result = <String, DateTime>{};
    for (final entry in value.entries) {
      final date = entry.value;
      if (date is! String) {
        throw const FormatException('Saved review date is malformed.');
      }
      final parsed = DateTime.tryParse(date);
      if (parsed == null) {
        throw const FormatException('Saved review date is malformed.');
      }
      result[entry.key] = parsed;
    }
    return result;
  }

  static Map<String, int> _parseCorrectStreaks(Object? value) {
    if (value == null) return {};
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Saved correct-answer streaks are malformed.');
    }
    final result = <String, int>{};
    for (final entry in value.entries) {
      if (entry.value is! int || (entry.value as int) < 1) {
        throw const FormatException('Saved correct-answer streak is malformed.');
      }
      result[entry.key] = entry.value as int;
    }
    return result;
  }

  static String _dayKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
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
