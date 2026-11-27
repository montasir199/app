import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/data/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('mastery is unique and a correct answer clears its review item', () {
    const initial = ProgressData();
    final missed = initial.withMistake(
      'hello',
      lessonId: 'greetings',
      wordIndex: 2,
    );
    final mastered = missed.withCorrectAnswer(
      'hello',
      lessonId: 'greetings',
      wordIndex: 2,
    );
    final masteredAgain = mastered.withCorrectAnswer(
      'hello',
      lessonId: 'greetings',
      wordIndex: 2,
    );

    expect(mastered.masteredWordIds, {'hello'});
    expect(mastered.mistakeCounts, isEmpty);
    expect(masteredAgain.masteredWordIds, {'hello'});
    expect(
      masteredAgain.withMistake(
        'hello',
        lessonId: 'greetings',
        wordIndex: 2,
      ).masteredWordIds,
      isEmpty,
    );
  });

  test('correct answers schedule wider review intervals and count study days', () {
    final firstDay = DateTime(2026, 1, 10, 9);
    final firstCorrect = const ProgressData().withCorrectAnswer(
      'hello',
      lessonId: 'greetings',
      wordIndex: 0,
      at: firstDay,
    );
    final secondCorrect = firstCorrect.withCorrectAnswer(
      'hello',
      lessonId: 'greetings',
      wordIndex: 0,
      at: firstDay.add(const Duration(days: 1)),
    );

    expect(firstCorrect.reviewDueAt['hello'], firstDay.add(const Duration(days: 1)));
    expect(
      secondCorrect.reviewDueAt['hello'],
      firstDay.add(const Duration(days: 4)),
    );
    expect(secondCorrect.studyStreakAt(firstDay.add(const Duration(days: 1))), 2);
    expect(
      secondCorrect.reviewWordIdsAt(firstDay.add(const Duration(days: 1))),
      isEmpty,
    );
  });

  test('an incorrect answer makes the word immediately due again', () {
    final now = DateTime(2026, 2, 1, 12);
    final mastered = const ProgressData().withCorrectAnswer(
      'hello',
      lessonId: 'greetings',
      wordIndex: 0,
      at: now.subtract(const Duration(days: 5)),
    );
    final missed = mastered.withMistake(
      'hello',
      lessonId: 'greetings',
      wordIndex: 0,
      at: now,
    );

    expect(missed.reviewWordIdsAt(now), {'hello'});
    expect(missed.correctStreaks, isEmpty);
    expect(missed.studyStreakAt(now), 1);
  });

  test('loads progress saved before review scheduling was added', () {
    final progress = ProgressData.fromJson(<String, dynamic>{
      'masteredWordIds': <String>['hello'],
      'mistakeCounts': <String, dynamic>{},
      'lastLessonId': 'greetings',
      'lastWordIndex': 0,
    });

    expect(progress.masteredWordIds, {'hello'});
    expect(progress.reviewDueAt, isEmpty);
    expect(progress.studyDates, isEmpty);
  });

  test('persists mastered words, mistakes, and the last position', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    final answeredAt = DateTime(2026, 3, 5, 12);
    final progress = const ProgressData().withMistake(
      'hello',
      lessonId: 'greetings',
      wordIndex: 3,
      at: answeredAt,
    );

    await store.save(progress);
    final loaded = await store.load();

    expect(loaded.mistakeCounts, {'hello': 1});
    expect(loaded.reviewDueAt['hello'], answeredAt);
    expect(loaded.studyDates, {'2026-03-05'});
    expect(loaded.lastLessonId, 'greetings');
    expect(loaded.lastWordIndex, 3);
  });
}
