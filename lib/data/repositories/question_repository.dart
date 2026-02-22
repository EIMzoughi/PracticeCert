import 'package:hive/hive.dart';
import '../models/question_model.dart';
import 'dart:math';

/// Repository for managing questions in local storage
class QuestionRepository {
  late Box<QuestionModel> _questionBox;
  
  /// Initialize the repository and open Hive box
  Future<void> init() async {
    _questionBox = await Hive.openBox<QuestionModel>('questions_box');
  }

  /// Save a single question
  Future<void> saveQuestion(QuestionModel question) async {
    await _questionBox.put(question.id, question);
  }

  /// Save multiple questions (bulk import)
  Future<void> saveQuestions(List<QuestionModel> questions) async {
    final Map<String, QuestionModel> questionMap = {
      for (var q in questions) q.id: q
    };
    await _questionBox.putAll(questionMap);
  }

  /// Get a question by ID
  QuestionModel? getQuestionById(String id) {
    return _questionBox.get(id);
  }

  /// Get all questions
  List<QuestionModel> getAllQuestions() {
    return _questionBox.values.toList();
  }

  /// Get questions by certification type
  List<QuestionModel> getQuestionsByCertification(String certificationType) {
    return _questionBox.values
        .where((q) => q.certificationType == certificationType)
        .toList();
  }

  /// Get random questions for an exam
  List<QuestionModel> getRandomQuestions({
    required String certificationType,
    required int count,
    String? difficulty,
    List<String>? tags,
    bool shuffle = true,
  }) {
    // Filter questions
    var questions = _questionBox.values
        .where((q) => q.certificationType == certificationType)
        .toList();

    // Apply difficulty filter
    if (difficulty != null && difficulty.isNotEmpty) {
      questions = questions.where((q) => q.difficulty == difficulty).toList();
    }

    // Apply tag filter (question must have at least one matching tag)
    if (tags != null && tags.isNotEmpty) {
      questions = questions.where((q) {
        if (q.tags == null || q.tags!.isEmpty) return false;
        return q.tags!.any((tag) => tags.contains(tag));
      }).toList();
    }

    // Shuffle if requested
    if (shuffle) {
      questions.shuffle(Random());
    }

    // Return requested count (or all if fewer available)
    return questions.take(count).toList();
  }

  /// Get flagged questions
  List<QuestionModel> getFlaggedQuestions() {
    return _questionBox.values
        .where((q) => q.isFlagged)
        .toList();
  }

  /// Toggle flag status for a question
  Future<void> toggleFlag(String questionId) async {
    final question = _questionBox.get(questionId);
    if (question != null) {
      question.isFlagged = !question.isFlagged;
      await question.save();
    }
  }

  /// Update a question
  Future<void> updateQuestion(QuestionModel question) async {
    await _questionBox.put(question.id, question);
  }

  /// Delete a question
  Future<void> deleteQuestion(String id) async {
    await _questionBox.delete(id);
  }

  /// Delete all questions for a certification type
  Future<void> deleteQuestionsByCertification(String certificationType) async {
    final keysToDelete = _questionBox.values
        .where((q) => q.certificationType == certificationType)
        .map((q) => q.id)
        .toList();
    
    await _questionBox.deleteAll(keysToDelete);
  }

  /// Delete all questions
  Future<void> deleteAllQuestions() async {
    await _questionBox.clear();
  }

  /// Get count of questions by certification
  int getQuestionCount(String certificationType) {
    return _questionBox.values
        .where((q) => q.certificationType == certificationType)
        .length;
  }

  /// Get all unique certification types
  List<String> getAllCertificationTypes() {
    final types = <String>{};
    for (final question in _questionBox.values) {
      types.add(question.certificationType);
    }
    return types.toList()..sort();
  }

  /// Get statistics for a certification
  Map<String, int> getCertificationStats(String certificationType) {
    final questions = getQuestionsByCertification(certificationType);
    
    final stats = <String, int>{
      'total': questions.length,
      'flagged': questions.where((q) => q.isFlagged).length,
    };

    // Count by difficulty
    final difficulties = <String, int>{};
    for (final q in questions) {
      if (q.difficulty != null) {
        difficulties[q.difficulty!] = (difficulties[q.difficulty!] ?? 0) + 1;
      }
    }
    stats.addAll(difficulties);

    return stats;
  }

  /// Close the repository
  Future<void> close() async {
    await _questionBox.close();
  }
}
