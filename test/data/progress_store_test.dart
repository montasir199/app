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

  test('persists mastered words, mistakes, and the last position', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ProgressStore();
    final progress = const ProgressData().withMistake(
      'hello',
      lessonId: 'greetings',
      wordIndex: 3,
    );

    await store.save(progress);
    final loaded = await store.load();

    expect(loaded.mistakeCounts, {'hello': 1});
    expect(loaded.lastLessonId, 'greetings');
    expect(loaded.lastWordIndex, 3);
  });
}
