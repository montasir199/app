import 'word.dart';

class Lesson {
  const Lesson({
    required this.id,
    required this.levelId,
    required this.levelTitle,
    required this.levelTitleArabic,
    required this.title,
    required this.titleArabic,
    required this.topic,
    required this.topicArabic,
    required this.order,
    required this.words,
  });

  final String id;
  final String levelId;
  final String levelTitle;
  final String levelTitleArabic;
  final String title;
  final String titleArabic;
  final String topic;
  final String topicArabic;
  final int order;
  final List<Word> words;

  factory Lesson.fromJson(Map<String, dynamic> json, Map<String, dynamic> level) {
    final rawWords = json['words'];
    if (rawWords is! List || rawWords.isEmpty) {
      throw const FormatException('Each lesson must contain at least one word.');
    }
    final order = json['order'];
    if (order is! int || order < 1) {
      throw const FormatException('Lesson "order" must be a positive integer.');
    }

    return Lesson(
      id: _requiredString(json, 'id'),
      levelId: _requiredString(level, 'id'),
      levelTitle: _requiredString(level, 'title'),
      levelTitleArabic: _requiredString(level, 'titleArabic'),
      title: _requiredString(json, 'title'),
      titleArabic: _requiredString(json, 'titleArabic'),
      topic: _requiredString(json, 'topic'),
      topicArabic: _requiredString(json, 'topicArabic'),
      order: order,
      words: rawWords
          .map((word) {
            if (word is! Map<String, dynamic>) {
              throw const FormatException('Each word must be a JSON object.');
            }
            return Word.fromJson(word);
          })
          .toList(growable: false),
    );
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Lesson field "$key" must be a non-empty string.');
    }
    return value.trim();
  }
}
