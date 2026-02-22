import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/exam_attempt_model.dart';
import '../providers/exam_providers.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';

/// Results screen - Shows exam completion summary and statistics
class ResultsScreen extends ConsumerWidget {
  final ExamAttemptModel attempt;

  const ResultsScreen({
    super.key,
    required this.attempt,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final questions = ref.watch(currentExamQuestionsProvider);
    final scorePercentage = attempt.scorePercentage;
    final passed = attempt.isPassed;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Results'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pass/Fail card
              Card(
                color: passed
                    ? AppTheme.accentGreen.withOpacity(0.1)
                    : AppTheme.accentRed.withOpacity(0.1),
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: Column(
                    children: [
                      Icon(
                        passed ? Icons.check_circle : Icons.cancel,
                        size: 80,
                        color: passed ? AppTheme.accentGreen : AppTheme.accentRed,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        passed ? 'Congratulations!' : 'Keep Practicing',
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          color: passed ? AppTheme.accentGreen : AppTheme.accentRed,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        passed ? 'You passed the exam!' : 'You did not pass this time',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Score card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Text(
                        '${scorePercentage.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 48,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your Score',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      LinearProgressIndicator(
                        value: scorePercentage / 100,
                        minHeight: 8,
                        backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          passed ? AppTheme.accentGreen : AppTheme.accentRed,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Pass threshold: ${attempt.passThreshold}%',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          Text(
                            passed ? 'Passed ✓' : 'Not passed',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: passed ? AppTheme.accentGreen : AppTheme.accentRed,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Statistics
              Text(
                'Statistics',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Correct',
                      attempt.correctCount.toString(),
                      AppTheme.accentGreen,
                      Icons.check_circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Incorrect',
                      attempt.incorrectCount.toString(),
                      AppTheme.accentRed,
                      Icons.cancel,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Total',
                      attempt.totalQuestions.toString(),
                      Theme.of(context).colorScheme.primary,
                      Icons.quiz,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard(
                      context,
                      'Time',
                      _formatTime(attempt.timeTakenSeconds ?? 0),
                      AppTheme.accentOrange,
                      Icons.timer,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Exam details
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exam Details',
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(
                        context,
                        'Certification',
                        attempt.certificationType,
                      ),
                      _buildDetailRow(
                        context,
                        'Mode',
                        attempt.examMode == 'practice' ? 'Practice Mode' : 'Mock Exam',
                      ),
                      _buildDetailRow(
                        context,
                        'Date',
                        _formatDate(attempt.completedAt ?? attempt.startedAt),
                      ),
                      if (attempt.timeLimitSeconds != null)
                        _buildDetailRow(
                          context,
                          'Time Limit',
                          _formatTime(attempt.timeLimitSeconds!),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Action buttons
              ElevatedButton(
                onPressed: () {
                  // Navigate back to home
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                    (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                ),
                child: const Text('Back to Home'),
              ),

              const SizedBox(height: 12),

              OutlinedButton(
                onPressed: () {
                  // TODO: Implement review incorrect answers
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Review feature coming soon!'),
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                ),
                child: const Text('Review Incorrect Answers'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 12),
            Text(
              value,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    if (minutes > 0) {
      return '${minutes}m ${secs}s';
    }
    return '${secs}s';
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
