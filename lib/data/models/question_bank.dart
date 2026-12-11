/// Dart types for the SAA-C03 question bank (`saa_c03_questions.json`).
///
/// Written to mirror `saa_c03_questions.schema.json` (draft-07). Field names
/// map 1:1 to the JSON keys; enums cover every value the schema allows.
library;

/// Flag value that marks a question as unusable in quizzes (no option text).
const String kMissingOptionsFlag = 'missing_options';

/// Correction-note type that records a credible alternative answer.
const String kAnswerDisputedNote = 'answer_disputed';

enum Difficulty {
  easy,
  medium,
  hard;

  static Difficulty fromJson(String value) => Difficulty.values.byName(value);

  String get label => '${name[0].toUpperCase()}${name.substring(1)}';
}

enum QuestionType {
  single,
  multiple;

  static QuestionType fromJson(String value) =>
      QuestionType.values.byName(value);
}

enum VerificationStatus {
  verified('verified'),
  corrected('corrected'),
  disputed('disputed'),
  reviewerProposed('reviewer_proposed'),
  unverifiable('unverifiable');

  const VerificationStatus(this.jsonValue);
  final String jsonValue;

  static VerificationStatus fromJson(String value) =>
      VerificationStatus.values.firstWhere(
        (s) => s.jsonValue == value,
        orElse: () => throw FormatException(
            'Unknown verification_status "$value"'),
      );
}

enum AnswerSource {
  solutionFile('solution_file'),
  reviewerCorrection('reviewer_correction'),
  reviewer('reviewer'),
  none('none');

  const AnswerSource(this.jsonValue);
  final String jsonValue;

  static AnswerSource fromJson(String value) =>
      AnswerSource.values.firstWhere((s) => s.jsonValue == value,
          orElse: () =>
              throw FormatException('Unknown answer_source "$value"'));
}

enum ExplanationSource {
  solutionFile('solution_file'),
  reviewer('reviewer'),
  solutionFileAndReviewer('solution_file+reviewer');

  const ExplanationSource(this.jsonValue);
  final String jsonValue;

  static ExplanationSource fromJson(String value) =>
      ExplanationSource.values.firstWhere((s) => s.jsonValue == value,
          orElse: () =>
              throw FormatException('Unknown explanation_source "$value"'));
}

enum NoteCertainty {
  verified('verified'),
  uncertain('uncertain'),
  reviewerAssessed('reviewer_assessed');

  const NoteCertainty(this.jsonValue);
  final String jsonValue;

  static NoteCertainty fromJson(String value) =>
      NoteCertainty.values.firstWhere((s) => s.jsonValue == value,
          orElse: () => throw FormatException('Unknown certainty "$value"'));
}

/// Top-level object of the question bank file.
class QuestionBank {
  final String schemaVersion;
  final String exam;
  final String generatedAt;
  final int questionCount;
  final List<ExamDomain> domains;
  final Map<String, String> verificationStatusLegend;
  final List<Question> questions;

  const QuestionBank({
    required this.schemaVersion,
    required this.exam,
    required this.generatedAt,
    required this.questionCount,
    required this.domains,
    required this.verificationStatusLegend,
    required this.questions,
  });

  factory QuestionBank.fromJson(Map<String, dynamic> json) => QuestionBank(
        schemaVersion: json['schema_version'] as String,
        exam: json['exam'] as String,
        generatedAt: json['generated_at'] as String,
        questionCount: json['question_count'] as int,
        domains: ((json['domains'] as List?) ?? const [])
            .map((d) => ExamDomain.fromJson(d as Map<String, dynamic>))
            .toList(),
        verificationStatusLegend:
            ((json['verification_status_legend'] as Map?) ?? const {})
                .map((k, v) => MapEntry(k as String, v as String)),
        questions: (json['questions'] as List)
            .map((q) => Question.fromJson(q as Map<String, dynamic>))
            .toList(),
      );

