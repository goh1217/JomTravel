import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/app_user.dart';
import '../models/attraction_candidate.dart';

class GeminiTripService {
  static String get _apiKey => dotenv.env['GEMINI_API_KEY'] ?? '';

  static GenerativeModel _buildModel(String modelName) => GenerativeModel(
    model: modelName,
    apiKey: _apiKey,
    generationConfig: GenerationConfig(
      temperature: 0.7,
      responseMimeType: 'application/json',
    ),
  );

  static Future<GenerateContentResponse> _generateWithFallback(
    String prompt,
  ) async {
    final List<String> models = [
      'gemini-2.5-flash',
      'gemini-2.0-flash',
      'gemini-2.0-flash-lite',
      'gemini-1.5-flash',
    ];
    dynamic lastError;

    for (final modelName in models) {
      try {
        debugPrint(
          '[GeminiTripService] Attempting generation with $modelName...',
        );
        final model = _buildModel(modelName);
        final response = await model.generateContent([Content.text(prompt)]);
        return response;
      } catch (e) {
        lastError = e;
        final errStr = e.toString();
        debugPrint('[GeminiTripService] Error with $modelName: $errStr');
        // If API key is missing or invalid, don't keep trying other models
        if (errStr.contains('API key') ||
            errStr.contains('API_KEY_INVALID') ||
            errStr.contains('INVALID_ARGUMENT')) {
          break;
        }
      }
    }

    final errStr = lastError.toString();
    if (errStr.contains('Quota exceeded') ||
        errStr.contains('limit') ||
        errStr.contains('RESOURCE_EXHAUSTED') ||
        errStr.contains('quota')) {
      final match = RegExp(r'[Pp]lease retry in ([\d\.]+)s').firstMatch(errStr);
      if (match != null) {
        final seconds = double.tryParse(match.group(1) ?? '')?.ceil() ?? 25;
        throw Exception(
          'AI service is busy (Quota Exceeded). Please wait $seconds seconds and try again.',
        );
      }
      throw Exception(
        'Gemini API quota exceeded. Please check your plan/billing or try again in a minute.',
      );
    }
    throw Exception(lastError);
  }

  // ── 1. Suggest attractions (pre-selection step) ─────────────────────────────

