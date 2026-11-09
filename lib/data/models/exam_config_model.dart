import '../services/question_selection.dart';

/// Configuration for an exam session (in memory only, not persisted).
class ExamConfigModel {
  /// Certification / exam name shown in history.
  final String certificationType;

  /// Exam mode: "practice" or "mock"
  final String examMode;

  /// Number of questions to include
  final int questionCount;

  /// Time limit in minutes (null for untimed)
  final int? timeLimitMinutes;

  /// Whether to shuffle questions
  final bool shuffleQuestions;

  /// Pass threshold percentage
  final int passThreshold;

  /// Domain / difficulty / topic / service / disputed filters.
  final QuestionFilter filter;

  /// Draw questions in proportion to the exam domain weights.
  final bool weightByDomain;

  const ExamConfigModel({
    required this.certificationType,
    required this.examMode,
    required this.questionCount,
    this.timeLimitMinutes,
    this.shuffleQuestions = true,
    required this.passThreshold,
    this.filter = const QuestionFilter(),
    this.weightByDomain = false,
  });

  bool get isPracticeMode => examMode == 'practice';

  bool get isMockMode => examMode == 'mock';

  bool get isTimed => timeLimitMinutes != null;
}
