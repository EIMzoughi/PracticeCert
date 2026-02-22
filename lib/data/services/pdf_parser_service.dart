import 'dart:io';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../models/question_model.dart';
import 'package:uuid/uuid.dart';

/// Service for parsing questions from PDF files
/// Extracts text and structures it into QuestionModel objects
class PdfParserService {
  final _uuid = const Uuid();

  /// Parse questions from a PDF file
  /// Returns a list of partially complete QuestionModel objects
  /// (answers and explanations need to be mapped separately)
  Future<List<Map<String, dynamic>>> parseQuestionsFromPdf({
    required File pdfFile,
    required String certificationType,
  }) async {
    try {
      // Load the PDF document
      final PdfDocument document = PdfDocument(inputBytes: await pdfFile.readAsBytes());
      
      // Extract text from all pages
      String fullText = '';
      final PdfTextExtractor extractor = PdfTextExtractor(document);
      
      for (int i = 0; i < document.pages.count; i++) {
        fullText += extractor.extractText(startPageIndex: i, endPageIndex: i);
        fullText += '\n'; // Add page separator
      }
      
      document.dispose();
      
      // Parse the extracted text into questions
      return _parseTextIntoQuestions(fullText, certificationType);
    } catch (e) {
      throw Exception('Failed to parse PDF: $e');
    }
  }

  /// Parse extracted text into structured question data
  List<Map<String, dynamic>> _parseTextIntoQuestions(
    String text,
    String certificationType,
  ) {
    final List<Map<String, dynamic>> questions = [];
    
    // Split text into potential question blocks
    // This regex looks for question numbers like "1.", "Question 1:", etc.
    final questionPattern = RegExp(
      r'(?:^|\n)\s*(?:Question\s+)?(\d+)[\.\:\)]\s*(.+?)(?=(?:\n\s*(?:Question\s+)?\d+[\.\:\)])|$)',
      multiLine: true,
      dotAll: true,
    );
    
    final matches = questionPattern.allMatches(text);
    
    for (final match in matches) {
      final questionNumber = int.tryParse(match.group(1) ?? '0') ?? 0;
      final questionBlock = match.group(2) ?? '';
      
      if (questionBlock.trim().isEmpty) continue;
      
      // Parse the question block into question text and options
      final parsedQuestion = _parseQuestionBlock(questionBlock, questionNumber);
      
      if (parsedQuestion != null) {
        parsedQuestion['id'] = _uuid.v4();
        parsedQuestion['certificationType'] = certificationType;
        parsedQuestion['sourceOrder'] = questionNumber;
        questions.add(parsedQuestion);
      }
    }
    
    return questions;
  }

  /// Parse a single question block into question text and options
  Map<String, dynamic>? _parseQuestionBlock(String block, int questionNumber) {
    try {
      // Extract options (A, B, C, D, E)
      final optionPattern = RegExp(
        r'^\s*([A-Ea-e])[\.\:\)]\s*(.+?)(?=\n\s*[A-Ea-e][\.\:\)]|\n\n|$)',
        multiLine: true,
        dotAll: true,
      );
      
      final optionMatches = optionPattern.allMatches(block).toList();
      
      if (optionMatches.isEmpty) {
        // No options found, might not be a valid question
        return null;
      }
      
      // Extract question text (everything before the first option)
      final firstOptionIndex = optionMatches.first.start;
      final questionText = block.substring(0, firstOptionIndex).trim();
      
      // Extract all options
      final List<String> options = [];
      for (final match in optionMatches) {
        final optionText = match.group(2)?.trim() ?? '';
        if (optionText.isNotEmpty) {
          options.add(optionText);
        }
      }
      
      // Validate we have at least 2 options
      if (options.length < 2 || questionText.isEmpty) {
        return null;
      }
      
      return {
        'questionText': questionText,
        'options': options,
        'sourceOrder': questionNumber,
        // Note: correctAnswerIndex and explanation will be added later
        // when mapping with the answer file
      };
    } catch (e) {
      print('Error parsing question block: $e');
      return null;
    }
  }

  /// Alternative parsing method for simpler formats
  /// Use this if the PDF has a very simple structure
  List<Map<String, dynamic>> parseSimpleFormat({
    required String text,
    required String certificationType,
  }) {
    final questions = <Map<String, dynamic>>[];
    final lines = text.split('\n');
    
    String? currentQuestion;
    List<String> currentOptions = [];
    int questionNumber = 0;
    
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      
      // Check if it's a question (starts with number)
      if (RegExp(r'^\d+[\.\:]').hasMatch(trimmed)) {
        // Save previous question if exists
        if (currentQuestion != null && currentOptions.isNotEmpty) {
          questionNumber++;
          questions.add({
            'id': _uuid.v4(),
            'questionText': currentQuestion,
            'options': List<String>.from(currentOptions),
            'certificationType': certificationType,
            'sourceOrder': questionNumber,
          });
        }
        
        // Start new question
        currentQuestion = trimmed.replaceFirst(RegExp(r'^\d+[\.\:]\s*'), '');
        currentOptions = [];
      }
      // Check if it's an option (starts with A-E)
      else if (RegExp(r'^[A-Ea-e][\.\:\)]').hasMatch(trimmed)) {
        final optionText = trimmed.replaceFirst(RegExp(r'^[A-Ea-e][\.\:\)]\s*'), '');
        currentOptions.add(optionText);
      }
      // Otherwise, append to current question
      else if (currentQuestion != null) {
        currentQuestion += ' $trimmed';
      }
    }
    
    // Don't forget the last question
    if (currentQuestion != null && currentOptions.isNotEmpty) {
      questionNumber++;
      questions.add({
        'id': _uuid.v4(),
        'questionText': currentQuestion,
        'options': List<String>.from(currentOptions),
        'certificationType': certificationType,
        'sourceOrder': questionNumber,
      });
    }
    
    return questions;
  }
}
