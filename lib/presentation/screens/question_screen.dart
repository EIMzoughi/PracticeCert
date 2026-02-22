import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../providers/exam_providers.dart';
import '../../data/models/question_model.dart';
import '../theme/app_theme.dart';
import 'results_screen.dart';

/// Main question screen for both practice and mock exam modes
class QuestionScreen extends ConsumerStatefulWidget {
  const QuestionScreen({super.key});

  @override
  ConsumerState<QuestionScreen> createState() => _QuestionScreenState();
}

class _QuestionScreenState extends ConsumerState<QuestionScreen> {
  Timer? _timer;
  int? _selectedAnswerIndex;
  bool _showExplanation = false;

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
                                      'Question ${currentIndex + 1}',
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
                                currentQuestion.questionText,
                                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Answer options
                      ...List.generate(
                        currentQuestion.options.length,
                        (index) => _buildOptionCard(
                          context,
                          currentQuestion,
                          index,
                          hasAnswered,
                          isPracticeMode,
                        ),
                      ),

                      // Explanation (practice mode only, after answering)
                      if (isPracticeMode && hasAnswered && _showExplanation) ...[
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
                    if (!hasAnswered || !isPracticeMode)
                      ElevatedButton(
                        onPressed: _selectedAnswerIndex != null
                            ? _submitAnswer
                            : null,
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
    QuestionModel question,
    int index,
    bool hasAnswered,
    bool isPracticeMode,
  ) {
    final userAnswers = ref.watch(userAnswersProvider);
    final selectedIndex = userAnswers[question.id];
    final isSelected = _selectedAnswerIndex == index || 
                       (hasAnswered && selectedIndex == index);
    final isCorrect = question.correctAnswerIndex == index;
    
    Color? cardColor;
    Color? borderColor;
    
    if (isPracticeMode && hasAnswered && _showExplanation) {
      if (isCorrect) {
        cardColor = AppTheme.accentGreen.withOpacity(0.1);
        borderColor = AppTheme.accentGreen;
      } else if (isSelected && !isCorrect) {
        cardColor = AppTheme.accentRed.withOpacity(0.1);
        borderColor = AppTheme.accentRed;
      }
    } else if (isSelected) {
      cardColor = Theme.of(context).colorScheme.primary.withOpacity(0.1);
      borderColor = Theme.of(context).colorScheme.primary;
    }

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
        onTap: (!hasAnswered || !isPracticeMode)
            ? () {
                setState(() {
                  _selectedAnswerIndex = index;
                });
              }
            : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? (borderColor ?? Theme.of(context).colorScheme.primary)
                      : Colors.transparent,
                  border: Border.all(
                    color: borderColor ?? Theme.of(context).colorScheme.outline,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    String.fromCharCode(65 + index), // A, B, C, D, E
                    style: TextStyle(
                      color: isSelected ? Colors.white : null,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  question.options[index],
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              if (isPracticeMode && hasAnswered && _showExplanation && isCorrect)
                const Icon(Icons.check_circle, color: AppTheme.accentGreen),
              if (isPracticeMode && hasAnswered && _showExplanation && 
                  isSelected && !isCorrect)
                const Icon(Icons.cancel, color: AppTheme.accentRed),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExplanationCard(BuildContext context, QuestionModel question) {
    final userAnswers = ref.watch(userAnswersProvider);
    final selectedIndex = userAnswers[question.id];
    final isCorrect = selectedIndex == question.correctAnswerIndex;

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
                Text(
                  isCorrect ? 'Correct!' : 'Incorrect',
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                    color: isCorrect ? AppTheme.accentGreen : AppTheme.accentRed,
                  ),
                ),
              ],
            ),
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
            Text(
              question.explanation,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  void _submitAnswer() {
    if (_selectedAnswerIndex == null) return;

    final questions = ref.read(currentExamQuestionsProvider);
    final currentIndex = ref.read(currentQuestionIndexProvider);
    final currentQuestion = questions[currentIndex];
    final config = ref.read(examConfigProvider);

    // Save answer
    ref.read(submitAnswerProvider)(currentQuestion.id, _selectedAnswerIndex!);

    // In practice mode, show explanation immediately
    if (config?.isPracticeMode ?? true) {
      setState(() {
        _showExplanation = true;
      });
    } else {
      // In mock mode, move to next question automatically
      _nextQuestion();
    }
  }

  void _nextQuestion() {
    final questions = ref.read(currentExamQuestionsProvider);
    final currentIndex = ref.read(currentQuestionIndexProvider);

    if (currentIndex < questions.length - 1) {
      ref.read(currentQuestionIndexProvider.notifier).state = currentIndex + 1;
      setState(() {
        _selectedAnswerIndex = null;
        _showExplanation = false;
      });
    } else {
      // Last question - complete exam
      _completeExam();
    }
  }

  void _previousQuestion() {
    final currentIndex = ref.read(currentQuestionIndexProvider);
    if (currentIndex > 0) {
      ref.read(currentQuestionIndexProvider.notifier).state = currentIndex - 1;
      setState(() {
        _selectedAnswerIndex = null;
        _showExplanation = false;
      });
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
