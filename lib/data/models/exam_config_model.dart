import 'package:hive/hive.dart';

part 'exam_config_model.g.dart';

/// Configuration for an exam session
@HiveType(typeId: 3)
class ExamConfigModel {
  /// Certification type to practice
  @HiveField(0)
  final String certificationType;
  
  /// Exam mode: "practice" or "mock"
  @HiveField(1)
  final String examMode;
  
  /// Number of questions to include
  @HiveField(2)
  final int questionCount;
  
  /// Time limit in minutes (null for untimed)
  @HiveField(3)
  final int? timeLimitMinutes;
  
  /// Whether to shuffle questions
  @HiveField(4)
  final bool shuffleQuestions;
  
  /// Whether to shuffle answer options
  @HiveField(5)
  final bool shuffleOptions;
  
  /// Pass threshold percentage
  @HiveField(6)
  final int passThreshold;
  
  /// Optional difficulty filter
  @HiveField(7)
  final String? difficultyFilter;
  
  /// Optional tag filters
  @HiveField(8)
  final List<String>? tagFilters;

  ExamConfigModel({
    required this.certificationType,
    required this.examMode,
    required this.questionCount,
    this.timeLimitMinutes,
    this.shuffleQuestions = true,
    this.shuffleOptions = true,
    required this.passThreshold,
    this.difficultyFilter,
    this.tagFilters,
  });

  /// Check if this is a practice mode exam
  bool get isPracticeMode => examMode == 'practice';
  
  /// Check if this is a mock exam
  bool get isMockMode => examMode == 'mock';
  
  /// Check if exam is timed
  bool get isTimed => timeLimitMinutes != null;

  /// Create a copy with modified fields
  ExamConfigModel copyWith({
    String? certificationType,
    String? examMode,
    int? questionCount,
    int? timeLimitMinutes,
    bool? shuffleQuestions,
    bool? shuffleOptions,
    int? passThreshold,
    String? difficultyFilter,
    List<String>? tagFilters,
  }) {
    return ExamConfigModel(
      certificationType: certificationType ?? this.certificationType,
      examMode: examMode ?? this.examMode,
      questionCount: questionCount ?? this.questionCount,
      timeLimitMinutes: timeLimitMinutes ?? this.timeLimitMinutes,
      shuffleQuestions: shuffleQuestions ?? this.shuffleQuestions,
      shuffleOptions: shuffleOptions ?? this.shuffleOptions,
      passThreshold: passThreshold ?? this.passThreshold,
      difficultyFilter: difficultyFilter ?? this.difficultyFilter,
      tagFilters: tagFilters ?? this.tagFilters,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'certificationType': certificationType,
      'examMode': examMode,
      'questionCount': questionCount,
      'timeLimitMinutes': timeLimitMinutes,
      'shuffleQuestions': shuffleQuestions,
      'shuffleOptions': shuffleOptions,
      'passThreshold': passThreshold,
      'difficultyFilter': difficultyFilter,
      'tagFilters': tagFilters,
    };
  }

  /// Create from JSON
  factory ExamConfigModel.fromJson(Map<String, dynamic> json) {
    return ExamConfigModel(
      certificationType: json['certificationType'] as String,
      examMode: json['examMode'] as String,
      questionCount: json['questionCount'] as int,
      timeLimitMinutes: json['timeLimitMinutes'] as int?,
      shuffleQuestions: json['shuffleQuestions'] as bool? ?? true,
      shuffleOptions: json['shuffleOptions'] as bool? ?? true,
      passThreshold: json['passThreshold'] as int,
      difficultyFilter: json['difficultyFilter'] as String?,
      tagFilters: json['tagFilters'] != null 
          ? List<String>.from(json['tagFilters'] as List) 
          : null,
    );
  }
}
