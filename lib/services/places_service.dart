import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../data/malaysia_data.dart';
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
      'displayName,formattedAddress,rating,userRatingCount,'
      'currentOpeningHours,photos';

  /// Read at runtime from .env
  static String get _apiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

  final Map<String, String> _placeIdCache = {};

  /// Exposes the resolved API key so photo URLs can be constructed externally.
  static String get apiKey => _apiKey;

  /// Lazily fetches place details for [placeId].
  /// Returns null on network error or misconfiguration.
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
      final uri = Uri.parse('$_baseUrl/$placeId');
      final response = await http.get(
        uri,
        headers: {
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': _fieldMask,
        },
      );

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        return PlaceDetails.fromJson(json);
      } else {
        debugPrint(
          '[PlacesService] HTTP ${response.statusCode}: ${response.body}',
        );
        return null;
      }
    } catch (e) {
      debugPrint('[PlacesService] Exception: $e');
      return null;
    }
  }

  /// Resolves a Place ID dynamically using Text Search API.
  Future<String?> searchPlaceId(String placeName, String city) async {
    if (_apiKey.isEmpty) return null;
    if (placeName.isEmpty || city.isEmpty) return null;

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
          'textQuery': '$placeName, $city',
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
  ///
  /// [photoName] is the string returned in the `photos[].name` field, e.g.
  /// "places/{placeId}/photos/{photoRef}"
  String photoUrl(String photoName, {int maxWidth = 800}) {
    return 'https://places.googleapis.com/v1/$photoName/media'
        '?maxWidthPx=$maxWidth&key=$_apiKey';
  }

  /// Searches for nearby places around a specific coordinate.
  Future<List<Activity>?> searchNearbyPlaces(double lat, double lng, {double radius = 1000.0}) async {
    if (_apiKey.isEmpty) return null;

    try {
      final uri = Uri.parse('https://places.googleapis.com/v1/places:searchNearby');
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': 'places.id,places.displayName,places.location,places.primaryType,places.shortFormattedAddress',
        },
        body: jsonEncode({
          'locationRestriction': {
            'circle': {
              'center': {
                'latitude': lat,
                'longitude': lng
              },
              'radius': radius
            }
          },
          // Only return places that are somewhat relevant for travel (optional)
          // 'includedTypes': ['restaurant', 'tourist_attraction', 'museum', 'park', 'cafe'],
          'maxResultCount': 10
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final places = data['places'] as List<dynamic>?;
        
        if (places == null) return [];

        return places.map((p) {
          final id = p['id'] as String;
          final displayName = p['displayName']?['text'] as String? ?? 'Unknown Place';
          final loc = p['location'] as Map<String, dynamic>?;
          final address = p['shortFormattedAddress'] as String? ?? '';
          final primaryType = p['primaryType'] as String? ?? 'sightseeing';

          // Map API primary types to our internal types
          String type = 'sightseeing';
          if (primaryType.contains('restaurant') || primaryType.contains('cafe') || primaryType.contains('food')) {
            type = 'food';
          } else if (primaryType.contains('shopping') || primaryType.contains('store')) {
            type = 'shopping';
          } else if (primaryType.contains('museum') || primaryType.contains('church') || primaryType.contains('hindu_temple') || primaryType.contains('mosque')) {
            type = 'culture';
          } else if (primaryType.contains('park')) {
            type = 'nature';
          }

          return Activity(
            time: 'Nearby', // Generic time since it's not scheduled
            title: displayName,
            location: address,
            duration: '1h', // Generic duration
            type: type,
            image: '', // Can't fetch photo easily without making more API calls, detail sheet will fetch it
            description: 'Discovered nearby place.',
            lat: loc?['latitude'] as double?,
            lng: loc?['longitude'] as double?,
            placeId: id,
          );
        }).toList();
      } else {
        debugPrint(
          '[PlacesService] searchNearbyPlaces HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[PlacesService] searchNearbyPlaces Exception: $e');
    }
    return null;
  }
}
