import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/data/progress_store.dart';
import 'package:kalima/models/training_mode.dart';
import 'package:kalima/models/word.dart';
import 'package:kalima/screens/practice_screen.dart';

const _ttsChannel = MethodChannel('flutter_tts');

const _hello = Word(
  id: 'hello',
  english: 'hello',
  arabic: 'مرحبًا',
  pronunciation: 'heh-LOH',
  example: 'Hello, Sara.',
  exampleArabic: 'مرحبًا يا سارة.',
);

const _goodbye = Word(
  id: 'goodbye',
  english: 'goodbye',
  arabic: 'وداعًا',
  pronunciation: 'good-BYE',
  example: 'Goodbye, Sara.',
  exampleArabic: 'وداعًا يا سارة.',
);

class _MemoryProgressStore extends ProgressStore {
  ProgressData? latest;

  @override
  Future<void> save(ProgressData progress) async {
    latest = progress;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ttsChannel, (_) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_ttsChannel, null);
  });

  testWidgets('a correct meaning choice is saved as mastered', (tester) async {
    final store = _MemoryProgressStore();
    await tester.pumpWidget(
      MaterialApp(
        home: PracticeScreen(
          words: const [_hello],
          choicePool: const [_hello, _goodbye],
          lessonId: 'greetings',
          lessonTitle: 'التحيات',
          mode: TrainingMode.meaning,
          initialProgress: const ProgressData(),
          progressStore: store,
          onProgressChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_hello.arabic));
    await tester.pumpAndSettle();

    expect(store.latest?.masteredWordIds, contains(_hello.id));
    expect(store.latest?.mistakeCounts, isEmpty);
    expect(find.text('إجابة صحيحة!'), findsOneWidget);
  });

  testWidgets('an incorrect meaning choice is added to review', (tester) async {
    final store = _MemoryProgressStore();
    await tester.pumpWidget(
      MaterialApp(
        home: PracticeScreen(
          words: const [_hello],
          choicePool: const [_hello, _goodbye],
          lessonId: 'greetings',
          lessonTitle: 'التحيات',
          mode: TrainingMode.meaning,
          initialProgress: const ProgressData(),
          progressStore: store,
          onProgressChanged: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(_goodbye.arabic));
    await tester.pumpAndSettle();

    expect(store.latest?.masteredWordIds, isEmpty);
    expect(store.latest?.mistakeCounts, {_hello.id: 1});
  });
}
