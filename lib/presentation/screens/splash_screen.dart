import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../providers/exam_providers.dart';
import 'exam_setup_screen.dart';

/// Splash screen that automatically navigates to exam setup
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();
    // Start navigation after a short delay to ensure providers are ready
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (mounted && !_hasNavigated) {
        _navigateToExam();
      }
    });
  }

  Future<void> _navigateToExam() async {
    if (_hasNavigated) return;

    try {
      print('Waiting for certifications to load...');
      
      // Correctly await the future from the provider
      // Added a timeout to prevent being stuck forever if something goes wrong
      final certTypes = await ref.read(certificationTypesProvider.future).timeout(
        const Duration(seconds: 5),
        onTimeout: () {
          print('Loading timed out, using fallback');
          return [];
        },
      );

      if (mounted && !_hasNavigated) {
        _hasNavigated = true;
        
        final certType = certTypes.isNotEmpty 
            ? certTypes.first 
            : AppConstants.examName;
            
        print('Navigating to exam setup with: $certType');
        
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => ExamSetupScreen(
              certificationType: certType,
            ),
          ),
        );
      }
    } catch (e) {
      print('Exception in navigation: $e');
      // Navigate anyway with default
      if (mounted && !_hasNavigated) {
        _hasNavigated = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => const ExamSetupScreen(
              certificationType: AppConstants.examName,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.school,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Cert Exam Practice',
              style: Theme.of(context).textTheme.displayLarge,
            ),
            const SizedBox(height: 16),
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading questions...',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
