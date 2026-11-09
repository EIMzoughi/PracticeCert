import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../models/question_bank.dart';

/// Loads the bundled SAA-C03 question bank.
class QuestionBankLoader {
  static const String assetPath = 'saa_c03_questions.json';

  final AssetBundle _bundle;

  QuestionBankLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  Future<QuestionBank> load() async {
    final jsonString = await _bundle.loadString(assetPath);
    return parse(jsonString);
  }

  /// Parses the raw file contents. Kept separate so tests can call it
  /// without an asset bundle.
  static QuestionBank parse(String jsonString) {
    final decoded = json.decode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
          'Question bank must be a JSON object with a "questions" array');
    }
    return QuestionBank.fromJson(decoded);
  }
}
