import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'data/models/exam_attempt_model.dart';
import 'data/repositories/question_repository.dart';
import 'data/repositories/exam_repository.dart';
import 'data/services/legacy_migration_service.dart';
import 'data/services/question_bank_loader.dart';
import 'presentation/theme/app_theme.dart';
import 'presentation/providers/exam_providers.dart';
import 'presentation/screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  Hive.registerAdapter(ExamAttemptModelAdapter());
  Hive.registerAdapter(UserAnswerAdapter());

  final questionRepo = QuestionRepository();
  await questionRepo.init();

  final examRepo = ExamRepository();
  await examRepo.init();

  try {
    questionRepo.setBank(await QuestionBankLoader().load());
    debugPrint('Loaded ${questionRepo.allQuestions.length} questions '
        '(${questionRepo.quizQuestions.length} usable in quizzes)');

    // Move old bookmarks and attempt history to the new question ids.
    await LegacyMigrationService()
        .run(questionRepo: questionRepo, examRepo: examRepo);
  } catch (e, st) {
    // Keep the app usable (history etc.) even if loading/migration fails.
    debugPrint('Error loading question bank: $e\n$st');
  }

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
