import 'dart:async';

import 'package:firebase_ai/firebase_ai.dart';

abstract class AiService {
  Future<String> ask(String prompt);
}

class AiException implements Exception {
  AiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class RateLimitException extends AiException {
  RateLimitException() : super('Too many requests. Wait and try again.');
}

class FirebaseAiService implements AiService {
  final _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-3.5-flash-lite',
  );

  @override
  Future<String> ask(String prompt) async {
    try {
      final response = await _model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 20));
      final text = response.text?.trim() ?? '';
      if (text.isEmpty) throw AiException('No answer returned.');
      return text;
    } on TimeoutException {
      throw AiException('Timed out. Please try again.');
    } on QuotaExceeded {
      throw RateLimitException();
    } on FirebaseAIException catch (e) {
      throw AiException(e.message);
    }
  }
}
