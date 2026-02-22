import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';

/// Service for mapping answers and explanations to parsed questions
/// Supports CSV, JSON, and TXT formats
class AnswerMapperService {
  /// Map answers from a CSV file to questions
  /// Expected CSV format: question_number, correct_answer, explanation
  /// OR: question_id, correct_answer_index, explanation
  Future<List<Map<String, dynamic>>> mapAnswersFromCsv(File csvFile) async {
    try {
      final input = await csvFile.readAsString();
      final List<List<dynamic>> rows = const CsvToListConverter().convert(input);
      
      final List<Map<String, dynamic>> answers = [];
      
      // Skip header row if present
      final startIndex = _hasHeader(rows) ? 1 : 0;
      
      for (int i = startIndex; i < rows.length; i++) {
        final row = rows[i];
        if (row.length < 2) continue; // Need at least question number and answer
        
        // Parse the row
        final questionNumber = _parseQuestionNumber(row[0]);
        final correctAnswer = _parseCorrectAnswer(row[1]);
        final explanation = row.length > 2 ? row[2].toString().trim() : '';
        
        answers.add({
          'questionNumber': questionNumber,
          'correctAnswer': correctAnswer,
          'explanation': explanation,
        });
      }
      
      return answers;
    } catch (e) {
      throw Exception('Failed to parse CSV file: $e');
    }
  }

  /// Map answers from a JSON file
  /// Expected format: [{"questionNumber": 1, "correctAnswer": "A", "explanation": "..."}, ...]
  /// OR: [{"questionNumber": 1, "correctAnswerIndex": 0, "explanation": "..."}, ...]
  Future<List<Map<String, dynamic>>> mapAnswersFromJson(File jsonFile) async {
    try {
      final input = await jsonFile.readAsString();
      final List<dynamic> data = json.decode(input) as List<dynamic>;
      
      final List<Map<String, dynamic>> answers = [];
      
      for (final item in data) {
        if (item is! Map<String, dynamic>) continue;
        
        final questionNumber = _parseQuestionNumber(item['questionNumber'] ?? item['question_number']);
        
        // Support both answer letter (A, B, C) and answer index (0, 1, 2)
        dynamic correctAnswer;
        if (item.containsKey('correctAnswer') || item.containsKey('correct_answer')) {
          correctAnswer = _parseCorrectAnswer(item['correctAnswer'] ?? item['correct_answer']);
        } else if (item.containsKey('correctAnswerIndex') || item.containsKey('correct_answer_index')) {
          correctAnswer = item['correctAnswerIndex'] ?? item['correct_answer_index'];
        }
        
        final explanation = (item['explanation'] ?? '').toString().trim();
        
        answers.add({
          'questionNumber': questionNumber,
          'correctAnswer': correctAnswer,
          'explanation': explanation,
        });
      }
      
      return answers;
    } catch (e) {
      throw Exception('Failed to parse JSON file: $e');
    }
  }

  /// Map answers from a simple TXT file
  /// Expected format (one per line):
  /// 1. A - Explanation text
  /// OR: 1|A|Explanation text
  /// OR: 1,A,Explanation text
  Future<List<Map<String, dynamic>>> mapAnswersFromTxt(File txtFile) async {
    try {
      final lines = await txtFile.readAsLines();
      final List<Map<String, dynamic>> answers = [];
      
      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        
        // Try different separators
        List<String> parts;
        if (line.contains('|')) {
          parts = line.split('|');
        } else if (line.contains(',')) {
          parts = line.split(',');
        } else if (line.contains('-')) {
          parts = line.split('-');
        } else {
          // Try to parse with regex
          final match = RegExp(r'^(\d+)\s*[\.\:]\s*([A-Ea-e])\s*(.*)$').firstMatch(line);
          if (match != null) {
            parts = [match.group(1)!, match.group(2)!, match.group(3) ?? ''];
          } else {
            continue;
          }
        }
        
        if (parts.length < 2) continue;
        
        final questionNumber = _parseQuestionNumber(parts[0]);
        final correctAnswer = _parseCorrectAnswer(parts[1]);
        final explanation = parts.length > 2 ? parts[2].trim() : '';
        
        answers.add({
          'questionNumber': questionNumber,
          'correctAnswer': correctAnswer,
          'explanation': explanation,
        });
      }
      
      return answers;
    } catch (e) {
      throw Exception('Failed to parse TXT file: $e');
    }
  }

  /// Merge parsed questions with answer data
  /// Returns complete QuestionModel data
  List<Map<String, dynamic>> mergeQuestionsWithAnswers({
    required List<Map<String, dynamic>> questions,
    required List<Map<String, dynamic>> answers,
  }) {
    final List<Map<String, dynamic>> completeQuestions = [];
    
    for (final question in questions) {
      final sourceOrder = question['sourceOrder'] as int?;
      if (sourceOrder == null) continue;
      
      // Find matching answer by question number
      final answer = answers.firstWhere(
        (a) => a['questionNumber'] == sourceOrder,
        orElse: () => {},
      );
      
      if (answer.isEmpty) {
        print('Warning: No answer found for question $sourceOrder');
        continue;
      }
      
      // Convert answer letter to index if needed
      final correctAnswer = answer['correctAnswer'];
      int correctAnswerIndex;
      
      if (correctAnswer is int) {
        correctAnswerIndex = correctAnswer;
      } else if (correctAnswer is String) {
        correctAnswerIndex = _letterToIndex(correctAnswer);
      } else {
        print('Warning: Invalid answer format for question $sourceOrder');
        continue;
      }
      
      // Validate index is within options range
      final options = question['options'] as List<String>;
      if (correctAnswerIndex < 0 || correctAnswerIndex >= options.length) {
        print('Warning: Answer index out of range for question $sourceOrder');
        continue;
      }
      
      // Merge the data
      completeQuestions.add({
        ...question,
        'correctAnswerIndex': correctAnswerIndex,
        'explanation': answer['explanation'] ?? 'No explanation provided.',
      });
    }
    
    return completeQuestions;
  }

  /// Helper: Check if CSV has a header row
  bool _hasHeader(List<List<dynamic>> rows) {
    if (rows.isEmpty) return false;
    final firstRow = rows[0];
    if (firstRow.isEmpty) return false;
    
    // Check if first cell looks like a header (contains text, not a number)
    final firstCell = firstRow[0].toString().toLowerCase();
    return firstCell.contains('question') || 
           firstCell.contains('number') || 
           firstCell.contains('id');
  }

  /// Helper: Parse question number from various formats
  int _parseQuestionNumber(dynamic value) {
    if (value is int) return value;
    if (value is String) {
      // Remove any non-digit characters and parse
      final cleaned = value.replaceAll(RegExp(r'[^\d]'), '');
      return int.tryParse(cleaned) ?? 0;
    }
    return 0;
  }

  /// Helper: Parse correct answer (can be letter or index)
  dynamic _parseCorrectAnswer(dynamic value) {
    if (value is int) return value;
    if (value is String) {
      final cleaned = value.trim().toUpperCase();
      // Check if it's a letter (A-E)
      if (RegExp(r'^[A-E]$').hasMatch(cleaned)) {
        return cleaned;
      }
      // Try to parse as number
      return int.tryParse(cleaned) ?? cleaned;
    }
    return value;
  }

  /// Helper: Convert answer letter (A-E) to index (0-4)
  int _letterToIndex(String letter) {
    final upper = letter.toUpperCase();
    switch (upper) {
      case 'A': return 0;
      case 'B': return 1;
      case 'C': return 2;
      case 'D': return 3;
      case 'E': return 4;
      default: return 0;
    }
  }
}
