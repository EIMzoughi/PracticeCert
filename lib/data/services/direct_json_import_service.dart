import 'dart:convert';
import 'dart:io';
import '../models/question_model.dart';

/// Service to import questions directly from a combined JSON file
/// Format: Array of objects with id, question, choices, correct_answer, explanation
class DirectJsonImportService {
  /// Import questions from a JSON file with the combined format
  /// 
  /// Expected JSON structure:
  /// ```json
  /// [
  ///   {
  ///     "id": 1,
  ///     "question": "Question text here?",
  ///     "choices": {
  ///       "A": "First option",
  ///       "B": "Second option",
  ///       "C": "Third option",
  ///       "D": "Fourth option"
  ///     },
  ///     "correct_answer": "A",
  ///     "explanation": "Explanation text here"
  ///   }
  /// ]
  /// ```
  Future<List<QuestionModel>> importFromCombinedJson({
    required File jsonFile,
    required String certificationType,
  }) async {
    try {
      // Read the JSON file
      final jsonString = await jsonFile.readAsString();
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

      print('Successfully imported ${questions.length} questions from JSON');
      return questions;
    } catch (e) {
      throw Exception('Failed to import questions from JSON: $e');
    }
  }

  /// Validate the JSON structure before importing
  Future<Map<String, dynamic>> validateJsonStructure(File jsonFile) async {
    try {
      final jsonString = await jsonFile.readAsString();
      final List<dynamic> jsonData = json.decode(jsonString);

      int validQuestions = 0;
      int invalidQuestions = 0;
      final List<String> errors = [];

      for (int i = 0; i < jsonData.length; i++) {
        final item = jsonData[i];
        
        // Check required fields
        if (item['question'] == null || item['question'].toString().isEmpty) {
          errors.add('Question ${i + 1}: Missing question text');
          invalidQuestions++;
          continue;
        }

        if (item['choices'] == null || item['choices'] is! Map) {
          errors.add('Question ${i + 1}: Missing or invalid choices');
          invalidQuestions++;
          continue;
        }

        final choicesMap = item['choices'] as Map;
        if (choicesMap.isEmpty) {
          errors.add('Question ${i + 1}: No choices provided');
          invalidQuestions++;
          continue;
        }

        validQuestions++;
      }

      return {
        'valid': validQuestions,
        'invalid': invalidQuestions,
        'total': jsonData.length,
        'errors': errors,
        'isValid': invalidQuestions == 0,
      };
    } catch (e) {
      return {
        'valid': 0,
        'invalid': 0,
        'total': 0,
        'errors': ['Failed to parse JSON: $e'],
        'isValid': false,
      };
    }
  }
}
