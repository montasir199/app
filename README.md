# Kalima

Kalima is an offline-first Flutter app for Arabic speakers learning English vocabulary. Lessons are bundled with the app, speech uses the device's text-to-speech engine, and learning progress is stored locally. No account, server, or paid AI service is required.

## Features

- Arabic-first lesson catalogue organized by level, topic, and lesson.
- English vocabulary cards with Arabic meanings, pronunciation hints, and bilingual examples.
- Listening, meaning-choice, recall, and spelling practice, plus a review queue for missed words.
- Local progress for mastered vocabulary, review items, and the last lesson position.
- Responsive layouts, Arabic RTL, visible lesson-loading errors, and accessible labels.
- Bundled A1 and A2 lesson content; no external media assets are required.

## Run

Install Flutter, then generate the native runner projects and run:

```sh
flutter create --platforms android,ios .
flutter pub get
flutter run
```

Validate all bundled lesson files and run tests:

```sh
dart run tool/validate_lessons.dart
flutter test
flutter analyze
```

The app's default interface language is Arabic. The content is bundled in `assets/lessons/`, and its schema is validated by `Curriculum.fromJson` and the lesson validation command. Adding accounts or synchronization would require a separate product and backend decision.
