/// App-wide constants for the certification exam app
class AppConstants {
  // Hive Box Names
  /// Old box that held imported questions (read once by the migration).
  static const String legacyQuestionsBox = 'questions_box';
  static const String bookmarksBox = 'bookmarks_box';
  static const String examAttemptsBox = 'exam_attempts_box';
  static const String settingsBox = 'settings_box';

  // Question bank
  /// Fallback name until the bank's `exam` field is loaded.
  static const String examName =
      'AWS Certified Solutions Architect - Associate (SAA-C03)';

  /// Certification name stored on attempts made with the old question file.
  static const String legacySaaCertificationType =
      'AWS Solutions Architect Associate';

  // Exam Configuration
  static const int defaultPassThreshold = 70; // 70%
  static const int defaultMockExamDuration = 90; // 90 minutes
  static const int defaultQuestionCount = 65;

  // UI Constants
  static const double defaultPadding = 16.0;
  static const double cardElevation = 2.0;
  static const Duration animationDuration = Duration(milliseconds: 300);
}
