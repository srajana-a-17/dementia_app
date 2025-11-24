import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  final String apiKey;

  GeminiService(this.apiKey);

  Future<String> generateText(String prompt) async {
    // Attempt 1: Try the fast 'gemini-1.5-flash' model using v1beta
    try {
      return await _makeRequest('gemini-2.5-flash', prompt);
    } catch (e) {
      print("Flash model failed ($e). Switching to Pro model...");

      // Attempt 2: Fallback to the stable 'gemini-pro' model
      try {
        return await _makeRequest('gemini-pro', prompt);
      } catch (e2) {
        throw Exception("All AI models failed. Please check API Key permissions. Error: $e2");
      }
    }
  }

  Future<String> _makeRequest(String modelName, String prompt) async {
    // Use v1beta for better compatibility with newer models
    final url =
        "https://generativelanguage.googleapis.com/v1beta/models/$modelName:generateContent?key=$apiKey";

    final body = {
      "contents": [
        {
          "parts": [
            {"text": prompt}
          ]
        }
      ]
    };

    final response = await http.post(
      Uri.parse(url),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data["candidates"] != null &&
          data["candidates"].isNotEmpty &&
          data["candidates"][0]["content"] != null) {
        return data["candidates"][0]["content"]["parts"][0]["text"];
      } else {
        return "I am listening, but I don't know what to say.";
      }
    } else {
      // Throwing specific error to trigger the fallback mechanism
      throw Exception("Error ${response.statusCode}: ${response.body}");
    }
  }
}