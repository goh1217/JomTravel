/// Forward-compatible data models for AI-generated trip plans.
///
/// These mirror [TripItinerary]/[DayPlan]/[Activity] but are designed to be
/// the canonical models once the AI planner is integrated. The AI should
/// return [placeId], [lat], and [lng] for each place so markers render
/// immediately without extra lookups.

class TripPlan {
  final String tripName;
  final String? coverImage;
  final List<TripDay> days;

  const TripPlan({
    required this.tripName,
    this.coverImage,
    required this.days,
  });
}

class TripDay {
  final int dayNumber;
  final List<TripPlace> places;
  /// Encoded polyline from Directions API — reserved for future route drawing.
  final String? routePolyline;

  const TripDay({
    required this.dayNumber,
    required this.places,
    this.routePolyline,
  });
}

class TripPlace {
  final String name;
  /// The city used to resolve the Place ID at runtime (e.g. "Kuala Lumpur").
  final String city;
  final double lat;
  final double lng;
  /// Populated lazily, never hardcoded.
  String? resolvedPlaceId;

  TripPlace({
    required this.name,
    required this.city,
    required this.lat,
    required this.lng,
    this.resolvedPlaceId,
  });
}
