import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/question_repository.dart';
import '../../data/repositories/exam_repository.dart';
import '../../data/models/question_model.dart';
import '../../data/models/exam_attempt_model.dart';
import '../../data/models/exam_config_model.dart';
import 'package:uuid/uuid.dart';

// Repository providers
final questionRepositoryProvider = Provider<QuestionRepository>((ref) {
  return QuestionRepository();
});

final examRepositoryProvider = Provider<ExamRepository>((ref) {
  return ExamRepository();
});

// Theme mode provider
final themeModeProvider = StateProvider<bool>((ref) => false); // false = light, true = dark

// Current exam configuration provider
final examConfigProvider = StateProvider<ExamConfigModel?>((ref) => null);

// Current exam attempt provider
final currentExamAttemptProvider = StateProvider<ExamAttemptModel?>((ref) => null);

// Current question index provider
final currentQuestionIndexProvider = StateProvider<int>((ref) => 0);

// Timer provider for mock exams (in seconds)
final examTimerProvider = StateProvider<int>((ref) => 0);

// Questions for current exam session
final currentExamQuestionsProvider = StateProvider<List<QuestionModel>>((ref) => []);

// User answers for current session (question ID -> selected answer index)
final userAnswersProvider = StateProvider<Map<String, int>>((ref) => {});

// Flagged questions in current session
final flaggedQuestionsProvider = StateProvider<Set<String>>((ref) => {});

/// Provider for getting all certification types
final certificationTypesProvider = FutureProvider<List<String>>((ref) async {
  final repo = ref.watch(questionRepositoryProvider);
  return repo.getAllCertificationTypes();
});

/// Provider for getting question count by certification
final questionCountProvider = Provider.family<int, String>((ref, certificationType) {
  final repo = ref.watch(questionRepositoryProvider);
  return repo.getQuestionCount(certificationType);
});

/// Provider for exam history
final examHistoryProvider = FutureProvider<List<ExamAttemptModel>>((ref) async {
  final repo = ref.watch(examRepositoryProvider);
  return repo.getAllAttempts();
});

/// Provider for analytics by certification
final analyticsProvider = Provider.family<Map<String, dynamic>, String>((ref, certificationType) {
  final repo = ref.watch(examRepositoryProvider);
  return repo.getAnalytics(certificationType);
});

/// Start a new exam session
final startExamProvider = Provider<Future<void> Function(ExamConfigModel)>((ref) {
  return (ExamConfigModel config) async {
    final questionRepo = ref.read(questionRepositoryProvider);
    final examRepo = ref.read(examRepositoryProvider);
    
    // Get questions based on configuration
    final questions = questionRepo.getRandomQuestions(
      certificationType: config.certificationType,
      count: config.questionCount,
      difficulty: config.difficultyFilter,
      tags: config.tagFilters,
      shuffle: config.shuffleQuestions,
    );
    
    if (questions.isEmpty) {
      throw Exception('No questions available for this certification type');
    }
    
    // Shuffle options if requested
    if (config.shuffleOptions) {
      for (final question in questions) {
        // Note: In a real implementation, you'd need to shuffle options
        // while maintaining the correct answer index
        // This is a simplified version
      }
    }
    
    // Create exam attempt
    final attempt = ExamAttemptModel(
      id: const Uuid().v4(),
      startedAt: DateTime.now(),
      examMode: config.examMode,
      certificationType: config.certificationType,
      totalQuestions: questions.length,
      questionIds: questions.map((q) => q.id).toList(),
      userAnswers: [],
      timeLimitSeconds: config.timeLimitMinutes != null 
          ? config.timeLimitMinutes! * 60 
          : null,
      passThreshold: config.passThreshold,
    );
    
    // Save attempt
    await examRepo.saveAttempt(attempt);
    
    // Update providers
    ref.read(examConfigProvider.notifier).state = config;
    ref.read(currentExamAttemptProvider.notifier).state = attempt;
    ref.read(currentExamQuestionsProvider.notifier).state = questions;
    ref.read(currentQuestionIndexProvider.notifier).state = 0;
    ref.read(userAnswersProvider.notifier).state = {};
    ref.read(flaggedQuestionsProvider.notifier).state = {};
    
    // Set timer if timed exam
    if (config.timeLimitMinutes != null) {
      ref.read(examTimerProvider.notifier).state = config.timeLimitMinutes! * 60;
    }
  };
});

/// Submit an answer for the current question
final submitAnswerProvider = Provider<void Function(String, int)>((ref) {
  return (String questionId, int selectedAnswerIndex) {
    final answers = ref.read(userAnswersProvider);
    ref.read(userAnswersProvider.notifier).state = {
      ...answers,
      questionId: selectedAnswerIndex,
    };
  };
});

/// Toggle flag for a question
final toggleFlagProvider = Provider<void Function(String)>((ref) {
  return (String questionId) {
    final flagged = ref.read(flaggedQuestionsProvider);
    final newFlagged = Set<String>.from(flagged);
    
    if (newFlagged.contains(questionId)) {
      newFlagged.remove(questionId);
    } else {
      newFlagged.add(questionId);
    }
    
    ref.read(flaggedQuestionsProvider.notifier).state = newFlagged;
  };
});

/// Complete the current exam
final completeExamProvider = Provider<Future<ExamAttemptModel> Function()>((ref) {
  return () async {
    final attempt = ref.read(currentExamAttemptProvider);
    if (attempt == null) {
      throw Exception('No active exam attempt');
    }
    
    final questions = ref.read(currentExamQuestionsProvider);
    final userAnswers = ref.read(userAnswersProvider);
    final flagged = ref.read(flaggedQuestionsProvider);
    final config = ref.read(examConfigProvider);
    
    // Build user answers list
    final List<UserAnswer> answers = [];
    for (final question in questions) {
      final selectedIndex = userAnswers[question.id];
      if (selectedIndex != null) {
        answers.add(UserAnswer(
          questionId: question.id,
          selectedAnswerIndex: selectedIndex,
          isCorrect: question.isCorrect(selectedIndex),
          wasFlagged: flagged.contains(question.id),
          answeredAt: DateTime.now(),
        ));
      }
    }
    
    // Calculate time taken
    final timeTaken = DateTime.now().difference(attempt.startedAt).inSeconds;
    
    // Determine if passed
    final correctCount = answers.where((a) => a.isCorrect).length;
    final scorePercentage = (correctCount / questions.length) * 100;
    final passed = scorePercentage >= (config?.passThreshold ?? 70);
    
    // Update attempt
    final completedAttempt = attempt.copyWith(
      completedAt: DateTime.now(),
      userAnswers: answers,
      timeTakenSeconds: timeTaken,
      passed: passed,
    );
    
    // Save to repository
    final examRepo = ref.read(examRepositoryProvider);
    await examRepo.updateAttempt(completedAttempt);
    
    // Update provider
    ref.read(currentExamAttemptProvider.notifier).state = completedAttempt;
    
    return completedAttempt;
  };
});
