# Kalima

Kalima is an offline-first Flutter app for Arabic speakers learning English vocabulary. Lessons are bundled with the app, speech uses the device's text-to-speech engine, and learning progress is stored locally. No account, server, or paid AI service is required.

## Features

- Arabic-first lesson catalogue organized by level, topic, and lesson.
- English vocabulary cards with Arabic meanings, pronunciation hints, and bilingual examples.
- Listening, meaning-choice, recall, and spelling practice, plus a review queue for missed words.
- Local progress, expanding spaced-repetition intervals, a daily learning streak, and review of missed or due words.
- Responsive layouts, Arabic RTL, visible lesson-loading errors, and accessible labels.
- Bundled A1 and A2 content across 11 lessons and 66 words; no external media assets are required.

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

## Install on a phone

### Android

Every successful GitHub Actions run publishes a debug APK named
`kalima-android-debug-apk`. Open the run under the repository's **Actions**
tab and download it from **Artifacts**. Transfer `app-debug.apk` to the phone
and allow installation from the app used to open the file if Android asks.

### iPhone with a free Apple ID

An iPhone requires an app signed by Apple. The GitHub Actions workflow can
build the Android APK, but an unsigned IPA cannot be installed on a real
iPhone. To test with a free Apple ID, use a Mac with Xcode: generate the iOS
runner with `flutter create --platforms ios .`, open
`ios/Runner.xcworkspace`, sign in to Xcode with the Apple ID, select the
Personal Team under **Signing & Capabilities**, connect and trust the iPhone,
then run `flutter run -d <device-id>`. Free personal signing is intended for
testing from Xcode and does not provide a distributable IPA.

The app's default interface language is Arabic. The content is bundled in `assets/lessons/`, and its schema is validated by `Curriculum.fromJson` and the lesson validation command. Adding accounts or synchronization would require a separate product and backend decision.

Pronunciation hints are simple learner-friendly cues rather than a formal phonetic transcription. Have lesson translations, examples, and pronunciation reviewed before publishing a production curriculum.
