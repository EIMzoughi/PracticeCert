# Cert Exam Practice App

A modern Flutter mobile app for practicing certification exams (AWS, CompTIA, and more) with offline-first architecture.

## Features

- 📚 **Import Questions**: Load questions from PDF files with answers from CSV/JSON/TXT
- 📝 **Practice Mode**: Answer questions with immediate feedback and explanations
- ⏱️ **Mock Exam Mode**: Timed exams that simulate real certification tests
- 📊 **Analytics**: Track your progress with detailed statistics and history
- 🌓 **Dark Mode**: Professional Material 3 design with light and dark themes
- 💾 **Offline First**: All data stored locally, works without internet
- 🏷️ **Multiple Certifications**: Support for AWS, CompTIA, and custom certifications

## Getting Started

### Prerequisites

- Flutter SDK (3.0.0 or higher)
- Android Studio or VS Code
- Android device or emulator

### Installation

1. Clone the repository:
```bash
cd cert_exam_app
```

2. Install dependencies:
```bash
flutter pub get
```

3. Generate Hive adapters:
```bash
flutter pub run build_runner build --delete-conflicting-outputs
```

4. Run the app:
```bash
flutter run
```

## Importing Questions

See [IMPORT_GUIDE.md](IMPORT_GUIDE.md) for detailed instructions on importing your question banks.

**Quick Start:**
1. Prepare a PDF with numbered questions and multiple-choice options
2. Create a CSV/JSON/TXT file with answers and explanations
3. Use the "Import Questions" feature in the app
4. Select your files and certification type
5. Start practicing!

## Project Structure

```
lib/
├── core/                    # Core utilities and constants
│   ├── constants/
│   └── theme/
├── data/                    # Data layer
│   ├── models/              # Hive data models
│   ├── repositories/        # Data repositories
│   └── services/            # PDF parsing, answer mapping
├── presentation/            # UI layer
│   ├── providers/           # Riverpod state management
│   ├── screens/             # App screens
│   ├── widgets/             # Reusable widgets
│   └── theme/               # Theme configuration
└── main.dart                # App entry point
```

## Architecture

This app follows **Clean Architecture** principles:

- **Data Layer**: Models, repositories, and services for data management
- **Presentation Layer**: UI screens, widgets, and state management with Riverpod
- **Offline-First**: All data stored locally using Hive (NoSQL database)

## Key Technologies

- **Flutter**: Cross-platform mobile framework
- **Riverpod**: State management
- **Hive**: Local NoSQL database
- **Syncfusion PDF**: PDF parsing
- **Material 3**: Modern design system
- **Google Fonts**: Inter font family

## Usage

### Practice Mode

1. Select a certification from the home screen
2. Choose "Practice Mode" in exam setup
3. Configure number of questions and settings
4. Answer questions and see immediate feedback
5. Review explanations after each answer

### Mock Exam Mode

1. Select a certification from the home screen
2. Choose "Mock Exam" in exam setup
3. Set time limit and question count
4. Complete the timed exam
5. View results and statistics at the end

### View History

- Tap "View History" on the home screen
- See all past exam attempts
- Review scores and performance trends

## Customization

### Adding New Certification Types

Edit `lib/core/constants/app_constants.dart`:

```dart
static const List<String> certificationTypes = [
  'AWS Solutions Architect',
  'Your New Certification',  // Add here
  'Other',
];
```

### Adjusting Pass Threshold

Default pass threshold is 70%. Change in `app_constants.dart`:

```dart
static const int defaultPassThreshold = 70; // Change this value
```

## Building for Release

### Android APK

```bash
flutter build apk --release
```

The APK will be in `build/app/outputs/flutter-apk/app-release.apk`

### Android App Bundle (for Play Store)

```bash
flutter build appbundle --release
```

## Troubleshooting

### Build Runner Issues

If you encounter issues with generated files:

```bash
flutter clean
flutter pub get
flutter pub run build_runner build --delete-conflicting-outputs
```

### Import Issues

See [IMPORT_GUIDE.md](IMPORT_GUIDE.md) for detailed troubleshooting.

## Future Enhancements

- [ ] Review incorrect answers feature
- [ ] Question bookmarking and notes
- [ ] Export results to PDF
- [ ] Cloud sync (optional)
- [ ] Question difficulty ratings
- [ ] Custom study plans
- [ ] Spaced repetition algorithm

## License

This project is open source and available under the MIT License.

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

---

**Built with ❤️ using Flutter**
