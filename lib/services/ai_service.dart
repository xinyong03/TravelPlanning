import 'package:google_generative_ai/google_generative_ai.dart';
import '../config.dart';

class AIService {
  static final GenerativeModel _model = GenerativeModel(
    model: 'gemini-2.5-flash',
    apiKey: AppConfig.geminiApiKey,
  );

  static Future<String?> generateTripItinerary({
    required String destination,
    required String startDate,
    required String endDate,
    required String budget,
    required String travelStyle,
    required String travelers,
    required String duration,
    String? accommodation,
    List<String>? selectedAttractions,
  }) async {
    String attractionsPrompt = '';
    if (selectedAttractions != null && selectedAttractions.isNotEmpty) {
      attractionsPrompt = '\n\nMUST INCLUDE THESE ATTRACTIONS:\n${selectedAttractions.map((a) => '- $a').join('\n')}\nPlease ensure these specific places are prominently featured in the daily itinerary.';
    }

    final prompt = '''
You are an expert travel planner. Create a detailed trip itinerary for the following:
Destination: $destination
Dates: $startDate to $endDate
Duration: $duration
Budget Level: $budget
Travelers: $travelers
Travel Style: $travelStyle
Accommodation Preference: ${accommodation ?? 'Any'}
$attractionsPrompt

Please format the output STRICTLY as a JSON object. Do not include any markdown formatting like ```json.
IMPORTANT: For `trip_details` (duration, budget, travelers, pace), you MUST use the EXACT strings provided above without adding any extra words or explanation.
The JSON should have this exact structure:
{
  "trip_details": {
    "duration": "$duration",
    "budget": "$budget",
    "travelers": "$travelers",
    "pace": "$travelStyle",
    "budget_breakdown": {
      "total_budget": "RM 2,500",
      "estimated_balance": "RM 100",
      "categories": {
        "Accommodation": {"amount": "RM 800", "percentage": 32},
        "Food & Dining": {"amount": "RM 600", "percentage": 24},
        "Transport": {"amount": "RM 400", "percentage": 16},
        "Attractions & Activities": {"amount": "RM 400", "percentage": 16},
        "Shopping": {"amount": "RM 150", "percentage": 6},
        "Others": {"amount": "RM 50", "percentage": 2}
      },
      "daily_breakdown": {
        "Day 1": {
          "total": "RM 400",
          "details": [
            {"category": "Food & Dining", "amount": "RM 150"},
            {"category": "Attractions", "amount": "RM 200"},
            {"category": "Transport", "amount": "RM 50"}
          ]
        },
        "Day 2": {
          "total": "RM 500",
          "details": [
            {"category": "Food & Dining", "amount": "RM 200"},
            {"category": "Shopping", "amount": "RM 300"}
          ]
        }
      }
    },
    "accommodation_suggestions": [
      {
        "name": "The Sun Hotel & Spa",
        "type": "Boutique Hotel",
        "price_per_night": "RM 250",
        "rating": 4.5,
        "description": "A beautiful boutique hotel located near the city center.",
        "image_url": "https://picsum.photos/seed/hotel1/300/300"
      },
      {
        "name": "City View Hostel",
        "type": "Hostel",
        "price_per_night": "RM 80",
        "rating": 4.2,
        "description": "Budget-friendly hostel with great city views and social atmosphere.",
        "image_url": "https://picsum.photos/seed/hotel2/300/300"
      }
    ]
  },
  "itinerary": [
    {
      "day": "Day 1",
      "date": "20 Jun",
      "title": "Arrival",
      "activities": [
        {"time": "14:00", "title": "Hotel Check-in", "desc": "Arrive at the hotel, check in, and drop off your luggage.", "icon": "hotel", "color": "blue", "is_attraction": false},
        {"time": "14:00", "title": "N Seoul Tower", "desc": "Iconic tower with panoramic views.", "icon": "location_on", "color": "blue", "is_attraction": true, "rating": 4.7, "location": "N Seoul Tower, Seoul"}
      ]
    }
  ]
}
For times, use a specific hour and minute (e.g. 08:00, 13:30, 19:00).
For activities that are actual tourist attractions/places to visit (not transit, hotels, or regular meals), please set "is_attraction": true, provide an estimated "rating" (e.g., 4.5), and provide a "location" string for Google Maps search. For other activities, set "is_attraction": false.
For icons, use valid Material Icons names like: flight_land, location_on, shopping_bag, account_balance, restaurant, hotel, directions_transit, map, local_cafe.
Do not include specific airport arrival or departure transfers. Just start the trip with "Hotel Check-in" and end with "Hotel Check-out".
''';

    try {
      final content = [Content.text(prompt)];
      final response = await _model.generateContent(
        content,
        generationConfig: GenerationConfig(responseMimeType: 'application/json'),
      );
      return response.text;
    } catch (e) {
      print('Exception during AI generation: $e');
      if (e.toString().contains('exceeded your current quota')) {
        return "AI Error: You exceeded your current quota, please check your plan and billing details. For more information on this error, head to: https://ai.google.dev/gemini-api/docs/rate-limits. To monitor your current usage, head to: https://ai.dev/rate-limit.\n$e";
      }
      return "Failed to generate itinerary. Error: $e";
    }
  }
}
