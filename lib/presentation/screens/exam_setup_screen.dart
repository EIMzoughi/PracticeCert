import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/exam_config_model.dart';
import '../../core/constants/app_constants.dart';
import '../providers/exam_providers.dart';
import '../widgets/question_filter_panel.dart';
import 'question_screen.dart';

/// Exam setup screen - Configure exam parameters before starting
class ExamSetupScreen extends ConsumerStatefulWidget {
  final String certificationType;

  const ExamSetupScreen({
    super.key,
    required this.certificationType,
  });

  @override
  ConsumerState<ExamSetupScreen> createState() => _ExamSetupScreenState();
}

class _ExamSetupScreenState extends ConsumerState<ExamSetupScreen> {
  String _examMode = 'practice';
  int _questionCount = AppConstants.defaultQuestionCount;
  bool _isTimed = false;
  int _timeLimitMinutes = AppConstants.defaultMockExamDuration;
  bool _shuffleQuestions = true;
  bool _weightByDomain = false;
  int _passThreshold = AppConstants.defaultPassThreshold;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final totalQuestions =
        ref.watch(questionCountProvider(widget.certificationType));
    // Questions that pass the current filters.
    final maxQuestions = ref.watch(filteredQuestionsProvider).length;
    final effectiveCount = _effectiveCount(maxQuestions);
    final sliderMin = maxQuestions < 10 ? 1 : 10;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Exam Setup'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Certification info
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.certificationType,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$totalQuestions questions available',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Exam mode selection
              Text(
                'Exam Mode',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              
              _buildModeCard(
                title: 'Practice Mode',
                description: 'See explanations after each question',
                icon: Icons.school,
                value: 'practice',
              ),
              const SizedBox(height: 12),
              
              _buildModeCard(
                title: 'Mock Exam',
                description: 'Timed exam with results at the end',
                icon: Icons.timer,
                value: 'mock',
              ),

              const SizedBox(height: 24),

              // Filters
              Text(
                'Filters',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              const QuestionFilterPanel(),

              const SizedBox(height: 24),

              // Question count
              Text(
                'Number of Questions',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),
              
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '$effectiveCount questions',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                          Text(
                            'Max: $maxQuestions',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                      if (maxQuestions > sliderMin)
                        Slider(
                          value: effectiveCount.toDouble(),
                          min: sliderMin.toDouble(),
                          max: maxQuestions.toDouble(),
                          divisions: maxQuestions - sliderMin,
                          label: effectiveCount.toString(),
                          onChanged: (value) {
                            setState(() {
                              _questionCount = value.round();
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ),

              SwitchListTile(
                title: Text(
                  'Weight by exam domain',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                subtitle: Text(
                  'Draw questions in proportion to the official domain '
                  'weights (${ref.watch(questionRepositoryProvider).domains.map((d) => '${d.examWeightPercent}%').join(' / ')})',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                value: _weightByDomain,
                onChanged: (value) {
                  setState(() {
                    _weightByDomain = value;
                  });
                },
              ),

              const SizedBox(height: 24),

              // Timer settings
              SwitchListTile(
                title: Text(
                  'Timed Exam',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                subtitle: Text(
                  _isTimed 
                      ? '$_timeLimitMinutes minutes' 
                      : 'No time limit',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                value: _isTimed,
                onChanged: (value) {
                  setState(() {
                    _isTimed = value;
                  });
                },
              ),

              if (_isTimed) ...[
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Time Limit',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                            Text(
                              '$_timeLimitMinutes min',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                        Slider(
                          value: _timeLimitMinutes.toDouble(),
                          min: 15,
                          max: 180,
                          divisions: 33,
                          label: '$_timeLimitMinutes min',
                          onChanged: (value) {
                            setState(() {
                              _timeLimitMinutes = value.toInt();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // Additional settings
              Text(
                'Additional Settings',
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const SizedBox(height: 12),

              SwitchListTile(
                title: Text(
                  'Shuffle Questions',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                subtitle: Text(
                  'Randomize question order',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                value: _shuffleQuestions,
                onChanged: (value) {
                  setState(() {
                    _shuffleQuestions = value;
                  });
                },
              ),

              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pass Threshold: $_passThreshold%',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      Slider(
                        value: _passThreshold.toDouble(),
                        min: 50,
                        max: 90,
                        divisions: 8,
                        label: '$_passThreshold%',
                        onChanged: (value) {
                          setState(() {
                            _passThreshold = value.toInt();
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Start button
              ElevatedButton(
                onPressed:
                    _isLoading || maxQuestions == 0 ? null : _startExam,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Start Exam'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required String title,
    required String description,
    required IconData icon,
    required String value,
  }) {
    final isSelected = _examMode == value;

    return Card(
      color: isSelected
          ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
          : null,
      child: InkWell(
        onTap: () {
          setState(() {
            _examMode = value;
            // Auto-enable timer for mock exams
            if (value == 'mock') {
              _isTimed = true;
            }
          });
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: Theme.of(context).colorScheme.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Requested question count, limited to what the filters leave available.
  int _effectiveCount(int available) =>
      available == 0 ? 0 : _questionCount.clamp(1, available);

  Future<void> _startExam() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final available = ref.read(filteredQuestionsProvider).length;
      final config = ExamConfigModel(
        certificationType: widget.certificationType,
        examMode: _examMode,
        questionCount: _effectiveCount(available),
        timeLimitMinutes: _isTimed ? _timeLimitMinutes : null,
        shuffleQuestions: _shuffleQuestions,
        passThreshold: _passThreshold,
        filter: ref.read(questionFilterProvider),
        weightByDomain: _weightByDomain,
      );

      // Start the exam
      final startExam = ref.read(startExamProvider);
      await startExam(config);

      if (!mounted) return;

      // Navigate to question screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const QuestionScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting exam: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
