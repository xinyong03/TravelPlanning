import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/attraction.dart';

class PlacesService {
  static const String _autocompleteUrl = 'https://places.googleapis.com/v1/places:autocomplete';

  /// Fetches destination predictions from Google Places API (New) based on user input.
  static Future<List<String>> fetchPlacePredictions(String query) async {
    if (query.isEmpty) return [];

    final url = Uri.parse(_autocompleteUrl);
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppConfig.googlePlacesApiKey,
        },
        body: json.encode({
          'input': query,
          // Optional: You can add includedPrimaryTypes here if you want to strictly limit to cities/regions.
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final suggestions = data['suggestions'] as List?;
        if (suggestions != null) {
          return suggestions.map((s) {
            return s['placePrediction']['text']['text'] as String;
          }).toList();
        }
      } else {
        print('Failed to fetch predictions: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error fetching place predictions: $e');
    }
    
    return [];
  }

  static const String _searchTextUrl = 'https://places.googleapis.com/v1/places:searchText';

  /// Fetches top attractions based on destination and interests, and categorizes them.
  static Future<List<Attraction>> fetchAttractionsByPreferences(String destination, List<String> interests) async {
    final url = Uri.parse(_searchTextUrl);
    
    // Build query based on interests
    String query = 'Top rated tourist attractions in $destination';
    if (interests.isNotEmpty) {
      query = 'Top rated ${interests.join(' and ')} attractions in $destination';
    }

    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppConfig.googlePlacesApiKey,
          'X-Goog-FieldMask': 'places.id,places.displayName,places.rating,places.userRatingCount,places.photos,places.types,places.shortFormattedAddress',
        },
        body: json.encode({
          'textQuery': query,
          'languageCode': 'en',
          'minRating': 4.0, // Only fetch highly rated places
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final placesData = data['places'] as List?;
        if (placesData == null) return [];

        List<Attraction> attractions = placesData.map((p) {
          final photos = p['photos'] as List?;
          String? photoUrl;
          if (photos != null && photos.isNotEmpty) {
            final photoName = photos.first['name'];
            photoUrl = 'https://places.googleapis.com/v1/$photoName/media?key=${AppConfig.googlePlacesApiKey}&maxHeightPx=400&maxWidthPx=400';
          }

          // Format types (e.g. tourist_attraction -> Tourist Attraction)
          final typesList = (p['types'] as List?)?.map((t) {
            return (t as String).replaceAll('_', ' ').split(' ').map((w) {
              if (w.isEmpty) return '';
              return w[0].toUpperCase() + w.substring(1);
            }).join(' ');
          }).toList() ?? [];
          
          final typesStr = typesList.where((t) => t.toLowerCase() != 'point of interest' && t.toLowerCase() != 'establishment').take(2).join(' • ');

          return Attraction(
            id: p['id'] ?? '',
            name: p['displayName']?['text'] ?? 'Unknown Place',
            rating: (p['rating'] ?? 0.0).toDouble(),
            userRatingCount: p['userRatingCount'] ?? 0,
            photoUrl: photoUrl,
            types: typesStr.isNotEmpty ? typesStr : 'Attraction',
            shortAddress: p['shortFormattedAddress'] ?? '',
          );
        }).toList();

        // Sort by number of ratings (most popular first) among the highly rated ones
        attractions.sort((a, b) => b.userRatingCount.compareTo(a.userRatingCount));

        // Categorize based on rank
        for (int i = 0; i < attractions.length; i++) {
          if (i < 3) {
            attractions[i].category = 'Must Visit';
            attractions[i].isSelected = true; // Auto-select Must Visit
          } else if (i < 6) {
            attractions[i].category = 'Interested';
          } else {
            attractions[i].category = 'Optional';
          }
        }

        return attractions;
      } else {
        print('Failed to fetch attractions: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('Error fetching attractions: $e');
    }
    
    return [];
  }

  /// Fetches a single photo URL for a specific place name using Text Search API
  static Future<String?> fetchPlacePhotoUrl(String placeName) async {
    final url = Uri.parse(_searchTextUrl);
    
    try {
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': AppConfig.googlePlacesApiKey,
          'X-Goog-FieldMask': 'places.photos',
        },
        body: json.encode({
          'textQuery': placeName,
          'languageCode': 'en',
        }),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final placesData = data['places'] as List?;
        if (placesData != null && placesData.isNotEmpty) {
          final photos = placesData.first['photos'] as List?;
          if (photos != null && photos.isNotEmpty) {
            final photoName = photos.first['name'];
            return 'https://places.googleapis.com/v1/$photoName/media?key=${AppConfig.googlePlacesApiKey}&maxHeightPx=400&maxWidthPx=400';
          }
        }
      }
    } catch (e) {
      print('Error fetching place photo: $e');
    }
    return null;
  }
}
