import 'package:hive/hive.dart';

part 'exam_attempt_model.g.dart';

/// Represents a single answer given by the user
@HiveType(typeId: 2)
class UserAnswer {
  @HiveField(0)
  final String questionId;

  /// Legacy single-answer index (0 = A). Only present on attempts saved by
  /// older app versions; new answers use [selectedKeys].
  @HiveField(1)
  final int? selectedAnswerIndex;

  @HiveField(2)
  final bool isCorrect;

  @HiveField(3)
  final bool wasFlagged;

  @HiveField(4)
  final DateTime answeredAt;

  /// Option keys the user selected, e.g. ["A", "C"].
  @HiveField(5)
  final List<String> selectedKeys;

  UserAnswer({
    required this.questionId,
    this.selectedAnswerIndex,
    List<String>? selectedKeys,
    required this.isCorrect,
    this.wasFlagged = false,
    required this.answeredAt,
  }) : selectedKeys = selectedKeys ??
            (selectedAnswerIndex != null
                ? [String.fromCharCode(65 + selectedAnswerIndex)]
                : const []);

  UserAnswer copyWith({
    String? questionId,
    List<String>? selectedKeys,
  }) {
    return UserAnswer(
      questionId: questionId ?? this.questionId,
      selectedAnswerIndex: selectedAnswerIndex,
      selectedKeys: selectedKeys ?? this.selectedKeys,
      isCorrect: isCorrect,
      wasFlagged: wasFlagged,
      answeredAt: answeredAt,
    );
  }
}

/// Data model for tracking an exam attempt
/// Stores complete history of user's exam sessions
@HiveType(typeId: 1)
class ExamAttemptModel extends HiveObject {
  /// Unique identifier for this attempt
  @HiveField(0)
  final String id;
  
  /// When the exam was started
  @HiveField(1)
  final DateTime startedAt;
  
  /// When the exam was completed
  @HiveField(2)
  final DateTime? completedAt;
  
  /// Exam mode: "practice" or "mock"
  @HiveField(3)
  final String examMode;
  
  /// Certification type
  @HiveField(4)
  final String certificationType;
  
  /// Total number of questions in this attempt
  @HiveField(5)
  final int totalQuestions;
  
  /// List of question IDs in this attempt
  @HiveField(6)
  final List<String> questionIds;
  
  /// User's answers
  @HiveField(7)
  final List<UserAnswer> userAnswers;
  
  /// Total time taken in seconds
  @HiveField(8)
  final int? timeTakenSeconds;
  
  /// Time limit in seconds (null for untimed)
  @HiveField(9)
  final int? timeLimitSeconds;
  
  /// Whether the exam was passed
  @HiveField(10)
  final bool? passed;
  
  /// Pass threshold percentage used
  @HiveField(11)
  final int passThreshold;

  ExamAttemptModel({
    required this.id,
    required this.startedAt,
    this.completedAt,
    required this.examMode,
    required this.certificationType,
    required this.totalQuestions,
    required this.questionIds,
    required this.userAnswers,
    this.timeTakenSeconds,
    this.timeLimitSeconds,
    this.passed,
    required this.passThreshold,
  });

  /// Calculate the score
  int get correctCount => userAnswers.where((a) => a.isCorrect).length;
  
  int get incorrectCount => userAnswers.where((a) => !a.isCorrect).length;
  
  int get answeredCount => userAnswers.length;
  
  int get unansweredCount => totalQuestions - answeredCount;
  
  double get scorePercentage => 
      answeredCount > 0 ? (correctCount / totalQuestions) * 100 : 0.0;
  
  bool get isCompleted => completedAt != null;
  
  bool get isPassed => passed ?? false;

  /// Create a copy with modified fields
  ExamAttemptModel copyWith({
    String? id,
    DateTime? startedAt,
    DateTime? completedAt,
    String? examMode,
    String? certificationType,
    int? totalQuestions,
    List<String>? questionIds,
    List<UserAnswer>? userAnswers,
    int? timeTakenSeconds,
    int? timeLimitSeconds,
    bool? passed,
    int? passThreshold,
  }) {
    return ExamAttemptModel(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      examMode: examMode ?? this.examMode,
      certificationType: certificationType ?? this.certificationType,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      questionIds: questionIds ?? this.questionIds,
      userAnswers: userAnswers ?? this.userAnswers,
      timeTakenSeconds: timeTakenSeconds ?? this.timeTakenSeconds,
      timeLimitSeconds: timeLimitSeconds ?? this.timeLimitSeconds,
      passed: passed ?? this.passed,
      passThreshold: passThreshold ?? this.passThreshold,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startedAt': startedAt.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
      'examMode': examMode,
      'certificationType': certificationType,
      'totalQuestions': totalQuestions,
      'questionIds': questionIds,
      'correctCount': correctCount,
      'incorrectCount': incorrectCount,
      'scorePercentage': scorePercentage,
      'timeTakenSeconds': timeTakenSeconds,
      'timeLimitSeconds': timeLimitSeconds,
      'passed': passed,
      'passThreshold': passThreshold,
    };
  }
}
