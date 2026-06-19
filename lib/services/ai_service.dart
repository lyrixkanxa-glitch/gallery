import 'dart:convert';
import 'dart:io';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;

class AIService {
  // API keys are loaded from build-time environment variables so secrets
  // are not committed into the repository.
  static const String _geminiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String _openaiKey = String.fromEnvironment('OPENAI_API_KEY');
  static const String _replicateToken = String.fromEnvironment('REPLICATE_TOKEN');
  static const String _neroAiKey = String.fromEnvironment('NERO_AI_KEY');

  static Future<String> analyzeWithGemini(File imageFile, String prompt) async {
    try {
      final model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _geminiKey);
      final bytes = await imageFile.readAsBytes();

      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', bytes),
        ])
      ];

      final response = await model.generateContent(content);
      return response.text ?? 'No response from Gemini';
    } catch (e) {
      return 'Gemini Error: $e';
    }
  }

  static Future<String> analyzeWithChatGPT(File imageFile, String prompt) async {
    try {
      final bytes = await imageFile.readAsBytes();
      final base64Image = base64Encode(bytes);

      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_openaiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o',
          'messages': [
            {
              'role': 'user',
              'content': [
                {'type': 'text', 'text': prompt},
                {
                  'type': 'image_url',
                  'image_url': {'url': 'data:image/jpeg;base64,$base64Image'}
                },
              ],
            }
          ],
          'max_tokens': 600,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final content = data['choices'][0]['message']['content'];
        return content is String ? content : content.toString();
      } else {
        return 'ChatGPT Error: ${response.body}';
      }
    } catch (e) {
      return 'ChatGPT Error: $e';
    }
  }

  static Future<String> enhanceImageWithGemini(File imageFile) async {
    const prompt =
        'You are a professional photo editor. Analyze this image and give high-quality enhancement instructions for lighting, sharpness, color balance, skin tones, background cleanup, and detail preservation. Keep the advice practical and realistic for a mobile photo editor.';

    return analyzeWithGemini(imageFile, prompt);
  }

  static Future<String> chatWithChatGPT(
    String prompt, {
    File? imageFile,
  }) async {
    try {
      final List<dynamic> content = [
        {
          'type': 'text',
          'text': prompt,
        },
      ];

      if (imageFile != null) {
        final bytes = await imageFile.readAsBytes();
        final base64Image = base64Encode(bytes);
        content.add(
          {
            'type': 'image_url',
            'image_url': {
              'url': 'data:image/jpeg;base64,$base64Image',
            },
          },
        );
      }

      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_openaiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are a helpful AI assistant inside a gallery app. Answer clearly and concisely.'
            },
            {
              'role': 'user',
              'content': content,
            },
          ],
          'max_tokens': 400,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final contentData = data['choices'][0]['message']['content'];
        return contentData is String ? contentData : contentData.toString();
      } else {
        return 'ChatGPT Error: ${response.body}';
      }
    } catch (e) {
      return 'ChatGPT Error: $e';
    }
  }

  static Future<String> enhanceImageWithChatGPT(File imageFile) async {
    const prompt =
        'You are a professional photo editor. Analyze this image and give high-quality enhancement instructions for lighting, sharpness, color balance, skin tones, background cleanup, and detail preservation. Keep the advice practical and realistic for a mobile photo editor.';

    return analyzeWithChatGPT(imageFile, prompt);
  }
}
