import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/models/question_model.dart';
import 'data/models/exam_attempt_model.dart';
import 'data/models/exam_config_model.dart';
import 'data/repositories/question_repository.dart';
import 'data/repositories/exam_repository.dart';
import 'data/services/asset_question_loader.dart';
import 'presentation/theme/app_theme.dart';
import 'presentation/providers/exam_providers.dart';
import 'presentation/screens/splash_screen.dart';

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register Hive adapters
  Hive.registerAdapter(QuestionModelAdapter());
  Hive.registerAdapter(ExamAttemptModelAdapter());
  Hive.registerAdapter(UserAnswerAdapter());
  Hive.registerAdapter(ExamConfigModelAdapter());
  
  // Initialize repositories
  final questionRepo = QuestionRepository();
  await questionRepo.init();
  
  final examRepo = ExamRepository();
  await examRepo.init();
  
  // Auto-load bundled questions if database is empty
  await _loadBundledQuestionsIfNeeded(questionRepo);
  
  runApp(
    ProviderScope(
      overrides: [
        questionRepositoryProvider.overrideWithValue(questionRepo),
        examRepositoryProvider.overrideWithValue(examRepo),
      ],
      child: const CertExamApp(),
    ),
  );
}

/// Load bundled questions from assets if the database is empty
Future<void> _loadBundledQuestionsIfNeeded(QuestionRepository questionRepo) async {
  try {
    // Check if we already have questions
    final existingQuestions = await questionRepo.getAllQuestions();
    if (existingQuestions.isNotEmpty) {
      print('Questions already loaded (${existingQuestions.length} questions)');
      return;
    }

    print('Loading bundled questions from assets...');
    
    // Import the asset loader
    final assetLoader = AssetQuestionLoader();
    final bundledQuestions = await assetLoader.loadAllBundledQuestions();
    
    // Save all bundled questions to database
    for (final entry in bundledQuestions.entries) {
      final certType = entry.key;
      final questions = entry.value;
      
      await questionRepo.saveQuestions(questions);
      print('Loaded ${questions.length} questions for $certType');
    }
    
    print('Successfully loaded all bundled questions');
  } catch (e) {
    print('Error loading bundled questions: $e');
    // Don't throw - app should still work even if bundled questions fail to load
  }
}

class CertExamApp extends ConsumerWidget {
  const CertExamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'Cert Exam Practice',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const SplashScreen(),
    );
  }
}
