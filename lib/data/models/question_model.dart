import 'package:hive/hive.dart';

part 'question_model.g.dart';

/// Data model for a certification exam question
/// Stored locally using Hive for offline-first functionality
@HiveType(typeId: 0)
class QuestionModel extends HiveObject {
  /// Unique identifier for the question
  @HiveField(0)
  final String id;
  
  /// The question text
  @HiveField(1)
  final String questionText;
  
  /// List of answer options (typically 4-5 options)
  @HiveField(2)
  final List<String> options;
  
  /// Index of the correct answer (0-based)
  @HiveField(3)
  final int correctAnswerIndex;
  
  /// Detailed explanation of the correct answer
  @HiveField(4)
  final String explanation;
  
  /// Certification type (e.g., "AWS Solutions Architect")
  @HiveField(5)
  final String certificationType;
  
  /// Optional difficulty level (e.g., "Easy", "Medium", "Hard")
  @HiveField(6)
  final String? difficulty;
  
  /// Whether this question is flagged for review
  @HiveField(7)
  bool isFlagged;
  
  /// Optional tags for categorization (e.g., ["EC2", "VPC", "Networking"])
  @HiveField(8)
  final List<String>? tags;
  
  /// Order/position in the original source (for mapping purposes)
  @HiveField(9)
  final int? sourceOrder;

  QuestionModel({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctAnswerIndex,
    required this.explanation,
    required this.certificationType,
    this.difficulty,
    this.isFlagged = false,
    this.tags,
    this.sourceOrder,
  });

  /// Get the correct answer text
  String get correctAnswer => options[correctAnswerIndex];

  /// Check if a given answer index is correct
  bool isCorrect(int answerIndex) => answerIndex == correctAnswerIndex;

  /// Create a copy with modified fields
  QuestionModel copyWith({
    String? id,
    String? questionText,
    List<String>? options,
    int? correctAnswerIndex,
    String? explanation,
    String? certificationType,
    String? difficulty,
    bool? isFlagged,
    List<String>? tags,
    int? sourceOrder,
  }) {
    return QuestionModel(
      id: id ?? this.id,
      questionText: questionText ?? this.questionText,
      options: options ?? this.options,
      correctAnswerIndex: correctAnswerIndex ?? this.correctAnswerIndex,
      explanation: explanation ?? this.explanation,
      certificationType: certificationType ?? this.certificationType,
      difficulty: difficulty ?? this.difficulty,
      isFlagged: isFlagged ?? this.isFlagged,
      tags: tags ?? this.tags,
      sourceOrder: sourceOrder ?? this.sourceOrder,
    );
  }

  /// Convert to JSON for export/debugging
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'questionText': questionText,
      'options': options,
      'correctAnswerIndex': correctAnswerIndex,
      'explanation': explanation,
      'certificationType': certificationType,
      'difficulty': difficulty,
      'isFlagged': isFlagged,
      'tags': tags,
      'sourceOrder': sourceOrder,
    };
  }

  /// Create from JSON
  factory QuestionModel.fromJson(Map<String, dynamic> json) {
    return QuestionModel(
      id: json['id'] as String,
      questionText: json['questionText'] as String,
      options: List<String>.from(json['options'] as List),
      correctAnswerIndex: json['correctAnswerIndex'] as int,
      explanation: json['explanation'] as String,
      certificationType: json['certificationType'] as String,
      difficulty: json['difficulty'] as String?,
      isFlagged: json['isFlagged'] as bool? ?? false,
      tags: json['tags'] != null ? List<String>.from(json['tags'] as List) : null,
      sourceOrder: json['sourceOrder'] as int?,
    );
  }
}
