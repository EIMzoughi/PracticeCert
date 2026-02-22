/// App-wide constants for the certification exam app
class AppConstants {
  // Hive Box Names
  static const String questionsBox = 'questions_box';
  static const String examAttemptsBox = 'exam_attempts_box';
  static const String settingsBox = 'settings_box';
  
  // Exam Configuration
  static const int defaultPassThreshold = 70; // 70%
  static const int defaultMockExamDuration = 90; // 90 minutes
  static const int defaultQuestionCount = 65;
  
  // Question Parsing Patterns
  // Matches patterns like: "1. What is...", "Question 1:", etc.
  static const String questionNumberPattern = r'^\s*(?:Question\s+)?(\d+)[\.\:\)]';
  
  // Matches multiple choice options: "A)", "A.", "a)", etc.
  static const String optionPattern = r'^\s*([A-Ea-e])[\.\:\)]';
  
  // Certification Types
  static const List<String> certificationTypes = [
    'AWS Solutions Architect',
    'AWS Developer',
    'AWS SysOps Administrator',
    'CompTIA A+',
    'CompTIA Security+',
    'Other',
  ];
  
  // UI Constants
  static const double defaultPadding = 16.0;
  static const double cardElevation = 2.0;
  static const Duration animationDuration = Duration(milliseconds: 300);
  
  // Answer File Formats
  static const List<String> supportedAnswerFormats = ['csv', 'json', 'txt'];
}