  /// Returns a flat list of suggested attractions for the destination.
  /// This is a lightweight first call — no full itinerary is generated yet.
  static Future<Map<String, dynamic>> suggestAttractions({
    required String destination,
    required String startDate,
    required String endDate,
    required int travelers,
    required String budget,
    required List<String> interests,
    required List<String> dietary,
    required String accommodation,
    required AppUser? userProfile,
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception(
        'Gemini API key is missing. Ensure GEMINI_API_KEY is set in .env',
      );
    }

    final prompt =
        '''
You are a professional travel planner for Malaysia.
Generate a curated list of recommended attractions for the trip below.
Respond ONLY with raw JSON. No markdown, no extra text.

Trip Details:
- Destination: $destination
- Travel Dates: $startDate to $endDate
- Travelers: $travelers
- Budget Level: $budget
- Interests: ${interests.join(', ')}
- Dietary Preferences: ${dietary.join(', ')}
- Accommodation: ${accommodation.isEmpty ? 'not specified' : accommodation}
- Traveler Nationality: ${userProfile?.nationality ?? 'Unknown'}

Instructions:
- Suggest 8–14 attractions relevant to the interests and destination.
- Include a mix of sightseeing, food, culture, nature, and shopping depending on interests.
- For each attraction, provide an estimated entry fee (MYR per person, 0 if free).
- Estimate the typical visit duration.
- Estimate a reasonable transport cost per trip between places based on budget level.
- Do NOT organize into days yet — just list the attractions.

Expected JSON schema:
{
  "attractions": [
    {
      "name": "string",
      "location": "string (area or address)",
      "estimatedCost": number (MYR per pax, 0 if free),
      "duration": "string (e.g. '1h', '2h', 'Half Day')",
      "description": "string (1–2 sentences)",
      "category": "string (sightseeing | food | culture | nature | shopping | relaxation)",
      "activityType": "string (outdoor | indoor | mixed) — outdoor for parks/beaches/hikes, indoor for malls/museums/restaurants, mixed when both"
    }
  ],
  "estimatedTransportCostPerTrip": number (MYR, average cost per ride/trip),
  "transportNote": "string (brief note on recommended transport for this destination)"
}
''';

    try {
      final response = await _generateWithFallback(prompt);
      var text = (response.text ?? '').trim();
      text = _stripMarkdown(text);
      return jsonDecode(text) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[GeminiTripService] suggestAttractions error: $e');
      throw Exception(
        'Failed to suggest attractions: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ── 2. Generate full itinerary from approved attraction list ────────────────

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
    // New fields
    required String endpoint,
    required String accommodation,
    required String arrivalTime, // "HH:mm" or ""
    required String departureTime, // "HH:mm" or ""
    required double? totalBudget,
    required List<AttractionCandidate> approvedAttractions,
  }) async {
    if (_apiKey.isEmpty) {
      throw Exception(
        'Gemini API key is missing. Ensure GEMINI_API_KEY is set in .env',
      );
    }

    final attractionList = approvedAttractions.map((a) {
      var line =
          '- ${a.name} (${a.location}) | Duration: ${a.duration} | Cost: MYR ${a.estimatedCost.toStringAsFixed(0)}/pax | Category: ${a.category}';
      if (a.isDining) {
        final type =
            (a.businessType ?? '').isNotEmpty ? a.businessType : 'Dining';
        line += ' | DINING ($type)';
        final hours = (a.operatingHours ?? '').replaceAll('\n', '; ').trim();
        if (hours.isNotEmpty) line += ' | Hours: $hours';
      }
      return line;
    }).join('\n');

    final endPointFinal = endpoint.isEmpty ? destination : endpoint;
    final budgetLine = totalBudget != null
        ? 'Total trip budget: MYR ${totalBudget.toStringAsFixed(0)} for ALL expenses (transport + meals + entry fees). Track running spend per day.'
        : 'Budget level: $budget (use as a general guide for cost estimates)';

    final arrivalLine = arrivalTime.isEmpty
        ? 'Arrival time on Day 1: not specified — start from morning.'
        : 'Arrival time on Day 1: $arrivalTime — do NOT schedule any activity before this time on Day 1.';

    final departureLine = departureTime.isEmpty
        ? 'Departure time on last day: not specified — plan until evening.'
        : 'Departure time on last day: $departureTime — ensure the traveler can reach the End Point by this time.';

    final accommodationLine = accommodation.isEmpty
        ? 'Accommodation: not specified — no need to include return-to-hotel steps.'
        : 'Accommodation: $accommodation — each non-last day ends with the traveler returning here. Each day (except Day 1) begins with transit from this address to the first attraction.';

    final prompt =
        '''
You are a professional travel planner. Organize the approved attractions below into an optimized daily itinerary.
Respond ONLY with raw JSON matching the schema. No markdown, no extra text.

=== TRIP PARAMETERS ===
- Starting Point (Day 1 origin): $origin
  → This is where the traveler physically begins Day 1. It may be an airport, bus station, or hotel.
  → The very first activity on Day 1 must be transit FROM here to the first attraction.
- End Point (final destination after trip): $endPointFinal
  → The LAST activity on the final day must be travel TO this point.
  → Include estimated transport cost for this leg.
- $accommodationLine
- $arrivalLine
- $departureLine
- $budgetLine
- Destination: $destination
- Travel Dates: $startDate to $endDate
- Travelers: $travelers pax
- Travel Pace: $pace (relaxed = 1–2 stops/day, balanced = 3–4, packed = 5+)
- Dietary: ${dietary.join(', ')}
- Interests: ${interests.join(', ')}
- Traveler Nationality: ${userProfile?.nationality ?? 'Unknown'}

=== APPROVED ATTRACTIONS (use ONLY these — do not add new sightseeing stops) ===
$attractionList

=== INSTRUCTIONS ===
1. You MUST schedule and include EVERY SINGLE approved attraction listed under the "APPROVED ATTRACTIONS" section in the dailyItinerary. Do not skip or leave out any approved attraction for any reason, even if it exceeds the travel pace or is farther away. Every single attraction in that list MUST appear.
2. Distribute the approved attractions across the available days respecting the travel pace.
3. Sequence each day geographically — cluster nearby attractions to minimize transit.
4. Sequence and time activities logically based on their typical opening hours (e.g., schedule outdoor parks and museums in morning/afternoon, night markets and evening shows in evening, avoid scheduling places when they are likely closed).
5. Some approved attractions are marked "DINING" (restaurants, cafés, dessert/snack spots). Schedule each DINING spot as an EATING stop, not a sightseeing stop:
   - A full restaurant → use it as a meal (breakfast, lunch, or dinner); set its time and category to that meal. Do NOT also invent a separate generic meal for that same slot.
   - A café / dessert / snack spot → use it as a coffee/dessert/snack break (e.g. mid-afternoon or after dinner), NOT a main meal.
   - ONLY schedule a DINING spot during the hours it is open (its "Hours" field). Let its opening hours decide which meal it suits (e.g. an evening-only place → dinner). If it is closed on a chosen day, move it to a day/meal that fits its hours.
   You MAY still add extra meal stops at other local eateries to cover any meals not already filled by a DINING spot.
6. Respect arrivalTime on Day 1 and departureTime on the last day.
7. If accommodation is specified, the last listed activity of each non-final day = "Return to [accommodation]".
8. Day 1 first activity MUST be transit from the Starting Point ($origin) directly to the first visiting place/attraction. Do NOT transit to the accommodation first on Day 1 morning (travelers do not check in first).
9. Final day last activity = transit to End Point.
10. If totalBudget is set, include a budgetSummary with per-category breakdown.

Expected JSON schema:
{
  "tripSummary": {
    "title": "string",
    "destination": "string",
    "durationDays": number,
    "travelers": number,
    "budgetLevel": "string",
    "overview": "string",
    "accommodationAnchor": "string (accommodation address or empty)",
    "estimatedTotalCost": "string (e.g. MYR 800–1200)"
  },
  "dailyItinerary": [
    {
      "day": number,
      "date": "YYYY-MM-DD",
      "theme": "string",
      "runningBudgetUsed": "string (cumulative MYR spent so far including this day)",
      "activities": [
        {
          "time": "morning | afternoon | evening",
          "name": "string",
          "location": "string",
          "description": "string",
          "estimatedCost": "string (e.g. MYR 15–30 per pax)",
          "transportSuggestion": "string",
          "category": "string",
          "activityType": "string (outdoor | indoor | mixed)"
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
  "budgetSummary": {
    "totalBudget": number or null,
    "estimatedSpend": "string",
    "breakdown": {
      "transport": "string",
      "meals": "string",
      "activities": "string"
    }
  },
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
      final response = await _generateWithFallback(prompt);
      var text = (response.text ?? '').trim();
      text = _stripMarkdown(text);
      return jsonDecode(text) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[GeminiTripService] generateTrip error: $e');
      throw Exception(
        'Failed to generate trip plan: ${e.toString().replaceAll('Exception: ', '')}',
      );
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  static String _stripMarkdown(String text) {
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }
    return text.trim();
  }
}
