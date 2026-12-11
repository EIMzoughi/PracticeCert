import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cert_exam_app/core/constants/app_constants.dart';
import 'package:cert_exam_app/data/models/exam_attempt_model.dart';
import 'package:cert_exam_app/data/models/question_bank.dart';
import 'package:cert_exam_app/data/services/legacy_migration_service.dart';
import 'package:cert_exam_app/data/services/question_bank_loader.dart';
import 'package:cert_exam_app/data/services/question_selection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:json_schema/json_schema.dart';

void main() {
  // `flutter test` runs with the package root as the working directory.
  final rawJson = File('saa_c03_questions.json').readAsStringSync();
  final rawSchema = File('saa_c03_questions.schema.json').readAsStringSync();
  final decoded = json.decode(rawJson) as Map<String, dynamic>;
  final bank = QuestionBankLoader.parse(rawJson);

  group('question bank file', () {
    test('validates against saa_c03_questions.schema.json', () {
      final schema = JsonSchema.create(json.decode(rawSchema));
      final result = schema.validate(decoded);
      expect(result.isValid, isTrue,
          reason: result.errors.take(20).join('\n'));
    });

    test('every correct_answers key exists in options', () {
      final problems = <String>[];
      for (final q in decoded['questions'] as List) {
        final keys = {for (final o in q['options'] as List) o['key']};
        for (final answer in q['correct_answers'] as List) {
          if (!keys.contains(answer)) {
            problems.add('${q['id']}: "$answer" not in $keys');
          }
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });

    test('parses into typed models', () {
      expect(bank.questions, hasLength(bank.questionCount));
      expect(bank.questions.map((q) => q.id).toSet(),
          hasLength(bank.questions.length),
          reason: 'ids must be unique');
      expect(bank.domains.map((d) => d.examWeightPercent).reduce((a, b) => a + b),
          100);
      for (final q in bank.questions) {
        expect(q.id, Question.idForNumber(q.originalQuestionNumber));
        expect(q.options.map((o) => o.key).toSet(), hasLength(q.options.length),
            reason: '${q.id}: duplicate option keys');
      }
    });

    test('quiz-eligible questions are answerable with select_count picks', () {
      for (final q in bank.quizEligibleQuestions) {
        expect(q.correctAnswers, hasLength(q.selectCount), reason: q.id);
        expect(q.isMultiple, q.selectCount > 1, reason: q.id);
        expect(q.options.every((o) => o.text.trim().isNotEmpty), isTrue,
            reason: q.id);
      }
    });

    test('every option of quiz-eligible questions explains why it is right or wrong',
        () {
      final problems = <String>[];
      for (final q in bank.quizEligibleQuestions) {
        for (final o in q.options) {
          final text = o.explanation?.trim() ?? '';
          final expected =
              q.correctAnswers.contains(o.key) ? 'Correct.' : 'Incorrect.';
          if (!text.startsWith(expected)) {
            problems.add('${q.id}${o.key}: should start with "$expected"');
          }
        }
      }
      expect(problems, isEmpty, reason: problems.take(20).join('\n'));
    });
  });

  group('exclusion by flag', () {
    test('questions flagged missing_options are not quiz-eligible', () {
      final flagged =
          bank.questions.where((q) => q.flags.contains(kMissingOptionsFlag));
      expect(flagged, isNotEmpty);
      for (final q in flagged) {
        expect(q.isQuizEligible, isFalse);
        expect(bank.quizEligibleQuestions, isNot(contains(q)));
        expect(const QuestionFilter().apply(bank.questions), isNot(contains(q)));
      }
      expect(bank.quizEligibleQuestions.length,
          bank.questions.length - flagged.length);
    });

    test('exclusion follows the flag, not the id', () {
      final base = bank.questions.firstWhere((q) => q.isQuizEligible);
      final json = _questionJson(decoded, base.id)
        ..['flags'] = [kMissingOptionsFlag];
      expect(Question.fromJson(json).isQuizEligible, isFalse);
    });
  });

  group('scoring', () {
    final multi = bank.quizEligibleQuestions.firstWhere((q) => q.selectCount == 2);
    final single = bank.quizEligibleQuestions.firstWhere((q) => !q.isMultiple);

    test('single-select', () {
      final correct = single.correctAnswers.single;
      final wrong = single.options.map((o) => o.key).firstWhere((k) => k != correct);
      expect(single.isAnswerCorrect([correct]), isTrue);
      expect(single.isAnswerCorrect([wrong]), isFalse);
      expect(single.isAnswerCorrect([]), isFalse);
    });

    test('multiple-select must match exactly, in any order', () {
      final correct = multi.correctAnswers;
      final extra = multi.options.map((o) => o.key).firstWhere((k) => !correct.contains(k));
      expect(multi.isAnswerCorrect(correct), isTrue);
      expect(multi.isAnswerCorrect(correct.reversed), isTrue);
      expect(multi.isAnswerCorrect([correct.first]), isFalse, reason: 'subset');
      expect(multi.isAnswerCorrect([...correct, extra]), isFalse, reason: 'superset');
      expect(multi.isAnswerCorrect([correct.first, extra]), isFalse);
    });
  });

  group('reviewer note', () {
    test('is split out of explanations that contain one', () {
      final withNote =
          bank.questions.where((q) => q.explanation.contains('Reviewer note:'));
      expect(withNote, isNotEmpty);
      for (final q in withNote) {
        final parts = q.explanationParts;
        expect(parts.reviewerNote, isNotNull, reason: q.id);
        expect(parts.reviewerNote, isNot(contains('Reviewer note:')));
        expect(parts.body, isNot(contains('Reviewer note:')), reason: q.id);
      }
    });

    test('is null otherwise and the body is unchanged', () {
      final q = bank.questions
          .firstWhere((q) => !q.explanation.contains('Reviewer note'));
      expect(q.explanationParts.reviewerNote, isNull);
      expect(q.explanationParts.body, q.explanation.trim());
    });
  });

  group('filters', () {
    final pool = bank.questions;

    test('domain and difficulty', () {
      final r = const QuestionFilter(
              domainIds: {2}, difficulties: {Difficulty.hard})
          .apply(pool);
      expect(r, isNotEmpty);
      expect(r.every((q) => q.domainId == 2 && q.difficulty == Difficulty.hard),
          isTrue);
    });

    test('topics OR services', () {
      final topic = pool.first.topic;
      const service = 'Amazon S3';
      final r = QuestionFilter(topics: {topic}, services: {service}).apply(pool);
      expect(r, isNotEmpty);
      expect(
          r.every((q) => q.topic == topic || q.services.contains(service)), isTrue);
      expect(r.length,
          pool.where((q) => q.isQuizEligible && (q.topic == topic || q.services.contains(service))).length);
    });

    test('hide disputed', () {
      final all = const QuestionFilter().apply(pool);
      final hidden = const QuestionFilter(hideDisputed: true).apply(pool);
      expect(all.any((q) => q.isDisputed), isTrue);
      expect(hidden.any((q) => q.isDisputed), isFalse);
      expect(hidden.length, all.where((q) => !q.isDisputed).length);
    });
  });

  group('exam mode (domain weights)', () {
    test('allocates 65 questions as 19/17/16/13 (largest remainder)', () {
      final weights = {
        for (final d in bank.domains) d.domainId: d.examWeightPercent,
      };
      expect(allocateByWeight(weights, 65), {1: 19, 2: 17, 3: 16, 4: 13});
      for (final n in [1, 7, 10, 33, 100]) {
        expect(allocateByWeight(weights, n).values.reduce((a, b) => a + b), n);
      }
    });

    test('drawQuestions follows the allocation', () {
      final drawn = drawQuestions(
        pool: bank.quizEligibleQuestions,
        count: 65,
        domains: bank.domains,
        weightByDomain: true,
        random: Random(42),
      );
      expect(drawn, hasLength(65));
      expect(drawn.map((q) => q.id).toSet(), hasLength(65));
      final perDomain = <int, int>{};
      for (final q in drawn) {
        perDomain[q.domainId] = (perDomain[q.domainId] ?? 0) + 1;
      }
      expect(perDomain, {1: 19, 2: 17, 3: 16, 4: 13});
    });

    test('fills from other domains when one runs short', () {
      final hardOnly =
          const QuestionFilter(difficulties: {Difficulty.hard}).apply(bank.questions);
      final drawn = drawQuestions(
        pool: hardOnly,
        count: hardOnly.length - 1,
        domains: bank.domains,
        weightByDomain: true,
        random: Random(1),
      );
      expect(drawn, hasLength(hardOnly.length - 1));
    });
  });

  group('legacy id migration', () {
    test('maps old numeric ids by original_question_number', () {
      expect(LegacyMigrationService.migrateQuestionId('7'), 'SAA-C03-Q0007');
      expect(LegacyMigrationService.migrateQuestionId('684'), 'SAA-C03-Q0684');
      expect(LegacyMigrationService.migrateQuestionId('SAA-C03-Q0007'), isNull);
      expect(LegacyMigrationService.migrateQuestionId('abc'), isNull);
      for (final n in [1, 42, 477, 684]) {
        final id = LegacyMigrationService.migrateQuestionId('$n')!;
        expect(bank.questions.singleWhere((q) => q.id == id).originalQuestionNumber, n);
      }
    });

    ExamAttemptModel legacyAttempt({String cert = AppConstants.legacySaaCertificationType}) =>
        ExamAttemptModel(
          id: 'a1',
          startedAt: DateTime(2026, 1, 1),
          examMode: 'practice',
          certificationType: cert,
          totalQuestions: 2,
          questionIds: ['5', '12'],
          userAnswers: [
            UserAnswer(
              questionId: '5',
              selectedAnswerIndex: 2,
              isCorrect: true,
              answeredAt: DateTime(2026, 1, 1),
            ),
          ],
          passThreshold: 70,
        );

    test('rewrites attempt question ids and answers', () {
      final migrated = LegacyMigrationService.migrateAttempt(legacyAttempt(),
          newExamName: bank.exam)!;
      expect(migrated.certificationType, bank.exam);
      expect(migrated.questionIds, ['SAA-C03-Q0005', 'SAA-C03-Q0012']);
      final answer = migrated.userAnswers.single;
      expect(answer.questionId, 'SAA-C03-Q0005');
      expect(answer.selectedKeys, ['C']);
      expect(answer.isCorrect, isTrue, reason: 'historical score is kept');
    });

    test('is idempotent and leaves other certifications alone', () {
      final once = LegacyMigrationService.migrateAttempt(legacyAttempt(),
          newExamName: bank.exam)!;
      expect(
          LegacyMigrationService.migrateAttempt(once, newExamName: bank.exam),
          isNull);
      expect(
          LegacyMigrationService.migrateAttempt(legacyAttempt(cert: 'CompTIA A+'),
              newExamName: bank.exam),
          isNull);
    });
  });
}

Map<String, dynamic> _questionJson(Map<String, dynamic> decoded, String id) {
  final q = (decoded['questions'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((q) => q['id'] == id);
  return json.decode(json.encode(q)) as Map<String, dynamic>;
}