  /// Questions that can be shown in a quiz (see [Question.isQuizEligible]).
  List<Question> get quizEligibleQuestions =>
      questions.where((q) => q.isQuizEligible).toList();
}

class ExamDomain {
  final int domainId;
  final String name;
  final int examWeightPercent;

  const ExamDomain({
    required this.domainId,
    required this.name,
    required this.examWeightPercent,
  });

  factory ExamDomain.fromJson(Map<String, dynamic> json) => ExamDomain(
        domainId: json['domain_id'] as int,
        name: json['name'] as String,
        examWeightPercent: json['exam_weight_percent'] as int,
      );
}

class AnswerOption {
  final String key;
  final String text;

  /// Why this option is correct or wrong for its question.
  final String? explanation;

  const AnswerOption({required this.key, required this.text, this.explanation});

  factory AnswerOption.fromJson(Map<String, dynamic> json) => AnswerOption(
        key: json['key'] as String,
        text: json['text'] as String,
        explanation: json['explanation'] as String?,
      );
}

class QuestionSource {
  final String questionFile;
  final String questionRef;
  final int? questionFileLine;
  final String? solutionFile;
  final String? solutionRef;
  final int? solutionFileLine;
  final AnswerSource answerSource;
  final ExplanationSource explanationSource;
  final String? originalExplanation;

  const QuestionSource({
    required this.questionFile,
    required this.questionRef,
    this.questionFileLine,
    this.solutionFile,
    this.solutionRef,
    this.solutionFileLine,
    required this.answerSource,
    required this.explanationSource,
    this.originalExplanation,
  });

  factory QuestionSource.fromJson(Map<String, dynamic> json) => QuestionSource(
        questionFile: json['question_file'] as String,
        questionRef: json['question_ref'] as String,
        questionFileLine: json['question_file_line'] as int?,
        solutionFile: json['solution_file'] as String?,
        solutionRef: json['solution_ref'] as String?,
        solutionFileLine: json['solution_file_line'] as int?,
        answerSource: AnswerSource.fromJson(json['answer_source'] as String),
        explanationSource:
            ExplanationSource.fromJson(json['explanation_source'] as String),
        originalExplanation: json['original_explanation'] as String?,
      );
}

class CorrectionNote {
  final String type;
  final String detail;
  final NoteCertainty certainty;
  final String? field;
  final List<dynamic>? originalAnswer;
  final List<dynamic>? alternativeAnswer;
  final String? reference;

  const CorrectionNote({
    required this.type,
    required this.detail,
    required this.certainty,
    this.field,
    this.originalAnswer,
    this.alternativeAnswer,
    this.reference,
  });

  factory CorrectionNote.fromJson(Map<String, dynamic> json) => CorrectionNote(
        type: json['type'] as String,
        detail: json['detail'] as String,
        certainty: NoteCertainty.fromJson(json['certainty'] as String),
        field: json['field'] as String?,
        originalAnswer: json['original_answer'] as List?,
        alternativeAnswer: json['alternative_answer'] as List?,
        reference: json['reference'] as String?,
      );
}

/// An explanation split into the main text and an optional reviewer note.
class ExplanationParts {
  final String body;
  final String? reviewerNote;

  const ExplanationParts(this.body, this.reviewerNote);
}

class Question {
  final String id;
  final int originalQuestionNumber;
  final String domain;
  final int domainId;
  final String topic;
  final Difficulty difficulty;
  final QuestionType questionType;
  final int selectCount;
  final String question;
  final List<AnswerOption> options;
  final List<String> correctAnswers;
  final String explanation;
  final List<String> keywords;
  final List<String> services;
  final QuestionSource source;
  final VerificationStatus verificationStatus;
  final List<CorrectionNote> correctionNotes;
  final List<String> flags;
  final List<int> relatedQuestions;

