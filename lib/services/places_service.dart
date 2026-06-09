import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../data/malaysia_data.dart';
import '../models/place_details.dart';

/// Calls the Places API (New) REST endpoint to fetch rich place details.
///
/// The API key is loaded from the .env file.
///
/// Field mask covers: displayName, formattedAddress, rating,
/// userRatingCount, currentOpeningHours, photos.
class PlacesService {
  static const _baseUrl = 'https://places.googleapis.com/v1/places';
  static const _fieldMask =
      'id,displayName,formattedAddress,location,rating,userRatingCount,'
      'currentOpeningHours,regularOpeningHours,photos,editorialSummary,websiteUri,'
      'nationalPhoneNumber,reviews';

  /// Loaded from the .env file
  static final String _apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';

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
        '[PlacesService] No API key. Ensure GOOGLE_MAPS_API_KEY is set in .env',
      );
      return null;
    }
    if (placeId.isEmpty) return null;

    try {
      final uri = Uri.parse('$_baseUrl/$placeId').replace(
        queryParameters: {
          if (_sessionToken != null) 'sessionToken': _sessionToken,
        },
      );

      final response = await http.get(
        uri,
        headers: {'X-Goog-Api-Key': _apiKey, 'X-Goog-FieldMask': _fieldMask},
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
      final uri = Uri.parse(
        'https://places.googleapis.com/v1/places:searchText',
      );
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask': 'places.id',
        },
        body: jsonEncode({'textQuery': query}),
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
      final uri = Uri.parse(
        'https://places.googleapis.com/v1/places:autocomplete',
      );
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

  /// Fetches polyline for a list of activities using Directions API
  Future<String?> getDirectionsPolyline(List<Activity> activities) async {
    final coords = activities
        .where((a) => a.lat != null && a.lng != null)
        .toList();
    if (coords.length < 2) return null;
    if (_apiKey.isEmpty) return null;

    final origin = '${coords.first.lat},${coords.first.lng}';
    final dest = '${coords.last.lat},${coords.last.lng}';
    final waypoints = coords
        .sublist(1, coords.length - 1)
        .map((a) => '${a.lat},${a.lng}')
        .join('|');

    final url =
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=$origin&destination=$dest'
        '${waypoints.isNotEmpty ? '&waypoints=$waypoints' : ''}'
        '&key=$_apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          return routes.first['overview_polyline']['points'] as String?;
        }
      }
    } catch (e) {
      debugPrint('[PlacesService] getDirectionsPolyline Exception: $e');
    }
    return null;
  }

  // ── Dietary filter helpers ────────────────────────────────────────────────

  /// Returns true if the Google Places primaryType is a food/restaurant place.
  bool _isFoodPrimaryType(String primaryType) {
    return primaryType.contains('restaurant') ||
        primaryType.contains('cafe') ||
        primaryType.contains('food') ||
        primaryType.contains('bakery') ||
        primaryType.contains('meal');
  }

  /// Returns true if the place should be shown for the given [dietary] preference.
  /// Non-food places always pass. Only restaurants/cafes are subject to filtering.
  ///
  /// - Halal   → keyword match in displayName or editorialSummary
  /// - Vegetarian → uses servesVegetarianFood boolean (null = unknown → pass)
  /// - Vegan   → servesVegetarianFood != false AND keyword match
  /// - Gluten-Free → no reliable API field → always pass
  bool _passesDietaryFilter(
    Map<String, dynamic> place,
    String primaryType,
    String? dietary,
  ) {
    if (!_isFoodPrimaryType(primaryType)) return true;
    if (dietary == null || dietary == 'None' || dietary == 'No Restrictions') {
      return true;
    }

    final nameLower =
        ((place['displayName']?['text'] as String?) ?? '').toLowerCase();
    final summaryLower =
        ((place['editorialSummary']?['text'] as String?) ?? '').toLowerCase();

    switch (dietary) {
      case 'Halal':
        return nameLower.contains('halal') || summaryLower.contains('halal');
      case 'Vegetarian':
        final servesVeg = place['servesVegetarianFood'] as bool?;
        return servesVeg != false; // false is blocked; null (unknown) passes
      case 'Vegan':
        final servesVeg = place['servesVegetarianFood'] as bool?;
        if (servesVeg == false) return false;
        return nameLower.contains('vegan') || summaryLower.contains('vegan');
      case 'Gluten-Free':
        return true; // no reliable API field
      default:
        return true;
    }
  }

  /// Searches for nearby places around a specific coordinate.
  /// When [dietaryPreference] is set, restaurant/cafe results are filtered
  /// to only show options matching that preference.
  Future<List<Activity>?> searchNearbyPlaces(
    double lat,
    double lng, {
    double radius = 1000.0,
    String? dietaryPreference,
  }) async {
    if (_apiKey.isEmpty) return null;

    try {
      final uri = Uri.parse(
        'https://places.googleapis.com/v1/places:searchNearby',
      );
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          // Added servesVegetarianFood and editorialSummary for dietary filtering
          'X-Goog-FieldMask':
              'places.id,places.displayName,places.location,places.primaryType,'
              'places.shortFormattedAddress,places.servesVegetarianFood,'
              'places.editorialSummary',
        },
        body: jsonEncode({
          'locationRestriction': {
            'circle': {
              'center': {'latitude': lat, 'longitude': lng},
              'radius': radius,
            },
          },
          'maxResultCount': 20,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final places = data['places'] as List<dynamic>?;

        if (places == null) return [];

        final results = <Activity>[];
        for (final raw in places) {
          final p = raw as Map<String, dynamic>;
          final primaryType = p['primaryType'] as String? ?? '';

          // Apply dietary filter — only affects food-type places
          if (!_passesDietaryFilter(p, primaryType, dietaryPreference)) {
            continue;
          }

          final id = p['id'] as String;
          final displayName =
              p['displayName']?['text'] as String? ?? 'Unknown Place';
          final loc = p['location'] as Map<String, dynamic>?;
          final address = p['shortFormattedAddress'] as String? ?? '';

          // Map API primary types to our internal types
          String type = 'sightseeing';
          if (primaryType.contains('restaurant') ||
              primaryType.contains('cafe') ||
              primaryType.contains('food')) {
            type = 'food';
          } else if (primaryType.contains('shopping') ||
              primaryType.contains('store')) {
            type = 'shopping';
          } else if (primaryType.contains('museum') ||
              primaryType.contains('church') ||
              primaryType.contains('hindu_temple') ||
              primaryType.contains('mosque')) {
            type = 'culture';
          } else if (primaryType.contains('park')) {
            type = 'nature';
          }

          results.add(
            Activity(
              time: 'Nearby',
              title: displayName,
              location: address,
              duration: '1h',
              type: type,
              image: '',
              description: 'Discovered nearby place.',
              lat: loc?['latitude'] as double?,
              lng: loc?['longitude'] as double?,
              placeId: id,
            ),
          );
        }
        return results;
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

  // ── Prayer Stops ──────────────────────────────────────────────────────────

  /// Searches for mosques and surau near each activity stop along the route.
  /// Deduplicates by place ID. Returns a flat list of prayer-stop [Activity]s.
  Future<List<Activity>> searchMosquesAlongRoute(
    List<Activity> activities, {
    double radius = 1500.0,
  }) async {
    if (_apiKey.isEmpty) return [];

    final stops = activities
        .where((a) => a.lat != null && a.lng != null)
        .toList();
    if (stops.isEmpty) return [];

    final seen = <String>{};
    final results = <Activity>[];

    for (final stop in stops) {
      final nearby = await _searchNearbyMosques(
        stop.lat!,
        stop.lng!,
        radius: radius,
      );
      for (final place in nearby) {
        final id = place.placeId ?? '${place.lat},${place.lng}';
        if (seen.add(id)) {
          results.add(place);
        }
      }
    }
    return results;
  }

  /// Searches for mosques/surau near a single coordinate using includedTypes.
  Future<List<Activity>> _searchNearbyMosques(
    double lat,
    double lng, {
    double radius = 1500.0,
  }) async {
    try {
      final uri = Uri.parse(
        'https://places.googleapis.com/v1/places:searchNearby',
      );
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'X-Goog-Api-Key': _apiKey,
          'X-Goog-FieldMask':
              'places.id,places.displayName,places.location,'
              'places.shortFormattedAddress',
        },
        body: jsonEncode({
          'includedTypes': ['mosque'],
          'locationRestriction': {
            'circle': {
              'center': {'latitude': lat, 'longitude': lng},
              'radius': radius,
            },
          },
          'maxResultCount': 10,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final places = data['places'] as List<dynamic>? ?? [];
        return places.map((raw) {
          final p = raw as Map<String, dynamic>;
          final loc = p['location'] as Map<String, dynamic>?;
          return Activity(
            time: 'Prayer Stop',
            title: (p['displayName']?['text'] as String?) ?? 'Masjid/Surau',
            location: (p['shortFormattedAddress'] as String?) ?? '',
            duration: '15 min',
            type: 'mosque',
            image: '',
            description: 'Nearby mosque or surau for prayer.',
            lat: loc?['latitude'] as double?,
            lng: loc?['longitude'] as double?,
            placeId: p['id'] as String?,
          );
        }).toList();
      } else {
        debugPrint(
          '[PlacesService] _searchNearbyMosques HTTP ${response.statusCode}: ${response.body}',
        );
      }
    } catch (e) {
      debugPrint('[PlacesService] _searchNearbyMosques Exception: $e');
    }
    return [];
  }
}
