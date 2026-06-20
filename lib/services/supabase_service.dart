import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Central service class for all Supabase database operations.
class SupabaseService {
  static final _client = Supabase.instance.client;

  // ─────────────────────────────────────────────
  // TRIPS
  // ─────────────────────────────────────────────

  /// Save a new trip to the database.
  /// Returns the inserted trip row (including the generated `id`).
  static Future<Map<String, dynamic>?> saveTrip({
    required String title,
    required String destination,
    required String? startDate,
    required String? endDate,
    required String imageUrl,
    required String? aiItinerary,
    String? travelerType,
    String? travelPace,
    String? transportation,
    String? accommodation,
    List<String>? interests,
    String? specialRequirements,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      final response = await _client
          .from('trips')
          .insert({
            'user_id': userId,
            'title': title,
            'destination': destination,
            'start_date': startDate,
            'end_date': endDate,
            'image_url': imageUrl,
            'ai_itinerary': aiItinerary,
            'interests': interests,
            'special_requirements': specialRequirements,
            'status': 'Upcoming',
          })
          .select()
          .single();

      return response;
    } catch (e) {
      print('SupabaseService.saveTrip error: $e');
      throw e;
    }
  }

  /// Load all trips for the currently logged-in user.
  static Future<List<Map<String, dynamic>>> getTrips() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return [];

