import 'package:flutter/material.dart';

enum TrainingMode { listen, meaning, recall, spelling }

extension TrainingModeLabels on TrainingMode {
  String get label => switch (this) {
        TrainingMode.listen => 'استماع',
        TrainingMode.meaning => 'اختيار المعنى',
        TrainingMode.recall => 'تذكّر الكلمة',
        TrainingMode.spelling => 'كتابة الإجابة',
      };

  String get description => switch (this) {
        TrainingMode.listen => 'استمع إلى الكلمة واختر معناها',
        TrainingMode.meaning => 'اختر الترجمة الصحيحة للكلمة',
        TrainingMode.recall => 'حاول تذكّر المعنى قبل كشفه',
        TrainingMode.spelling => 'اكتب الكلمة الإنجليزية من معناها',
      };

  IconData get icon => switch (this) {
        TrainingMode.listen => Icons.volume_up_outlined,
        TrainingMode.meaning => Icons.quiz_outlined,
        TrainingMode.recall => Icons.psychology_outlined,
        TrainingMode.spelling => Icons.edit_outlined,
      };
}
