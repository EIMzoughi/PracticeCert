import 'package:hive/hive.dart';

import '../../core/constants/app_constants.dart';
import '../models/exam_attempt_model.dart';
import '../models/legacy_question_model.dart';
import '../models/question_bank.dart';
import '../repositories/exam_repository.dart';
import '../repositories/question_repository.dart';

/// One-time migration from the old question format (ids "1".."684",
/// questions stored in Hive) to the bundled SAA-C03 bank (ids
/// `SAA-C03-Q0001`..). Safe to run on every start: already-migrated data is
/// left unchanged.
class LegacyMigrationService {
  static final RegExp _legacyId = RegExp(r'^\d+$');

  /// Maps an old id ("7") to the new id ("SAA-C03-Q0007") using the
  /// original question number. Returns null for ids that are not legacy.
  static String? migrateQuestionId(String oldId) {
    if (!_legacyId.hasMatch(oldId)) return null;
    final number = int.parse(oldId);
    if (number < 1) return null;
    return Question.idForNumber(number);
  }

  /// Rewrites one attempt's question ids and answers and renames its
  /// certification to [newExamName]. Returns null if the attempt needs no
  /// change (already migrated, or it belongs to another certification).
  static ExamAttemptModel? migrateAttempt(
    ExamAttemptModel attempt, {
    required String newExamName,
  }) {
    if (attempt.certificationType != AppConstants.legacySaaCertificationType) {
      return null;
    }
    return attempt.copyWith(
      certificationType: newExamName,
      questionIds: [
        for (final id in attempt.questionIds) migrateQuestionId(id) ?? id,
      ],
      // UserAnswer derives selectedKeys from the legacy index (0 -> "A").
      userAnswers: [
        for (final a in attempt.userAnswers)
          a.copyWith(questionId: migrateQuestionId(a.questionId)),
      ],
    );
  }

  Future<void> run({
    required QuestionRepository questionRepo,
    required ExamRepository examRepo,
  }) async {
    await _migrateBookmarks(questionRepo);
    await _migrateAttempts(questionRepo, examRepo);
  }

  Future<void> _migrateBookmarks(QuestionRepository questionRepo) async {
    if (!await Hive.boxExists(AppConstants.legacyQuestionsBox)) return;

    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(LegacyQuestionModelAdapter());
    }
    final box =
        await Hive.openBox<LegacyQuestionModel>(AppConstants.legacyQuestionsBox);
    final newIds = <String>[];
    for (final q in box.values) {
      if (!q.isFlagged) continue;
      final newId = migrateQuestionId(q.id);
      if (newId != null && questionRepo.getQuestionById(newId) != null) {
        newIds.add(newId);
      }
    }
    await questionRepo.addBookmarks(newIds);
    // Questions now come from the bundled file; the old copy is not needed.
    await box.deleteFromDisk();
  }

  Future<void> _migrateAttempts(
    QuestionRepository questionRepo,
    ExamRepository examRepo,
  ) async {
    for (final attempt in examRepo.getAllAttempts()) {
      final migrated =
          migrateAttempt(attempt, newExamName: questionRepo.examName);
      if (migrated != null) await examRepo.updateAttempt(migrated);
    }
  }
}
