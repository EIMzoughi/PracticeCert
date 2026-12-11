import 'dart:io';

import 'package:cert_exam_app/data/models/exam_config_model.dart';
import 'package:cert_exam_app/data/models/question_bank.dart';
import 'package:cert_exam_app/data/services/question_bank_loader.dart';
import 'package:cert_exam_app/presentation/providers/exam_providers.dart';
import 'package:cert_exam_app/presentation/screens/question_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final bank = QuestionBankLoader.parse(
      File('saa_c03_questions.json').readAsStringSync());

  Widget practiceScreen(Question q) => ProviderScope(
        overrides: [
          examConfigProvider.overrideWith((ref) => ExamConfigModel(
                certificationType: bank.exam,
                examMode: 'practice',
                questionCount: 1,
                passThreshold: 70,
              )),
          currentExamQuestionsProvider.overrideWith((ref) => [q]),
        ],
        child: const MaterialApp(home: QuestionScreen()),
      );

  Future<void> tapOption(WidgetTester tester, String key) async {
    final finder = find.text('$key.');
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pump();
  }

  ElevatedButton finishButton(WidgetTester tester) =>
      tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Finish'));

  testWidgets('multiple-select: checkboxes, hint, exact count to submit',
      (tester) async {
    final q = bank.quizEligibleQuestions.firstWhere(
        (q) => q.selectCount == 2 && q.verificationStatus == VerificationStatus.verified);
    await tester.pumpWidget(practiceScreen(q));

    expect(find.byType(Checkbox), findsNWidgets(q.options.length));
    expect(find.textContaining('Select 2'), findsOneWidget);
    expect(finishButton(tester).onPressed, isNull);

    await tapOption(tester, q.correctAnswers[0]);
    expect(finishButton(tester).onPressed, isNull, reason: 'only 1 of 2 picked');

    await tapOption(tester, q.correctAnswers[1]);
    expect(finishButton(tester).onPressed, isNotNull);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Finish'));
    await tester.pump();
    expect(find.text('Correct!'), findsOneWidget);
    expect(find.text('Explanation'), findsOneWidget);
  });

  testWidgets('single-select uses radios; disputed badge shows notes',
      (tester) async {
    final q = bank.quizEligibleQuestions
        .firstWhere((q) => q.isDisputed && !q.isMultiple);
    await tester.pumpWidget(practiceScreen(q));

    expect(find.byType(Checkbox), findsNothing);
    expect(find.byIcon(Icons.radio_button_unchecked),
        findsNWidgets(q.options.length));

    await tapOption(tester, q.correctAnswers.single);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Finish'));
    await tester.pump();

    expect(find.text('Disputed'), findsWidgets);
    expect(q.disputeNotes, isNotEmpty);
    expect(find.text(q.disputeNotes.first.detail.trim()), findsOneWidget);
    // Audit-history notes (e.g. metadata changes) must not be shown.
    for (final n in q.correctionNotes.where((n) => n.type != kAnswerDisputedNote)) {
      expect(find.text(n.detail.trim()), findsNothing, reason: n.type);
    }
  });

  testWidgets('option explanations appear only after answering', (tester) async {
    final q = bank.questions.firstWhere((q) => q.id == 'SAA-C03-Q0001');
    await tester.pumpWidget(practiceScreen(q));

    for (final o in q.options) {
      expect(find.text(o.explanation!), findsNothing, reason: o.key);
    }

    await tapOption(tester, q.correctAnswers.single);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Finish'));
    await tester.pump();

    for (final o in q.options) {
      expect(find.text(o.explanation!), findsOneWidget, reason: o.key);
    }
  });

  testWidgets('reviewer note is shown as its own section', (tester) async {
    final q = bank.quizEligibleQuestions
        .firstWhere((q) => q.explanationParts.reviewerNote != null && !q.isMultiple);
    await tester.pumpWidget(practiceScreen(q));

    await tapOption(tester, q.correctAnswers.single);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Finish'));
    await tester.pump();

    expect(find.text('Reviewer note'), findsOneWidget);
    expect(find.text(q.explanationParts.reviewerNote!), findsOneWidget);
  });
}