      final response = await _client
          .from('trips')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('SupabaseService.getTrips error: $e');
      throw e;
    }
  }

  /// Update the status of a trip (e.g., Upcoming → Completed).
  static Future<void> updateTripStatus(String tripId, String status) async {
    try {
      await _client
          .from('trips')
          .update({'status': status})
          .eq('id', tripId);
    } catch (e) {
      print('SupabaseService.updateTripStatus error: $e');
    }
  }

  /// Update the JSON itinerary of a trip and sync to relational tables.
  static Future<void> updateTripItinerary(String tripId, String aiItinerary) async {
    try {
      await _client
          .from('trips')
          .update({'ai_itinerary': aiItinerary})
          .eq('id', tripId);
      
      // Also sync it to relational tables
      await syncItineraryToRelational(tripId, aiItinerary);
    } catch (e) {
      print('SupabaseService.updateTripItinerary error: $e');
    }
  }

  /// Parses the JSON itinerary and inserts it into `trip_itinerary_days` and `trip_activities`
  static Future<void> syncItineraryToRelational(String tripId, String aiItinerary) async {
    try {
      // First, delete any existing days/activities for this trip to avoid duplicates
      await _client.from('trip_itinerary_days').delete().eq('trip_id', tripId);

      String cleanJson = aiItinerary.trim();
      if (cleanJson.startsWith('```')) {
        cleanJson = cleanJson.replaceAll(RegExp(r'^```(json)?\n?', multiLine: true), '');
        cleanJson = cleanJson.replaceAll(RegExp(r'\n?```$'), '');
      }
      
      dynamic parsed = jsonDecode(cleanJson);
      if (parsed is List && parsed.isNotEmpty && parsed.first is Map && parsed.first.containsKey('itinerary')) {
        parsed = parsed.first;
      }
      
      List<dynamic> itineraryDays = [];
      if (parsed is Map && parsed.containsKey('itinerary') && parsed['itinerary'] is List) {
        itineraryDays = parsed['itinerary'];
      } else if (parsed is List) {
        itineraryDays = parsed;
      }

      int dayNumber = 1;
      for (var day in itineraryDays) {
        if (day is! Map) continue;
        
        // Insert day
        final dayResponse = await _client.from('trip_itinerary_days').insert({
          'trip_id': tripId,
          'day_number': dayNumber,
          // 'date': We could parse a date here if available, or leave it null
          'title': day['title'] ?? 'Day $dayNumber',
        }).select().single();

        String dayId = dayResponse['id'];

        // Insert activities
        if (day['activities'] is List) {
          for (var activity in day['activities']) {
            if (activity is! Map) continue;
            
            await _client.from('trip_activities').insert({
              'day_id': dayId,
              'time_of_day': activity['time']?.toString() ?? '',
              'description': activity['title']?.toString() ?? 'Activity',
              'location': (activity['location'] != null && activity['location'].toString().trim().isNotEmpty) 
                  ? activity['location'].toString() 
                  : (activity['is_attraction'] == true ? activity['title']?.toString() ?? '' : ''),
              'notes': activity['desc']?.toString() ?? '',
            });
          }
        }
        dayNumber++;
      }
    } catch (e) {
      print('SupabaseService.syncItineraryToRelational error: $e');
    }
  }

  /// Load a structured itinerary from relational tables
  static Future<List<Map<String, dynamic>>> getTripItinerary(String tripId) async {
    try {
      final days = await _client
          .from('trip_itinerary_days')
          .select('*, trip_activities(*)')
          .eq('trip_id', tripId)
          .order('day_number', ascending: true);
          
      return List<Map<String, dynamic>>.from(days);
    } catch (e) {
      print('SupabaseService.getTripItinerary error: $e');
      return [];
    }
  }

  /// Update a single activity directly in the relational table
  static Future<void> updateActivity(String activityId, Map<String, dynamic> updates) async {
    try {
      await _client.from('trip_activities').update(updates).eq('id', activityId);
    } catch (e) {
      print('SupabaseService.updateActivity error: $e');
    }
  }

  /// Add a new activity to a day
  static Future<Map<String, dynamic>?> addActivity(Map<String, dynamic> data) async {
    try {
      final response = await _client.from('trip_activities').insert(data).select().single();
      return response;
    } catch (e) {
      print('SupabaseService.addActivity error: $e');
      return null;
    }
  }

  /// Delete multiple activities
  static Future<bool> deleteActivities(List<String> activityIds) async {
    try {
      await _client.from('trip_activities').delete().inFilter('id', activityIds);
      return true;
    } catch (e) {
      print('SupabaseService.deleteActivities error: $e');
      return false;
    }
  }

  /// Delete a trip by ID.
  static Future<bool> deleteTrip(String tripId) async {
    try {
      await _client.from('trips').delete().eq('id', tripId);
      return true;
    } catch (e) {
      print('SupabaseService.deleteTrip error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // EXPENSES
  // ─────────────────────────────────────────────

  /// Save a new expense to the database.
  static Future<bool> saveExpense({
    required String tripId,
    required String title,
    required String category,
    required double amount,
    required String paymentMethod,
    required DateTime expenseDate,
    String? notes,
    String? receiptUrl,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not logged in');

      await _client.from('expenses').insert({
        'trip_id': tripId,
        'user_id': userId,
        'title': title,
        'category': category,
        'amount': amount,
        'payment_method': paymentMethod,
        'expense_date': expenseDate.toIso8601String(),
        'notes': notes,
        'receipt_url': receiptUrl,
      });

      return true;
    } catch (e) {
      print('SupabaseService.saveExpense error: $e');
      return false;
    }
  }

  /// Load all expenses for a specific trip.
  static Future<List<Map<String, dynamic>>> getExpenses(String tripId) async {
    try {
      final response = await _client
          .from('expenses')
          .select()
          .eq('trip_id', tripId)
          .order('expense_date', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      print('SupabaseService.getExpenses error: $e');
      return [];
    }
  }

  /// Delete a specific expense by ID.
  static Future<void> deleteExpense(String expenseId) async {
    try {
      await _client.from('expenses').delete().eq('id', expenseId);
    } catch (e) {
      print('SupabaseService.deleteExpense error: $e');
    }
  }

  // ─────────────────────────────────────────────
  // PROFILE
  // ─────────────────────────────────────────────

  /// Load the current user's profile from the profiles table.
  static Future<Map<String, dynamic>?> getProfile() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();

      return response;
    } catch (e) {
      print('SupabaseService.getProfile error: $e');
      return null;
    }
  }

  /// Update the current user's profile.
  static Future<void> updateProfile({
    String? fullName,
    String? avatarUrl,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      final updates = <String, dynamic>{};
      if (fullName != null) updates['full_name'] = fullName;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
      updates['updated_at'] = DateTime.now().toIso8601String();

      await _client.from('profiles').update(updates).eq('id', userId);
    } catch (e) {
      print('SupabaseService.updateProfile error: $e');
    }
  }

  // ─────────────────────────────────────────────
  // PREFERENCES
  // ─────────────────────────────────────────────

  static Future<Map<String, dynamic>?> getUserPreferences() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return null;

      final response = await _client
          .from('user_preferences')
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      return response;
    } catch (e) {
      print('SupabaseService.getUserPreferences error: $e');
      return null;
    }
  }

  static Future<void> saveUserPreferences({
    required List<String> destinations,
    required List<String> styles,
    required List<String> diets,
    required List<String> accommodations,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;

      await _client.from('user_preferences').upsert({
        'user_id': userId,
        'preferred_destinations': destinations,
        'travel_styles': styles,
        'dietary_preferences': diets,
        'accommodation_types': accommodations,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('SupabaseService.saveUserPreferences error: $e');
    }
  }

  // ─────────────────────────────────────────────
  // BUDGET
  // ─────────────────────────────────────────────

  /// Save or update the total budget for a trip.
  static Future<void> saveBudget({
    required String tripId,
    required double totalBudget,
    String currency = 'MYR',
  }) async {
    try {
      await _client.from('trip_budgets').upsert({
        'trip_id': tripId,
        'total_budget': totalBudget,
        'currency': currency,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('SupabaseService.saveBudget error: $e');
    }
  }
}
