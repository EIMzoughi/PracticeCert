import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/question_model.dart';

/// Service to load questions from bundled JSON assets
class AssetQuestionLoader {
  /// Load questions from a bundled JSON asset file
  /// 
  /// This automatically loads questions from assets without requiring import
  Future<List<QuestionModel>> loadQuestionsFromAsset({
    required String assetPath,
    required String certificationType,
  }) async {
    try {
      // Load the JSON string from assets
      final jsonString = await rootBundle.loadString(assetPath);
      final List<dynamic> jsonData = json.decode(jsonString);

      final List<QuestionModel> questions = [];

      int skippedCount = 0;
      
      for (final item in jsonData) {
        try {
          // Extract question data
          final int id = item['id'] ?? 0;
          final String questionText = item['question']?.toString().trim() ?? '';
          final dynamic choicesData = item['choices'];
          final String correctAnswerLetter = item['correct_answer']?.toString().trim() ?? '';
          final String explanation = item['explanation']?.toString() ?? 'No explanation provided.';

          // VALIDATION 1: Check if question text exists and is not empty
          if (questionText.isEmpty) {
            print('⚠️  Skipping question $id: Missing question text');
            skippedCount++;
            continue;
          }

          // VALIDATION 2: Check if choices exist and is a valid map
          if (choicesData == null || choicesData is! Map) {
            print('⚠️  Skipping question $id: Missing or invalid choices');
            skippedCount++;
            continue;
          }

          final Map<String, dynamic> choicesMap = choicesData as Map<String, dynamic>;

          // VALIDATION 3: Check if choices map has at least one option
          if (choicesMap.isEmpty) {
            print('⚠️  Skipping question $id: No choices provided');
            skippedCount++;
            continue;
          }

          // Convert choices map to list
          final List<String> options = [];
          final List<String> letters = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];
          
          for (final letter in letters) {
            if (choicesMap.containsKey(letter) && 
                choicesMap[letter] != null && 
                choicesMap[letter].toString().trim().isNotEmpty) {
              options.add(choicesMap[letter].toString().trim());
            }
          }

          // VALIDATION 4: Ensure we have at least 2 options (minimum for a valid question)
          if (options.length < 2) {
            print('⚠️  Skipping question $id: Less than 2 valid choices (found ${options.length})');
            skippedCount++;
            continue;
          }

          // VALIDATION 5: Check if correct answer is provided
          if (correctAnswerLetter.isEmpty) {
            print('⚠️  Skipping question $id: Missing correct answer');
            skippedCount++;
            continue;
          }

          // VALIDATION 6: Determine correct answer index and validate it exists in options
          final letterIndex = correctAnswerLetter.toUpperCase().codeUnitAt(0) - 'A'.codeUnitAt(0);
          
          if (letterIndex < 0 || letterIndex >= options.length) {
            print('⚠️  Skipping question $id: Correct answer "$correctAnswerLetter" is out of range (has ${options.length} options)');
            skippedCount++;
            continue;
          }

          final int correctAnswerIndex = letterIndex;

          // All validations passed - create question model
          final question = QuestionModel(
            id: id.toString(),
            questionText: questionText,
            options: options,
            correctAnswerIndex: correctAnswerIndex,
            explanation: explanation,
            certificationType: certificationType,
            tags: [],
            difficulty: 'medium',
            isFlagged: false,
          );

          questions.add(question);
        } catch (e) {
          print('❌ Error parsing question: $e');
          skippedCount++;
          continue;
        }
      }

      if (skippedCount > 0) {
        print('⚠️  Skipped $skippedCount invalid questions');
      }

      print('Successfully loaded ${questions.length} questions from asset: $assetPath');
      return questions;
    } catch (e) {
      print('Failed to load questions from asset: $e');
      throw Exception('Failed to load questions from asset: $e');
    }
  }

  /// Load all bundled question sets
  /// Returns a map of certification type to questions
  Future<Map<String, List<QuestionModel>>> loadAllBundledQuestions() async {
    final Map<String, List<QuestionModel>> allQuestions = {};

    // Load SAA questions
    try {
      final saaQuestions = await loadQuestionsFromAsset(
        assetPath: 'assets/SAA_Combined.json',
        certificationType: 'AWS Solutions Architect Associate',
      );
      allQuestions['AWS Solutions Architect Associate'] = saaQuestions;
    } catch (e) {
      print('Could not load SAA questions: $e');
    }

    // Add more bundled question sets here as needed
    // Example:
    // try {
    //   final devQuestions = await loadQuestionsFromAsset(
    //     assetPath: 'assets/DEV_Combined.json',
    //     certificationType: 'AWS Developer Associate',
    //   );
    //   allQuestions['AWS Developer Associate'] = devQuestions;
    // } catch (e) {
    //   print('Could not load DEV questions: $e');
    // }

    return allQuestions;
  }
}
