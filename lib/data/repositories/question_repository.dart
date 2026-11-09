import 'package:hive/hive.dart';

import '../../core/constants/app_constants.dart';
import '../models/question_bank.dart';

/// Holds the bundled question bank in memory and persists user bookmarks.
class QuestionRepository {
  QuestionBank? _bank;
  Map<String, Question> _byId = const {};
  Box<bool>? _bookmarkBox;

  /// Opens the bookmarks box. Call [setBank] once the bank is loaded.
  Future<void> init() async {
    _bookmarkBox = await Hive.openBox<bool>(AppConstants.bookmarksBox);
  }

  void setBank(QuestionBank bank) {
    _bank = bank;
    _byId = {for (final q in bank.questions) q.id: q};
  }

  bool get isLoaded => _bank != null;

  QuestionBank get bank {
    final bank = _bank;
    if (bank == null) throw StateError('Question bank not loaded');
    return bank;
  }

  String get examName => _bank?.exam ?? AppConstants.examName;

  List<ExamDomain> get domains => _bank?.domains ?? const [];

  /// Every question in the file, including ones excluded from quizzes.
  List<Question> get allQuestions => _bank?.questions ?? const [];

  /// Questions usable in a quiz (flag-based exclusion, e.g. `missing_options`).
  List<Question> get quizQuestions =>
      allQuestions.where((q) => q.isQuizEligible).toList();

  Question? getQuestionById(String id) => _byId[id];

  /// Sorted distinct topics among quiz-eligible questions.
  List<String> get topics =>
      (quizQuestions.map((q) => q.topic).toSet().toList()..sort());

  /// Sorted distinct services among quiz-eligible questions.
  List<String> get services =>
      (quizQuestions.expand((q) => q.services).toSet().toList()..sort());

  // Bookmarks --------------------------------------------------------------

  Set<String> get bookmarks =>
      _bookmarkBox?.keys.cast<String>().toSet() ?? <String>{};

  bool isBookmarked(String questionId) =>
      _bookmarkBox?.containsKey(questionId) ?? false;

  Future<void> toggleBookmark(String questionId) async {
    final box = _bookmarkBox;
    if (box == null) return;
    if (box.containsKey(questionId)) {
      await box.delete(questionId);
    } else {
      await box.put(questionId, true);
    }
  }

  Future<void> addBookmarks(Iterable<String> questionIds) async {
    await _bookmarkBox?.putAll({for (final id in questionIds) id: true});
  }

  Future<void> close() async {
    await _bookmarkBox?.close();
  }
}
