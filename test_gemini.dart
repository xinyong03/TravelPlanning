import 'package:google_generative_ai/google_generative_ai.dart';
import 'dart:io';

void main() async {
  // Test the key the user just pasted
  final apiKey = Platform.environment['GEMINI_API_KEY'] ?? '';
  
  try {
    print('Testing gemini-2.0-flash with new key...');
    final model1 = GenerativeModel(model: 'gemini-2.0-flash', apiKey: apiKey);
    final response1 = await model1.generateContent([Content.text('Say hello')]);
    print('Response 1: ${response1.text}');
  } on GenerativeAIException catch (e) {
    print('GenerativeAIException: ${e.message}');
  } catch (e) {
    print('Error: $e');
  }
  
  exit(0);
}
