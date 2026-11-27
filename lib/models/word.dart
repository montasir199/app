class Word {
  const Word({
    required this.id,
    required this.english,
    required this.arabic,
    required this.pronunciation,
    required this.example,
    required this.exampleArabic,
  });

  final String id;
  final String english;
  final String arabic;
  final String pronunciation;
  final String example;
  final String exampleArabic;

  factory Word.fromJson(Map<String, dynamic> json) {
    return Word(
      id: _requiredString(json, 'id'),
      english: _requiredString(json, 'english'),
      arabic: _requiredString(json, 'arabic'),
      pronunciation: _requiredString(json, 'pronunciation'),
      example: _requiredString(json, 'example'),
      exampleArabic: _requiredString(json, 'exampleArabic'),
    );
  }

  static String _requiredString(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Word field "$key" must be a non-empty string.');
    }
    return value.trim();
  }
}