  const Question({
    required this.id,
    required this.originalQuestionNumber,
    required this.domain,
    required this.domainId,
    required this.topic,
    required this.difficulty,
    required this.questionType,
    required this.selectCount,
    required this.question,
    required this.options,
    required this.correctAnswers,
    required this.explanation,
    required this.keywords,
    required this.services,
    required this.source,
    required this.verificationStatus,
    required this.correctionNotes,
    required this.flags,
    required this.relatedQuestions,
  });

  factory Question.fromJson(Map<String, dynamic> json) => Question(
        id: json['id'] as String,
        originalQuestionNumber: json['original_question_number'] as int,
        domain: json['domain'] as String,
        domainId: json['domain_id'] as int,
        topic: json['topic'] as String,
        difficulty: Difficulty.fromJson(json['difficulty'] as String),
        questionType: QuestionType.fromJson(json['question_type'] as String),
        selectCount: json['select_count'] as int,
        question: json['question'] as String,
        options: (json['options'] as List)
            .map((o) => AnswerOption.fromJson(o as Map<String, dynamic>))
            .toList(),
        correctAnswers: List<String>.from(json['correct_answers'] as List),
        explanation: json['explanation'] as String,
        keywords: List<String>.from(json['keywords'] as List),
        services: List<String>.from(json['services'] as List),
        source: QuestionSource.fromJson(json['source'] as Map<String, dynamic>),
        verificationStatus: VerificationStatus.fromJson(
            json['verification_status'] as String),
        correctionNotes: (json['correction_notes'] as List)
            .map((n) => CorrectionNote.fromJson(n as Map<String, dynamic>))
            .toList(),
        flags: List<String>.from(json['flags'] as List),
        relatedQuestions: List<int>.from(json['related_questions'] as List),
      );

  /// Builds the new-format id for an original question number,
  /// e.g. 7 -> `SAA-C03-Q0007`.
  static String idForNumber(int originalQuestionNumber) =>
      'SAA-C03-Q${originalQuestionNumber.toString().padLeft(4, '0')}';

  bool get isMultiple => questionType == QuestionType.multiple;

  /// False for questions that cannot be answered (e.g. option text missing).
  bool get isQuizEligible => !flags.contains(kMissingOptionsFlag);

  bool get isDisputed => verificationStatus == VerificationStatus.disputed;

  /// Notes explaining why the answer is disputed (shown to learners).
  /// Other correction notes are audit history and are not displayed.
  List<CorrectionNote> get disputeNotes => correctionNotes
      .where((n) => n.type == kAnswerDisputedNote)
      .toList();

  /// Correct only if the selection equals [correctAnswers] exactly
  /// (same keys, any order, no extras, nothing missing).
  bool isAnswerCorrect(Iterable<String> selectedKeys) {
    final selected = selectedKeys.toSet();
    final correct = correctAnswers.toSet();
    return correct.isNotEmpty &&
        selected.length == correct.length &&
        selected.containsAll(correct);
  }

  static final RegExp _reviewerNote =
      RegExp(r'(?:^|\n\s*\n)\s*Reviewer note:\s*', caseSensitive: false);

  /// Splits a trailing "Reviewer note:" paragraph out of [explanation].
  /// Paragraphs after the note (if any) stay in the body.
  ExplanationParts get explanationParts {
    final match = _reviewerNote.firstMatch(explanation);
    if (match == null) return ExplanationParts(explanation.trim(), null);

    final before = explanation.substring(0, match.start).trim();
    final rest = explanation.substring(match.end);
    final paraEnd = RegExp(r'\n\s*\n').firstMatch(rest);
    final note = (paraEnd == null ? rest : rest.substring(0, paraEnd.start))
        .trim();
    final after =
        paraEnd == null ? '' : rest.substring(paraEnd.end).trim();
    final body = [before, after].where((s) => s.isNotEmpty).join('\n\n');
    return ExplanationParts(body, note.isEmpty ? null : note);
  }
}
