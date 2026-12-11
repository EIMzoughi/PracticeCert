import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../providers/exam_providers.dart';
import '../../data/models/question_bank.dart';
import '../theme/app_theme.dart';
import '../widgets/question_widgets.dart';
import 'results_screen.dart';

/// Main question screen for both practice and mock exam modes
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key});

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  Timer? _timer;

  /// Option keys currently ticked for the visible question (not yet submitted).
  Set<String> _selectedKeys = {};

  @override
  void initState() {
    super.initState();
    _startTimerIfNeeded();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimerIfNeeded() {
    final config = ref.read(examConfigProvider);
    if (config?.isTimed ?? false) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        final currentTime = ref.read(examTimerProvider);
        if (currentTime > 0) {
          ref.read(examTimerProvider.notifier).state = currentTime - 1;
        } else {
          // Time's up!
          timer.cancel();
          _completeExam();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final questions = ref.watch(currentExamQuestionsProvider);
    final currentIndex = ref.watch(currentQuestionIndexProvider);
    final config = ref.watch(examConfigProvider);
    final userAnswers = ref.watch(userAnswersProvider);
    final flagged = ref.watch(flaggedQuestionsProvider);
    final timeRemaining = ref.watch(examTimerProvider);

    if (questions.isEmpty || currentIndex >= questions.length) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final currentQuestion = questions[currentIndex];
    final isPracticeMode = config?.isPracticeMode ?? true;
    final hasAnswered = userAnswers.containsKey(currentQuestion.id);
    final isFlagged = flagged.contains(currentQuestion.id);
    // Practice mode reveals the answer once submitted and locks the question.
    final showExplanation = isPracticeMode && hasAnswered;
    final canSubmit = _selectedKeys.length == currentQuestion.selectCount;

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldExit = await _showExitDialog();
        if (shouldExit == true && mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Question ${currentIndex + 1} / ${questions.length}'),
          actions: [
            // Timer display
            if (config?.isTimed ?? false)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.timer,
                        color: timeRemaining < 300
                            ? AppTheme.accentRed
                            : Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(timeRemaining),
                        style: TextStyle(
                          color: timeRemaining < 300
                              ? AppTheme.accentRed
                              : null,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // Progress indicator
              LinearProgressIndicator(
                value: (currentIndex + 1) / questions.length,
                minHeight: 4,
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Question card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Question ${currentIndex + 1}  ·  '
                                      '${currentQuestion.domain}  ·  '
                                      '${currentQuestion.difficulty.label}',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(
                                      isFlagged ? Icons.flag : Icons.flag_outlined,
                                      color: isFlagged ? AppTheme.accentOrange : null,
                                    ),
                                    onPressed: () {
                                      ref.read(toggleFlagProvider)(currentQuestion.id);
                                    },
                                    tooltip: 'Flag for review',
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                currentQuestion.question,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (currentQuestion.isMultiple) ...[
                                const SizedBox(height: 12),
                                SelectCountHint(
                                  selectCount: currentQuestion.selectCount,
                                  selectedCount: showExplanation
                                      ? userAnswers[currentQuestion.id]!.length
                                      : _selectedKeys.length,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Answer options
                      for (final option in currentQuestion.options)
                        _buildOptionCard(
                          context,
                          currentQuestion,
                          option,
                          showExplanation,
                        ),

                      // Explanation (practice mode only, after answering)
                      if (showExplanation) ...[
                        const SizedBox(height: 24),
                        _buildExplanationCard(context, currentQuestion),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom navigation
              Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    if (currentIndex > 0)
                      OutlinedButton(
                        onPressed: _previousQuestion,
                        child: const Text('Previous'),
                      ),
                    const Spacer(),
                    if (!showExplanation)
                      ElevatedButton(
                        onPressed: canSubmit ? _submitAnswer : null,
                        child: Text(
                          currentIndex == questions.length - 1
                              ? 'Finish'
                              : 'Submit',
                        ),
                      )
                    else
                      ElevatedButton(
                        onPressed: _nextQuestion,
                        child: Text(
                          currentIndex == questions.length - 1
                              ? 'Finish Exam'
                              : 'Next Question',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context,
    Question question,
    AnswerOption option,
    bool showExplanation,
  ) {
    final submitted = ref.watch(userAnswersProvider)[question.id];
    final isSelected = showExplanation
        ? (submitted?.contains(option.key) ?? false)
        : _selectedKeys.contains(option.key);
    final isCorrect = question.correctAnswers.contains(option.key);
    final primary = Theme.of(context).colorScheme.primary;

    Color? cardColor;
    Color? borderColor;

    if (showExplanation) {
      if (isCorrect) {
        cardColor = AppTheme.accentGreen.withOpacity(0.1);
        borderColor = AppTheme.accentGreen;
      } else if (isSelected) {
        cardColor = AppTheme.accentRed.withOpacity(0.1);
        borderColor = AppTheme.accentRed;
      }
    } else if (isSelected) {
      cardColor = primary.withOpacity(0.1);
      borderColor = primary;
    }

    final VoidCallback? onTap =
        showExplanation ? null : () => _toggleOption(question, option.key);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: borderColor ?? Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              if (question.isMultiple)
                Checkbox(
                  value: isSelected,
                  onChanged: onTap == null ? null : (_) => onTap(),
                  activeColor: borderColor ?? primary,
                )
              else
                // Radio-style indicator; the whole card handles the tap.
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Icon(
                    isSelected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: isSelected
                        ? (borderColor ?? primary)
                        : Theme.of(context).colorScheme.outline,
                  ),
                ),
              Text(
                '${option.key}.',
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.text,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      if (showExplanation &&
                          (option.explanation?.trim().isNotEmpty ?? false)) ...[
                        const SizedBox(height: 8),
                        Text(
                          option.explanation!.trim(),
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: isCorrect
                                    ? AppTheme.accentGreen
                                    : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (showExplanation && isCorrect)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.check_circle, color: AppTheme.accentGreen),
                ),
              if (showExplanation && isSelected && !isCorrect)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.cancel, color: AppTheme.accentRed),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleOption(Question question, String key) {
    setState(() {
      if (question.isMultiple) {
        final next = Set<String>.of(_selectedKeys);
        if (!next.remove(key)) next.add(key);
        _selectedKeys = next;
      } else {
        _selectedKeys = {key};
      }
    });
  }

  Widget _buildExplanationCard(BuildContext context, Question question) {
    final selected =
        ref.watch(userAnswersProvider)[question.id] ?? const <String>{};
    final isCorrect = question.isAnswerCorrect(selected);
    final parts = question.explanationParts;
    final hasBadge =
        VerificationBadge.infoFor(question.verificationStatus) != null;

    return Card(
      color: isCorrect
          ? AppTheme.accentGreen.withOpacity(0.1)
          : AppTheme.accentRed.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isCorrect ? Icons.check_circle : Icons.cancel,
                  color: isCorrect ? AppTheme.accentGreen : AppTheme.accentRed,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    isCorrect ? 'Correct!' : 'Incorrect',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: isCorrect ? AppTheme.accentGreen : AppTheme.accentRed,
                    ),
                  ),
                ),
                VerificationBadge(status: question.verificationStatus),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Correct answer: ${question.correctAnswers.join(', ')}',
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (hasBadge) ...[
              const SizedBox(height: 12),
              VerificationDetails(question: question),
            ],
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            Text(
              'Explanation',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            if (parts.body.isNotEmpty)
              Text(
                parts.body,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            if (parts.reviewerNote != null) ...[
              const SizedBox(height: 16),
              ReviewerNoteBox(note: parts.reviewerNote!),
            ],
          ],
        ),
      ),
    );
  }

  void _submitAnswer() {
    final questions = ref.read(currentExamQuestionsProvider);
    final currentIndex = ref.read(currentQuestionIndexProvider);
    final currentQuestion = questions[currentIndex];
    if (_selectedKeys.length != currentQuestion.selectCount) return;
    final config = ref.read(examConfigProvider);

    ref.read(submitAnswerProvider)(currentQuestion.id, _selectedKeys);

    // Practice mode: the explanation appears because the question is now
    // answered. Mock mode: move straight on.
    if (!(config?.isPracticeMode ?? true)) {
      _nextQuestion();
    }
  }

  /// Moves to [index] and restores any answer already given there.
  void _goTo(int index) {
    final questions = ref.read(currentExamQuestionsProvider);
    ref.read(currentQuestionIndexProvider.notifier).state = index;
    final saved = ref.read(userAnswersProvider)[questions[index].id];
    setState(() {
      _selectedKeys = saved == null ? {} : Set<String>.of(saved);
    });
  }

  void _nextQuestion() {
    final questions = ref.read(currentExamQuestionsProvider);
    final currentIndex = ref.read(currentQuestionIndexProvider);

    if (currentIndex < questions.length - 1) {
      _goTo(currentIndex + 1);
    } else {
      // Last question - complete exam
      _completeExam();
    }
  }

  void _previousQuestion() {
    final currentIndex = ref.read(currentQuestionIndexProvider);
    if (currentIndex > 0) {
      _goTo(currentIndex - 1);
    }
  }

  Future<void> _completeExam() async {
    try {
      final completeExam = ref.read(completeExamProvider);
      final completedAttempt = await completeExam();

      if (!mounted) return;

      // Navigate to results
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => ResultsScreen(attempt: completedAttempt),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error completing exam: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<bool?> _showExitDialog() {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit Exam?'),
        content: const Text(
          'Are you sure you want to exit? Your progress will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.accentRed,
            ),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }
}
