import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/place_details.dart';

/// Calls the Places API (New) REST endpoint to fetch rich place details.
///
/// The API key is injected at compile time via:
///   flutter run --dart-define=GOOGLE_MAPS_API_KEY=YOUR_KEY
///
/// Field mask covers: displayName, formattedAddress, rating,
/// userRatingCount, currentOpeningHours, photos.
class PlacesService {
  static const _baseUrl = 'https://places.googleapis.com/v1/places';
  static const _fieldMask =
      'id,displayName,formattedAddress,location,rating,userRatingCount,'
      'currentOpeningHours,photos';

  /// Resolved at compile time from --dart-define; empty string if not set.
  static const _apiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  final Map<String, String> _placeIdCache = {};
  final Map<String, List<Map<String, String>>> _autocompleteCache = {};
  
  String? _sessionToken;
  String? _latestAutocompleteQuery;

  /// Exposes the resolved API key so photo URLs can be constructed externally.
  static String get apiKey => _apiKey;

  /// Generates a simple session token using timestamp and random number
  void _ensureSessionToken() {
    if (_sessionToken == null) {
      final rand = Random().nextInt(1000000);
      _sessionToken = '${DateTime.now().millisecondsSinceEpoch}-$rand';
    }
  }

  /// Clears the current session token
  void clearSessionToken() {
    _sessionToken = null;
  }

  /// Lazily fetches place details for [placeId].
  /// Uses the current session token if available and clears it afterward.
  Future<PlaceDetails?> getPlaceDetails(String placeId) async {
    return await fetchPlaceDetails(placeId);
  }

  Future<PlaceDetails?> fetchPlaceDetails(String placeId) async {
    if (_apiKey.isEmpty) {
      debugPrint(
        '[PlacesService] No API key. Run with '
        '--dart-define=GOOGLE_MAPS_API_KEY=YOUR_KEY',
      );
      return null;
    }
    if (placeId.isEmpty) return null;

    try {
      final uri = Uri.parse('$_baseUrl/$placeId').replace(queryParameters: {
        if (_sessionToken != null) 'sessionToken': _sessionToken,
      });

      final response = await http.get(
        uri,
        headers: {
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': _fieldMask,
        },
      );

      // Clear session token after completing the interaction
      clearSessionToken();

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return PlaceDetails.fromJson(json);
      } else {
        debugPrint(
          '[PlacesService] fetchPlaceDetails HTTP ${response.statusCode}: ${response.body}',
        );
        return null;
      }
    } catch (e) {
      debugPrint('[PlacesService] fetchPlaceDetails Exception: $e');
      clearSessionToken();
      return null;
    }
  }

  /// Resolves a Place ID dynamically using Text Search API.
  Future<String?> searchPlaceId(String placeName, String city) async {
    if (_apiKey.isEmpty) return null;
    if (placeName.isEmpty) return null;

    final query = city.isEmpty ? placeName : '$placeName, $city';

    try {
      final uri = Uri.parse('https://places.googleapis.com/v1/places:searchText');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': 'places.id',
        },
        body: jsonEncode({
          'textQuery': query,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final places = data['places'] as List<dynamic>?;
        if (places != null && places.isNotEmpty) {
          return places[0]['id'] as String?;
        }
      } else {
        debugPrint(
          '[PlacesService] searchPlaceId HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[PlacesService] searchPlaceId Exception: $e');
    }
    return null;
  }

  /// Fetches place autocomplete suggestions with caching and session tokens.
  Future<List<Map<String, String>>> autocomplete(String query) async {
    final trimmedQuery = query.trim();
    if (_apiKey.isEmpty || trimmedQuery.length < 3) {
      return [];
    }

    final normalizedQuery = trimmedQuery.toLowerCase();
    
    // Check cache
    if (_autocompleteCache.containsKey(normalizedQuery)) {
      return _autocompleteCache[normalizedQuery]!;
    }

    _ensureSessionToken();
    _latestAutocompleteQuery = normalizedQuery;

    try {
      final uri = Uri.parse('https://places.googleapis.com/v1/places:autocomplete');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
        },
        body: jsonEncode({
          'input': trimmedQuery,
          'sessionToken': _sessionToken,
        }),
      );

      // Guard against stale responses
      if (_latestAutocompleteQuery != normalizedQuery) {
        return [];
      }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final suggestions = data['suggestions'] as List<dynamic>?;
        if (suggestions != null) {
          final results = suggestions.map((s) {
            final placePrediction = s['placePrediction'];
            return {
              'placeId': placePrediction['placeId'] as String? ?? '',
              'description': placePrediction['text']['text'] as String? ?? '',
            };
          }).toList();
          
          // Store in cache
          _autocompleteCache[normalizedQuery] = results;
          return results;
        }
      } else {
        debugPrint(
          '[PlacesService] autocomplete HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[PlacesService] autocomplete Exception: $e');
    }
    return [];
  }

  /// Wraps fetchPlaceDetails by first resolving the placeId via cache or search.
  Future<PlaceDetails?> getPlaceInfo(String placeName, String city) async {
    final cacheKey = '$placeName|$city';
    String? placeId = _placeIdCache[cacheKey];

    if (placeId == null) {
      placeId = await searchPlaceId(placeName, city);
      if (placeId == null) return null;
      _placeIdCache[cacheKey] = placeId;
    }

    return await fetchPlaceDetails(placeId);
  }

  /// Retrieves the cached place ID after getPlaceInfo has been called.
  String? getCachedPlaceId(String placeName, String city) {
    return _placeIdCache['$placeName|$city'];
  }

  /// Builds the media URL for a Places API photo resource name.
  String photoUrl(String photoName, {int maxWidth = 800}) {
    return 'https://places.googleapis.com/v1/$photoName/media'
        '?maxWidthPx=$maxWidth&key=$_apiKey';
  }
}
