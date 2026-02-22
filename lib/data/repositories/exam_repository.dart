import 'package:hive/hive.dart';
import '../models/exam_attempt_model.dart';

/// Repository for managing exam attempts and history
class ExamRepository {
  late Box<ExamAttemptModel> _attemptBox;
  
  /// Initialize the repository
  Future<void> init() async {
    _attemptBox = await Hive.openBox<ExamAttemptModel>('exam_attempts_box');
  }

  /// Save an exam attempt
  Future<void> saveAttempt(ExamAttemptModel attempt) async {
    await _attemptBox.put(attempt.id, attempt);
  }

  /// Update an existing attempt
  Future<void> updateAttempt(ExamAttemptModel attempt) async {
    await _attemptBox.put(attempt.id, attempt);
  }

  /// Get an attempt by ID
  ExamAttemptModel? getAttemptById(String id) {
    return _attemptBox.get(id);
  }

  /// Get all attempts
  List<ExamAttemptModel> getAllAttempts() {
    return _attemptBox.values.toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt)); // Most recent first
  }

  /// Get attempts by certification type
  List<ExamAttemptModel> getAttemptsByCertification(String certificationType) {
    return _attemptBox.values
        .where((a) => a.certificationType == certificationType)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  /// Get attempts by exam mode
  List<ExamAttemptModel> getAttemptsByMode(String examMode) {
    return _attemptBox.values
        .where((a) => a.examMode == examMode)
        .toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  /// Get completed attempts only
  List<ExamAttemptModel> getCompletedAttempts() {
    return _attemptBox.values
        .where((a) => a.isCompleted)
        .toList()
      ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
  }

  /// Get the most recent attempt
  ExamAttemptModel? getMostRecentAttempt() {
    final attempts = getAllAttempts();
    return attempts.isNotEmpty ? attempts.first : null;
  }

  /// Delete an attempt
  Future<void> deleteAttempt(String id) async {
    await _attemptBox.delete(id);
  }

  /// Delete all attempts
  Future<void> deleteAllAttempts() async {
    await _attemptBox.clear();
  }

  /// Get analytics for a certification type
  Map<String, dynamic> getAnalytics(String certificationType) {
    final attempts = getAttemptsByCertification(certificationType)
        .where((a) => a.isCompleted)
        .toList();

    if (attempts.isEmpty) {
      return {
        'totalAttempts': 0,
        'averageScore': 0.0,
        'highestScore': 0.0,
        'lowestScore': 0.0,
        'passRate': 0.0,
        'totalQuestions': 0,
        'totalCorrect': 0,
      };
    }

    final scores = attempts.map((a) => a.scorePercentage).toList();
    final passedCount = attempts.where((a) => a.isPassed).length;
    final totalCorrect = attempts.fold<int>(0, (sum, a) => sum + a.correctCount);
    final totalQuestions = attempts.fold<int>(0, (sum, a) => sum + a.totalQuestions);

    return {
      'totalAttempts': attempts.length,
      'averageScore': scores.reduce((a, b) => a + b) / scores.length,
      'highestScore': scores.reduce((a, b) => a > b ? a : b),
      'lowestScore': scores.reduce((a, b) => a < b ? a : b),
      'passRate': (passedCount / attempts.length) * 100,
      'totalQuestions': totalQuestions,
      'totalCorrect': totalCorrect,
      'practiceAttempts': attempts.where((a) => a.examMode == 'practice').length,
      'mockAttempts': attempts.where((a) => a.examMode == 'mock').length,
    };
  }

  /// Get recent performance trend (last N attempts)
  List<double> getPerformanceTrend({
    required String certificationType,
    int limit = 10,
  }) {
    final attempts = getAttemptsByCertification(certificationType)
        .where((a) => a.isCompleted)
        .take(limit)
        .toList()
        .reversed // Oldest to newest
        .toList();

    return attempts.map((a) => a.scorePercentage).toList();
  }

  /// Get total study time in seconds
  int getTotalStudyTime(String certificationType) {
    final attempts = getAttemptsByCertification(certificationType)
        .where((a) => a.isCompleted && a.timeTakenSeconds != null);

    return attempts.fold<int>(0, (sum, a) => sum + (a.timeTakenSeconds ?? 0));
  }

  /// Close the repository
  Future<void> close() async {
    await _attemptBox.close();
  }
}
