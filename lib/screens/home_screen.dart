import 'dart:async';

import 'package:flutter/material.dart';

import '../data/lesson_repository.dart';
import '../data/progress_store.dart';
import '../models/curriculum.dart';
import '../models/lesson.dart';
import '../models/training_mode.dart';
import '../models/word.dart';
import 'practice_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _lessonRepository = LessonRepository();
  final _progressStore = ProgressStore();
  List<Lesson> _lessons = [];
  ProgressData _progress = const ProgressData();
  bool _loading = true;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait<Object>([
        _lessonRepository.loadCatalog(),
        _progressStore.load(),
      ]);
      final curricula = results[0] as List<Curriculum>;
      final progress = results[1] as ProgressData;
      if (!mounted) return;
      setState(() {
        _lessons = curricula.expand((Curriculum curriculum) {
          return curriculum.lessons;
        }).toList();
        _progress = progress;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error;
        _loading = false;
      });
    }
  }

  void _updateProgress(ProgressData progress) {
    setState(() => _progress = progress);
  }

  Future<void> _openPractice({
    required List<Word> words,
    required String lessonId,
    required String lessonTitle,
    required TrainingMode mode,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PracticeScreen(
          words: words,
          choicePool: [for (final lesson in _lessons) ...lesson.words],
          lessonId: lessonId,
          lessonTitle: lessonTitle,
          mode: mode,
          initialProgress: _progress,
          progressStore: _progressStore,
          onProgressChanged: _updateProgress,
        ),
      ),
    );
  }

  void _chooseMode(Lesson lesson) {
    unawaited(showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lesson.titleArabic,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              for (final mode in TrainingMode.values)
                ListTile(
                  leading: Icon(mode.icon),
                  title: Text(mode.label),
                  subtitle: Text(mode.description),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(_openPractice(
                      words: lesson.words,
                      lessonId: lesson.id,
                      lessonTitle: lesson.titleArabic,
                      mode: mode,
                    ).then<void>((_) {}));
                  },
                ),
            ],
          ),
        ),
      ),
    ));
  }

  Future<void> _openReview() async {
    final reviewIds = _progress.reviewWordIdsAt(DateTime.now());
    final missedWords = [
      for (final lesson in _lessons)
        for (final word in lesson.words)
          if (reviewIds.contains(word.id)) word,
    ];
    if (missedWords.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لا توجد كلمات للمراجعة الآن.')),
      );
      return;
    }
    await _openPractice(
      words: missedWords,
      lessonId: 'review',
      lessonTitle: 'مراجعة الكلمات',
      mode: TrainingMode.meaning,
    );
  }

  Future<void> _resume() async {
    if (_progress.lastLessonId == 'review') {
      await _openReview();
      return;
    }
    for (final lesson in _lessons) {
      if (lesson.id == _progress.lastLessonId) {
        await _openPractice(
          words: lesson.words,
          lessonId: lesson.id,
          lessonTitle: lesson.titleArabic,
          mode: TrainingMode.meaning,
        );
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('كَلِمة'),
        actions: [
          IconButton(
            tooltip: 'مراجعة الكلمات المستحقة',
            onPressed: _loading || _loadError != null ? null : _openReview,
            icon: const Icon(Icons.replay_outlined),
          ),
        ],
      ),
      body: _loading
          ? Center(
              child: Semantics(
                label: 'جارٍ تحميل الدروس',
                child: CircularProgressIndicator(),
              ),
            )
          : _loadError != null
              ? _ErrorPanel(error: _loadError!, onRetry: _load)
              : _buildCatalog(),
    );
  }

  Widget _buildCatalog() {
    final totalWords = _lessons.fold<int>(
      0,
      (total, lesson) => total + lesson.words.length,
    );
    final completedWords = _lessons.fold<int>(
      0,
      (total, lesson) =>
          total +
          lesson.words
              .where((word) => _progress.masteredWordIds.contains(word.id))
              .length,
    );
    final dueReviewCount = _progress.dueReviewCount;
    final levels = <String, List<Lesson>>{};
    for (final lesson in _lessons) {
      levels.putIfAbsent(lesson.levelId, () => []).add(lesson);
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ProgressCard(
                  completedWords: completedWords,
                  totalWords: totalWords,
                  mistakeCount: _progress.totalMistakes,
                  dueReviewCount: dueReviewCount,
                  studyStreak: _progress.studyStreakAt(DateTime.now()),
                  canResume: _progress.lastLessonId != null &&
                      (_progress.lastLessonId == 'review' ||
                          _lessons.any(
                            (lesson) => lesson.id == _progress.lastLessonId,
                          )),
                  onResume: _resume,
                ),
                const SizedBox(height: 24),
                for (final entry in levels.entries) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 8),
                    child: Text(
                      entry.value.first.levelTitleArabic,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  for (final lesson in entry.value)
                    _LessonTile(
                      lesson: lesson,
                      mastered: lesson.words
                          .where((word) =>
                              _progress.masteredWordIds.contains(word.id))
                          .length,
                      onTap: () => _chooseMode(lesson),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.completedWords,
    required this.totalWords,
    required this.mistakeCount,
    required this.dueReviewCount,
    required this.studyStreak,
    required this.canResume,
    required this.onResume,
  });

  final int completedWords;
  final int totalWords;
  final int mistakeCount;
  final int dueReviewCount;
  final int studyStreak;
  final bool canResume;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final progress = totalWords == 0 ? 0.0 : completedWords / totalWords;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('تقدّمك في التعلّم',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Semantics(
              label: 'نسبة التقدم',
              value: '${(progress * 100).round()}%',
              child: LinearProgressIndicator(value: progress, minHeight: 8),
            ),
            const SizedBox(height: 8),
            Text('$completedWords من $totalWords كلمة متقنة'),
            if (mistakeCount > 0)
              Text('$mistakeCount إجابة خاطئة محفوظة'),
            Text('كلمات مستحقة للمراجعة: $dueReviewCount'),
            Text('سلسلة التعلم: $studyStreak يوم'),
            if (canResume) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: FilledButton.tonalIcon(
                  onPressed: onResume,
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('متابعة التعلم'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({
    required this.lesson,
    required this.mastered,
    required this.onTap,
  });

  final Lesson lesson;
  final int mastered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ratio = mastered / lesson.words.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(lesson.titleArabic,
                            style: Theme.of(context).textTheme.titleMedium),
                        Text('${lesson.topicArabic} · ${lesson.words.length} كلمات'),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_left),
                ],
              ),
              const SizedBox(height: 12),
              Semantics(
                label: 'تقدم درس ${lesson.titleArabic}',
                value: '$mastered من ${lesson.words.length}',
                child: LinearProgressIndicator(value: ratio),
              ),
              const SizedBox(height: 6),
              Text('$mastered من ${lesson.words.length}'),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text('تعذّر تحميل الدروس أو التقدم المحفوظ.',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            SelectableText('$error', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('إعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }
}
