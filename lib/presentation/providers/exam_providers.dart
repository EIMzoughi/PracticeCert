import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/exam_attempt_model.dart';
import '../../data/models/exam_config_model.dart';
import '../../data/models/question_bank.dart';
import '../../data/repositories/exam_repository.dart';
import '../../data/repositories/question_repository.dart';
import '../../data/services/question_selection.dart';

// Repository providers (overridden in main.dart with initialised instances)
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
final currentExamQuestionsProvider = StateProvider<List<Question>>((ref) => []);

// User answers for current session (question ID -> selected option keys)
final userAnswersProvider =
    StateProvider<Map<String, Set<String>>>((ref) => {});

// Flagged questions in current session
final flaggedQuestionsProvider = StateProvider<Set<String>>((ref) => {});

/// Filters chosen on the exam setup screen.
final questionFilterProvider =
    StateProvider<QuestionFilter>((ref) => const QuestionFilter());

/// Quiz-eligible questions matching the current filter.
final filteredQuestionsProvider = Provider<List<Question>>((ref) {
  final repo = ref.watch(questionRepositoryProvider);
  final filter = ref.watch(questionFilterProvider);
  return filter.apply(repo.quizQuestions);
});

/// Provider for getting all certification types
final certificationTypesProvider = FutureProvider<List<String>>((ref) async {
  final repo = ref.watch(questionRepositoryProvider);
  return repo.isLoaded ? [repo.examName] : <String>[];
});

/// Number of quiz-eligible questions for a certification
final questionCountProvider = Provider.family<int, String>((ref, certificationType) {
  final repo = ref.watch(questionRepositoryProvider);
  return certificationType == repo.examName ? repo.quizQuestions.length : 0;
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

    final pool = config.filter.apply(questionRepo.quizQuestions);
    final questions = drawQuestions(
      pool: pool,
      count: config.questionCount,
      domains: questionRepo.domains,
      weightByDomain: config.weightByDomain,
      shuffle: config.shuffleQuestions,
    );

    if (questions.isEmpty) {
      throw Exception('No questions match the selected filters');
    }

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

    await examRepo.saveAttempt(attempt);

    ref.read(examConfigProvider.notifier).state = config;
    ref.read(currentExamAttemptProvider.notifier).state = attempt;
    ref.read(currentExamQuestionsProvider.notifier).state = questions;
    ref.read(currentQuestionIndexProvider.notifier).state = 0;
    ref.read(userAnswersProvider.notifier).state = {};
    ref.read(flaggedQuestionsProvider.notifier).state = {};

    if (config.timeLimitMinutes != null) {
      ref.read(examTimerProvider.notifier).state = config.timeLimitMinutes! * 60;
    }
  };
});

/// Submit an answer (set of option keys) for a question
final submitAnswerProvider = Provider<void Function(String, Set<String>)>((ref) {
  return (String questionId, Set<String> selectedKeys) {
    final answers = ref.read(userAnswersProvider);
    ref.read(userAnswersProvider.notifier).state = {
      ...answers,
      questionId: Set.unmodifiable(selectedKeys),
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

    final List<UserAnswer> answers = [];
    for (final question in questions) {
      final selected = userAnswers[question.id];
      if (selected != null) {
        answers.add(UserAnswer(
          questionId: question.id,
          selectedKeys: selected.toList()..sort(),
          isCorrect: question.isAnswerCorrect(selected),
          wasFlagged: flagged.contains(question.id),
          answeredAt: DateTime.now(),
        ));
      }
    }

    final timeTaken = DateTime.now().difference(attempt.startedAt).inSeconds;

    final correctCount = answers.where((a) => a.isCorrect).length;
    final scorePercentage = (correctCount / questions.length) * 100;
    final passed = scorePercentage >= (config?.passThreshold ?? 70);

    final completedAttempt = attempt.copyWith(
      completedAt: DateTime.now(),
      userAnswers: answers,
      timeTakenSeconds: timeTaken,
      passed: passed,
    );

    final examRepo = ref.read(examRepositoryProvider);
    await examRepo.updateAttempt(completedAttempt);

    ref.read(currentExamAttemptProvider.notifier).state = completedAttempt;

    return completedAttempt;
  };
});
