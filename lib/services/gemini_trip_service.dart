import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/app_user.dart';

class GeminiTripService {
  static const _apiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
  
  static Future<Map<String, dynamic>> generateTrip({
    required String origin,
    required String destination,
    required String startDate,
    required String endDate,
    required int travelers,
    required String budget,
    required String pace,
    required List<String> dietary,
    required List<String> interests,
    required AppUser? userProfile,
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception('Gemini API key is missing. Please provide it via --dart-define=GEMINI_API_KEY=YOUR_KEY');
    }

    final model = GenerativeModel(
      model: 'gemini-3-flash-preview',
      apiKey: _apiKey,
      generationConfig: GenerationConfig(
        temperature: 0.7,
        responseMimeType: 'application/json',
      ),
    );

    final prompt = '''
You are a professional travel planner. Generate structured trip planning data for the following request.
Respond ONLY with raw JSON matching the schema below. Do not use Markdown formatting or include any conversational text.

Trip Inputs:
- Origin: $origin
- Destination: $destination
- Travel Dates: $startDate to $endDate
- Number of Travelers: $travelers
- Budget Level: $budget
- Travel Pace: $pace
- Dietary Preferences: ${dietary.join(', ')}
- Travel Interests: ${interests.join(', ')}

Traveler Profile Details:
- Nationality: ${userProfile?.nationality ?? 'Unknown'}
- Additional Dietary Needs: ${userProfile?.dietaryPreference ?? 'None specified'}

Important Requirements:
- Use traveler nationality to suggest visa/passport/document needs.
- Use dietary preference when suggesting food and restaurants.
- Use budget level when suggesting transport and activities.
- Use destination weather/typical climate assumptions if live weather is unavailable.

Expected JSON schema:
{
  "tripSummary": {
    "title": "string",
    "destination": "string",
    "durationDays": number,
    "travelers": number,
    "budgetLevel": "string",
    "overview": "string"
  },
  "dailyItinerary": [
    {
      "day": number,
      "date": "YYYY-MM-DD",
      "theme": "string",
      "activities": [
        {
          "time": "morning | afternoon | evening",
          "name": "string",
          "location": "string",
          "description": "string",
          "estimatedCost": "string",
          "transportSuggestion": "string"
        }
      ]
    }
  ],
  "suggestedTransport": [
    {
      "type": "string",
      "route": "string",
      "reason": "string",
      "estimatedCost": "string"
    }
  ],
  "requiredDocuments": [
    {
      "name": "string",
      "required": true,
      "reason": "string"
    }
  ],
  "packingList": [
    {
      "category": "string",
      "items": ["string"]
    }
  ],
  "budgetTips": ["string"],
  "safetyTips": ["string"],
  "dietaryNotes": ["string"],
  "assumptions": ["string"]
}
''';

    try {
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);
      
      var responseText = response.text ?? '';
      
      // Clean up potential markdown formatting just in case
      responseText = responseText.trim();
      if (responseText.startsWith('```json')) {
        responseText = responseText.substring(7);
      } else if (responseText.startsWith('```')) {
        responseText = responseText.substring(3);
      }
      if (responseText.endsWith('```')) {
        responseText = responseText.substring(0, responseText.length - 3);
      }
      
      final parsedJson = jsonDecode(responseText);
      return parsedJson as Map<String, dynamic>;
      
    } catch (e) {
      debugPrint('[GeminiTripService] Error generating trip: $e');
      throw Exception('Failed to generate trip plan: $e');
    }
  }
}
