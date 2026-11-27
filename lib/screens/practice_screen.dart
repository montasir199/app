import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/progress_store.dart';
import '../models/training_mode.dart';
import '../models/word.dart';

List<Word> buildChoices(Word answer, Iterable<Word> pool, {Random? random}) {
  final rng = random ?? Random();
  final seenMeanings = <String>{answer.arabic};
  final distractors = <Word>[];
  for (final candidate in pool) {
    if (candidate.id == answer.id || !seenMeanings.add(candidate.arabic)) {
      continue;
    }
    distractors.add(candidate);
  }
  distractors.shuffle(rng);
  final choices = [...distractors.take(3), answer]..shuffle(rng);
  return choices;
}
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({
    required this.words,
    required this.choicePool,
    required this.lessonId,
    required this.lessonTitle,
    required this.mode,
    required this.initialProgress,
    required this.progressStore,
    required this.onProgressChanged,
    super.key,
  });

  final List<Word> words;
  final List<Word> choicePool;
  final String lessonId;
  final String lessonTitle;
  final TrainingMode mode;
  final ProgressData initialProgress;
  final ProgressStore progressStore;
  final ValueChanged<ProgressData> onProgressChanged;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _tts = FlutterTts();
  final _answerController = TextEditingController();
  late int _index;
  late ProgressData _progress;
  late List<Word> _choices;
  String? _selected;
  bool _revealed = false;
  bool _saving = false;
  Object? _saveError;
  Object? _ttsError;

  Word get _word => widget.words[_index];

  @override
  void initState() {
    super.initState();
    final savedIndex = widget.initialProgress.lastLessonId == widget.lessonId
        ? widget.initialProgress.lastWordIndex
        : 0;
    _index = savedIndex < widget.words.length ? savedIndex : 0;
    _progress = widget.initialProgress;
    _choices = buildChoices(_word, widget.choicePool);
    unawaited(_configureTts());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_persist(
          _progress.atPosition(widget.lessonId, _index),
          () {},
        ));
      }
    });
  }

  Future<void> _configureTts() async {
    try {
      await _tts.setLanguage('en-US');
    } catch (error) {
      if (mounted) setState(() => _ttsError = error);
    }
  }

  @override
  void dispose() {
    _answerController.dispose();
    unawaited(_tts.stop().then<void>((_) {}));
    super.dispose();
  }

  Future<void> _speak() async {
    try {
      await _tts.speak(_word.english);
    } catch (error) {
      if (!mounted) return;
      setState(() => _ttsError = error);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تشغيل النطق: $error')),
      );
    }
  }

  Future<void> _submit(String answer, {required bool correct}) async {
    if (_saving || _selected != null) return;
    final nextProgress = correct
        ? _progress.withCorrectAnswer(
            _word.id,
            lessonId: widget.lessonId,
            wordIndex: _index,
          )
        : _progress.withMistake(
            _word.id,
            lessonId: widget.lessonId,
            wordIndex: _index,
          );
    await _persist(nextProgress, () {
      _selected = answer;
    });
  }

  Future<void> _markRecall(bool mastered) async {
    if (_saving || _selected != null) return;
    final nextProgress = mastered
        ? _progress.withCorrectAnswer(
            _word.id,
            lessonId: widget.lessonId,
            wordIndex: _index,
          )
        : _progress.withMistake(
            _word.id,
            lessonId: widget.lessonId,
            wordIndex: _index,
          );
    await _persist(nextProgress, () {
      _selected = mastered ? 'mastered' : 'review';
    });
  }

  Future<void> _persist(ProgressData nextProgress, VoidCallback update) async {
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.progressStore.save(nextProgress);
      if (!mounted) return;
      setState(() {
        _progress = nextProgress;
        update();
        _saving = false;
      });
      widget.onProgressChanged(nextProgress);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = error;
        _saving = false;
      });
    }
  }

  Future<void> _next() async {
    if (_saving) return;
    if (_index + 1 >= widget.words.length) {
      final finishedProgress =
          _progress.atPosition(widget.lessonId, widget.words.length);
      setState(() {
        _saving = true;
        _saveError = null;
      });
      try {
        await widget.progressStore.save(finishedProgress);
        if (!mounted) return;
        widget.onProgressChanged(finishedProgress);
        Navigator.of(context).pop();
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _saveError = error;
          _saving = false;
        });
      }
      return;
    }
    final nextIndex = _index + 1;
    final nextProgress = _progress.atPosition(widget.lessonId, nextIndex);
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.progressStore.save(nextProgress);
      if (!mounted) return;
      setState(() {
        _index = nextIndex;
        _progress = nextProgress;
        _choices = buildChoices(_word, widget.choicePool);
        _answerController.clear();
        _selected = null;
        _revealed = false;
        _saving = false;
      });
      widget.onProgressChanged(nextProgress);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saveError = error;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final completed = _progress.masteredWordIds
        .where((id) => widget.words.any((word) => word.id == id))
        .length;
    final isCorrect = _selected != null &&
        (_selected == 'mastered' ||
            _selected == _word.english ||
            _selected == _word.id);
    return Scaffold(
      appBar: AppBar(title: Text(widget.lessonTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Semantics(
                  label: 'الكلمة ${_index + 1} من ${widget.words.length}',
                  child: LinearProgressIndicator(
                    value: (_index + 1) / widget.words.length,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'الكلمة ${_index + 1} من ${widget.words.length} · $completed متقنة',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                _buildPrompt(context),
                const SizedBox(height: 20),
                if (_saveError != null || _ttsError != null)
                  Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        _saveError != null
                            ? 'تعذّر حفظ التقدم: $_saveError'
                            : 'تعذّر تهيئة النطق: $_ttsError',
                      ),
                    ),
                  ),
                if (widget.mode == TrainingMode.recall)
                  _buildRecallControls(context)
                else if (widget.mode == TrainingMode.spelling)
                  _buildSpellingControls(context)
                else
                  _buildChoiceControls(context),
                if (_selected != null) ...[
                  const SizedBox(height: 16),
                  _FeedbackCard(
                    correct: isCorrect,
                    word: _word,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _saving ? null : _next,
                    child: Text(
                      _index + 1 == widget.words.length ? 'إنهاء التدريب' : 'التالي',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrompt(BuildContext context) {
    final showEnglish = widget.mode == TrainingMode.meaning ||
        widget.mode == TrainingMode.recall;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(widget.mode.label,
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 16),
            if (showEnglish) ...[
              Text(
                _word.english,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .displaySmall
                    ?.copyWith(fontWeight: FontWeight.bold),
                textDirection: TextDirection.ltr,
              ),
              const SizedBox(height: 8),
              Text(_word.pronunciation, textDirection: TextDirection.ltr),
              IconButton(
                tooltip: 'استمع إلى نطق ${_word.english}',
                onPressed: _speak,
                icon: const Icon(Icons.volume_up, size: 30),
              ),
            ] else if (widget.mode == TrainingMode.listen) ...[
              Text('استمع ثم اختر المعنى',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                onPressed: _speak,
                icon: const Icon(Icons.volume_up),
                label: const Text('تشغيل النطق'),
              ),
            ] else ...[
              Text(
                _word.arabic,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text('اكتب المقابل باللغة الإنجليزية'),
            ],
            if (_revealed) ...[
              const Divider(height: 24),
              Text(_word.arabic,
                  style: Theme.of(context).textTheme.titleLarge),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChoiceControls(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final choice in _choices)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              onPressed: _saving || _selected != null
                  ? null
                  : () => _submit(
                        choice.id,
                        correct: choice.id == _word.id,
                      ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(choice.arabic,
                    style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRecallControls(BuildContext context) {
    if (_selected != null) return const SizedBox.shrink();
    if (!_revealed) {
      return FilledButton.tonal(
        onPressed: () => setState(() => _revealed = true),
        child: const Text('أظهر المعنى'),
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: _saving ? null : () => _markRecall(true),
          icon: const Icon(Icons.check),
          label: const Text('أتقنتها'),
        ),
        OutlinedButton.icon(
          onPressed: _saving ? null : () => _markRecall(false),
          icon: const Icon(Icons.replay),
          label: const Text('أراجعها لاحقًا'),
        ),
      ],
    );
  }

  Widget _buildSpellingControls(BuildContext context) {
    if (_selected != null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _answerController,
          textDirection: TextDirection.ltr,
          textCapitalization: TextCapitalization.none,
          autocorrect: false,
          enabled: !_saving,
          decoration: const InputDecoration(
            labelText: 'الكلمة الإنجليزية',
            hintText: 'Type your answer',
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (answer) => _submit(
            answer,
            correct: _isCorrectSpelling(answer),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _saving || _answerController.text.trim().isEmpty
              ? null
              : () => _submit(
                    _answerController.text,
                    correct: _isCorrectSpelling(_answerController.text),
                  ),
          child: const Text('تحقق'),
        ),
      ],
    );
  }

  bool _isCorrectSpelling(String answer) =>
      answer.trim().toLowerCase() == _word.english.trim().toLowerCase();
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.correct, required this.word});

  final bool correct;
  final Word word;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      color: correct ? colorScheme.primaryContainer : colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(correct ? 'إجابة صحيحة!' : 'الإجابة الصحيحة: ${word.english}',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(word.example, textDirection: TextDirection.ltr),
            Text(word.exampleArabic),
          ],
        ),
      ),
    );
  }
}
