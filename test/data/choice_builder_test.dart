import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kalima/models/word.dart';
import 'package:kalima/screens/practice_screen.dart';

void main() {
  const answer = Word(
    id: 'one',
    english: 'one',
    arabic: 'واحد',
    pronunciation: 'wun',
    example: 'One book.',
    exampleArabic: 'كتاب واحد.',
  );
  const pool = [
    answer,
    Word(
      id: 'two',
      english: 'two',
      arabic: 'اثنان',
      pronunciation: 'too',
      example: 'Two books.',
      exampleArabic: 'كتابان.',
    ),
    Word(
      id: 'three',
      english: 'three',
      arabic: 'ثلاثة',
      pronunciation: 'three',
      example: 'Three books.',
      exampleArabic: 'ثلاثة كتب.',
    ),
    Word(
      id: 'duplicate',
      english: 'another',
      arabic: 'اثنان',
      pronunciation: 'uh-nuh-ther',
      example: 'Another book.',
      exampleArabic: 'كتاب آخر.',
    ),
  ];

  test('choices include the answer and contain no duplicate meanings', () {
    final choices = buildChoices(answer, pool, random: Random(4));

    expect(choices.map((word) => word.id), contains('one'));
    expect(choices.map((word) => word.arabic).toSet().length, choices.length);
    expect(choices, hasLength(3));
  });

  test('provides fewer than four options when the pool is too small', () {
    final choices = buildChoices(answer, const [answer], random: Random(4));

    expect(choices, [answer]);
  });
}
