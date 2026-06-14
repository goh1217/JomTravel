import 'package:flutter/foundation.dart';

import '../data/malaysia_data.dart';
import '../models/place_details.dart';
import '../services/places_service.dart';

/// Manages selected-day state, marker selection, and lazy place-detail loading
/// for the [RouteMapScreen].
class MapProvider extends ChangeNotifier {
  final PlacesService _placesService = PlacesService();

  int _selectedDayIndex;
  Activity? _selectedPlace;
  PlaceDetails? _placeDetails;
  bool _isLoadingDetails = false;
  String? _error;

  MapProvider({int initialDayIndex = 0}) : _selectedDayIndex = initialDayIndex;

  // ── Getters ──────────────────────────────────────────────────────────────

  int get selectedDayIndex => _selectedDayIndex;
  Activity? get selectedPlace => _selectedPlace;
  PlaceDetails? get placeDetails => _placeDetails;
  bool get isLoadingDetails => _isLoadingDetails;
  String? get error => _error;

  bool get hasSelection => _selectedPlace != null;

  // ── Actions ──────────────────────────────────────────────────────────────

  /// Switch to a different day — clears any open place detail panel.
  void selectDay(int index) {
    if (_selectedDayIndex == index) return;
    _selectedDayIndex = index;
    _selectedPlace = null;
    _placeDetails = null;
    _error = null;
    _isLoadingDetails = false;
    _nearbyPlaces.clear(); // Clear nearby places when switching days
    _dayPolyline = null;
    _prayerStops.clear(); // Clear prayer stops when switching days
    _isLoadingPrayerStops = false;
    notifyListeners();
  }

  String? _dayPolyline;
  String? get dayPolyline => _dayPolyline;
  int _polyReqId = 0;

  Future<void> loadPolyline(List<Activity> activities) async {
    _dayPolyline = null;
    final reqId = ++_polyReqId;
    notifyListeners();
    final polyline = await _placesService.getDirectionsPolyline(activities);
    if (polyline != null && reqId == _polyReqId) {
      _dayPolyline = polyline;
      notifyListeners();
    }
  }

  /// Tap a marker → lazy-fetch place details from Places API (New).
  Future<void> selectPlace(Activity activity) async {
    // If same place tapped again, toggle off
    if (_selectedPlace == activity) {
      clearSelection();
      return;
    }

    _selectedPlace = activity;
    _placeDetails = null;
    _error = null;
    _isLoadingDetails = true;
    notifyListeners();

    if (activity.placeId != null && activity.placeId!.isNotEmpty) {
      _placeDetails = await _placesService.fetchPlaceDetails(activity.placeId!);
      if (_placeDetails == null) {
        _error = 'Could not load place details';
      }
    } else if (activity.city != null && activity.city!.isNotEmpty) {
      _placeDetails = await _placesService.getPlaceInfo(
        activity.title,
        activity.city!,
      );
      if (_placeDetails == null) {
        _error = 'Could not load place details';
      }
    } else {
      _error = 'No city configured for this stop';
    }

    _isLoadingDetails = false;
    notifyListeners();
  }

  /// Dismiss the place detail panel.
  void clearSelection() {
    _selectedPlace = null;
    _placeDetails = null;
    _error = null;
    _isLoadingDetails = false;
    notifyListeners();
  }

  // ── Nearby Search ────────────────────────────────────────────────────────

  List<Activity> _nearbyPlaces = [];
  bool _isSearchingNearby = false;

  List<Activity> get nearbyPlaces => _nearbyPlaces;
  bool get isSearchingNearby => _isSearchingNearby;

  Future<void> searchNearby(
    double lat,
    double lng, {
    String? dietaryPreference,
  }) async {
    _isSearchingNearby = true;
    _nearbyPlaces.clear();
    notifyListeners();

    try {
      final results = await _placesService.searchNearbyPlaces(
        lat,
        lng,
        dietaryPreference: dietaryPreference,
      );
      if (results != null) {
        _nearbyPlaces = results;
      }
    } finally {
      _isSearchingNearby = false;
      notifyListeners();
    }
  }

  void clearNearbyPlaces() {
    _nearbyPlaces.clear();
    notifyListeners();
  }

  // ── Prayer Stops (Masjid / Surau) ─────────────────────────────────────────

  List<Activity> _prayerStops = [];
  bool _isLoadingPrayerStops = false;
  bool _showPrayerStops = false;

  List<Activity> get prayerStops => _prayerStops;
  bool get isLoadingPrayerStops => _isLoadingPrayerStops;
  bool get showPrayerStops => _showPrayerStops;

  /// Toggles the prayer-stop overlay.
  /// Fetches from the API on first enable; subsequent toggles use the cache.
  Future<void> togglePrayerStops(List<Activity> activities) async {
    if (_showPrayerStops) {
      // Turn off — keep cached results so re-enable is instant
      _showPrayerStops = false;
      notifyListeners();
      return;
    }

    _showPrayerStops = true;
    notifyListeners();

    // Only fetch if we don't already have results for this day
    if (_prayerStops.isEmpty) {
      _isLoadingPrayerStops = true;
      notifyListeners();
      try {
        final results = await _placesService.searchMosquesAlongRoute(
          activities,
        );
        _prayerStops = results;
        debugPrint(
          '[MapProvider] Prayer stops loaded: ${results.length} masjid/surau found along route',
        );
      } finally {
        _isLoadingPrayerStops = false;
        notifyListeners();
      }
    }
  }
}
