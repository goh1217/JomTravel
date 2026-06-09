import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../data/malaysia_data.dart';
import '../../providers/map_provider.dart';
import '../../widgets/place_detail_sheet.dart';

/// Full-screen Google Maps view for an itinerary.
///
/// Shows one day at a time (selected via a horizontal pill selector).
/// Tapping a numbered marker lazily fetches place details via
/// [PlacesService] and shows a [PlaceDetailSheet] bottom sheet.
class RouteMapScreen extends StatelessWidget {
  final TripItinerary itinerary;
  final int initialDayIndex;

  const RouteMapScreen({
    super.key,
    required this.itinerary,
    this.initialDayIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MapProvider(initialDayIndex: initialDayIndex),
      child: _RouteMapView(itinerary: itinerary),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _RouteMapView extends StatefulWidget {
  final TripItinerary itinerary;
  const _RouteMapView({required this.itinerary});

  @override
  State<_RouteMapView> createState() => _RouteMapViewState();
}

class _RouteMapViewState extends State<_RouteMapView> {
  GoogleMapController? _mapCtrl;

  /// Pre-generated numbered BitmapDescriptors indexed by [dayIndex][placeIndex].
  final Map<String, BitmapDescriptor> _markerIcons = {};
  bool _iconsReady = false;

  BitmapDescriptor? _mosqueIcon;

  /// Guard flag: set true when a marker is tapped so the map's onTap
  /// (which also fires) does not trigger a nearby search.
  bool _markerTapped = false;

  @override
  void initState() {
    super.initState();
    _generateIcons();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<MapProvider>();
      final days = widget.itinerary.days;
      final acts = days[provider.selectedDayIndex.clamp(0, days.length - 1)].activities;
      provider.loadPolyline(acts);
      provider.loadMosquesAlongRoute(acts);
    });
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> polyline = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      polyline.add(LatLng((lat / 1E5).toDouble(), (lng / 1E5).toDouble()));
    }

    return polyline;
  }

  // ── Icon generation ───────────────────────────────────────────────────────

  Future<void> _generateIcons() async {
    for (int d = 0; d < widget.itinerary.days.length; d++) {
      final acts = widget.itinerary.days[d].activities;
      for (int i = 0; i < acts.length; i++) {
        final key = '$d-$i';
        _markerIcons[key] = await _numberedMarker(i + 1, kBlue600);
      }
    }
    _mosqueIcon = await _mosqueMarker();
    if (mounted) setState(() => _iconsReady = true);
  }

  /// Green crescent marker for surau / masjid.
  static Future<BitmapDescriptor> _mosqueMarker() async {
    const size = 44.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Shadow
    canvas.drawCircle(
      const Offset(size / 2, size / 2 + 2),
      size / 2 - 2,
      Paint()..color = Colors.black26,
    );
    // Green fill
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 2,
      Paint()..color = const Color(0xFF1B5E20),
    );
    // White border
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Crescent symbol ☽
    final paraBuilder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.center,
        fontSize: 20,
      ),
    )
      ..pushStyle(ui.TextStyle(color: Colors.white))
      ..addText('☽');
    final para = paraBuilder.build()
      ..layout(const ui.ParagraphConstraints(width: size));
    canvas.drawParagraph(
      para,
      Offset(0, (size - para.height) / 2 - 1),
    );

    final image = await recorder
        .endRecording()
        .toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  static Future<BitmapDescriptor> _numberedMarker(
    int number,
    Color color,
  ) async {
    const size = 48.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Shadow
    canvas.drawCircle(
      const Offset(size / 2, size / 2 + 2),
      size / 2 - 2,
      Paint()..color = Colors.black26,
    );
    // Fill
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 2,
      Paint()..color = color,
    );
    // White border
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      size / 2 - 4,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );

    // Number text
    final paraBuilder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.center,
        fontSize: number > 9 ? 16 : 20,
        fontWeight: FontWeight.bold,
      ),
    )
      ..pushStyle(ui.TextStyle(color: Colors.white))
      ..addText('$number');
    final para = paraBuilder.build()
      ..layout(const ui.ParagraphConstraints(width: size));
    canvas.drawParagraph(
      para,
      Offset(0, (size - para.height) / 2 - 1),
    );

    final image = await recorder
        .endRecording()
        .toImage(size.toInt(), size.toInt());
    final bytes =
        await image.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(bytes!.buffer.asUint8List());
  }

  // ── Camera fit ────────────────────────────────────────────────────────────

  void _fitBounds(List<Activity> activities) {
    final coords = activities
        .where((a) => a.lat != null && a.lng != null)
        .map((a) => LatLng(a.lat!, a.lng!))
        .toList();
    if (coords.isEmpty || _mapCtrl == null) return;

    if (coords.length == 1) {
      _mapCtrl!.animateCamera(
        CameraUpdate.newLatLngZoom(coords.first, 15),
      );
      return;
    }

    double minLat = coords.first.latitude;
    double maxLat = coords.first.latitude;
    double minLng = coords.first.longitude;
    double maxLng = coords.first.longitude;
    for (final c in coords) {
      if (c.latitude < minLat) minLat = c.latitude;
      if (c.latitude > maxLat) maxLat = c.latitude;
      if (c.longitude < minLng) minLng = c.longitude;
      if (c.longitude > maxLng) maxLng = c.longitude;
    }
    _mapCtrl!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        80,
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MapProvider>();
    final dayIndex = provider.selectedDayIndex;
    final days = widget.itinerary.days;
    final currentDay = days[dayIndex.clamp(0, days.length - 1)];
    final activities = currentDay.activities;

    // Build marker set for current day
    final markers = <Marker>{};
    if (_iconsReady) {
      for (int i = 0; i < activities.length; i++) {
        final a = activities[i];
        if (a.lat == null || a.lng == null) continue;
        final key = '$dayIndex-$i';
        markers.add(
          Marker(
            markerId: MarkerId(key),
            position: LatLng(a.lat!, a.lng!),
            icon: _markerIcons[key] ?? BitmapDescriptor.defaultMarker,
            zIndex: i.toDouble(),
            onTap: () {
              _markerTapped = true;
              context.read<MapProvider>().selectPlace(a);
              _showPlaceSheet(context, provider, a);
            },
          ),
        );
      }
    }

    // Build mosque / surau markers
    if (provider.showMosques && _mosqueIcon != null) {
      final mosques = provider.mosquePlaces;
      for (int i = 0; i < mosques.length; i++) {
        final m = mosques[i];
        if (m.lat == null || m.lng == null) continue;
        markers.add(
          Marker(
            markerId: MarkerId('mosque-$i'),
            position: LatLng(m.lat!, m.lng!),
            icon: _mosqueIcon!,
            zIndex: 0.5,
            onTap: () {
              _markerTapped = true;
              context.read<MapProvider>().selectPlace(m);
              _showPlaceSheet(context, provider, m);
            },
          ),
        );
      }
    }

    // Build markers for nearby places
    final nearbyPlaces = provider.nearbyPlaces;
    for (int i = 0; i < nearbyPlaces.length; i++) {
      final a = nearbyPlaces[i];
      if (a.lat == null || a.lng == null) continue;
      final key = 'nearby-$i';
      markers.add(
        Marker(
          markerId: MarkerId(key),
          position: LatLng(a.lat!, a.lng!),
          // Use a default marker with a distinct color (e.g., hueCyan or hueMagenta)
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
          alpha: 0.8,
          zIndex: -1.0, // render behind main markers
          onTap: () {
              _markerTapped = true;
              context.read<MapProvider>().selectPlace(a);
              _showPlaceSheet(context, provider, a);
            },
        ),
      );
    }

    final firstWithCoords = activities.firstWhere(
      (a) => a.lat != null && a.lng != null,
      orElse: () => activities.first,
    );
    final initialTarget = firstWithCoords.lat != null
        ? LatLng(firstWithCoords.lat!, firstWithCoords.lng!)
        : const LatLng(4.2105, 101.9758); // Malaysia centre

    final Set<Polyline> polylines = {};
    if (provider.dayPolyline != null) {
      polylines.add(Polyline(
        polylineId: const PolylineId('route'),
        color: kBlue600,
        width: 4,
        points: _decodePolyline(provider.dayPolyline!),
      ));
    }

    return Scaffold(
      body: Stack(
        children: [
          // ── Full-screen map ──
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: initialTarget,
              zoom: 13,
            ),
            markers: markers,
            polylines: polylines,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            onMapCreated: (ctrl) {
              _mapCtrl = ctrl;
              // Fit all markers of the initial day after a short delay
              Future.delayed(
                const Duration(milliseconds: 400),
                () => _fitBounds(activities),
              );
            },
            onTap: (latLng) {
              // Guard: marker taps also fire map's onTap — ignore those.
              if (_markerTapped) {
                _markerTapped = false;
                return;
              }
              final prov = context.read<MapProvider>();
              if (prov.hasSelection) {
                prov.clearSelection();
              } else {
                prov.searchNearby(latLng.latitude, latLng.longitude);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Searching nearby places… tap a cyan marker to view details'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
          ),

          // ── Back button ──
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(left: 12, top: 8),
              child: Material(
                color: Colors.white,
                shape: const CircleBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(Icons.arrow_back, color: kSlate800, size: 20),
                  ),
                ),
              ),
            ),
          ),

          // ── Day pill selector ──
          if (days.length > 1)
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, left: 60, right: 12),
                  child: _DaySelector(
                    days: days,
                    selectedIndex: dayIndex,
                    onDaySelected: (i) {
                      final acts = days[i.clamp(0, days.length - 1)].activities;
                      final prov = context.read<MapProvider>();
                      prov.selectDay(i);
                      prov.loadPolyline(acts);
                      prov.loadMosquesAlongRoute(acts);
                      Future.delayed(
                        const Duration(milliseconds: 100),
                        () => _fitBounds(acts),
                      );
                    },
                  ),
                ),
              ),
            ),

          // ── Destination label chip ──
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [
                      BoxShadow(
                          color: Color(0x22000000),
                          blurRadius: 8,
                          offset: Offset(0, 2)),
                    ],
                  ),
                  child: Text(
                    '${widget.itinerary.destination} · '
                    'Day ${currentDay.day} · '
                    '${activities.length} stop${activities.length != 1 ? 's' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kSlate700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // ── Surau / Masjid toggle button ──
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 56, right: 12),
                child: _MosqueToggleButton(
                  active: provider.showMosques,
                  loading: provider.isLoadingMosques,
                  count: provider.mosquePlaces.length,
                  onTap: () => context.read<MapProvider>().toggleMosques(),
                ),
              ),
            ),
          ),

          // ── Mosque legend (shown when active) ──
          if (provider.showMosques && provider.mosquePlaces.isNotEmpty)
            SafeArea(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 58),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B5E20),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('☽',
                            style: TextStyle(
                                fontSize: 14, color: Colors.white)),
                        const SizedBox(width: 6),
                        Text(
                          '${provider.mosquePlaces.length} surau / masjid nearby',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // ── Searching nearby indicator ──
          if (provider.isSearchingNearby)
            SafeArea(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: Color(0x22000000),
                            blurRadius: 6,
                            offset: Offset(0, 2)),
                      ],
                    ),
                    child: const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: kBlue600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Bottom sheet ──────────────────────────────────────────────────────────

  void _showPlaceSheet(
    BuildContext context,
    MapProvider provider,
    Activity activity,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<MapProvider>(),
        child: Consumer<MapProvider>(
          builder: (_, prov, __) => PlaceDetailSheet(
            activity: activity,
            details: prov.placeDetails,
            isLoading: prov.isLoadingDetails,
            error: prov.error,
          ),
        ),
      ),
    ).whenComplete(() => context.read<MapProvider>().clearSelection());
  }
}

// ── Mosque toggle button ───────────────────────────────────────────────────

class _MosqueToggleButton extends StatelessWidget {
  final bool active;
  final bool loading;
  final int count;
  final VoidCallback onTap;

  const _MosqueToggleButton({
    required this.active,
    required this.loading,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF1B5E20) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: active
                  ? const Color(0xFF1B5E20).withAlpha(80)
                  : const Color(0x22000000),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: active ? Colors.white : const Color(0xFF1B5E20),
                ),
              )
            else
              Text(
                '☽',
                style: TextStyle(
                  fontSize: 14,
                  color: active ? Colors.white : const Color(0xFF1B5E20),
                ),
              ),
            const SizedBox(width: 6),
            Text(
              active && count > 0 ? 'Masjid ($count)' : 'Masjid',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : kSlate700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Day selector widget ────────────────────────────────────────────────────

class _DaySelector extends StatelessWidget {
  final List<DayPlan> days;
  final int selectedIndex;
  final ValueChanged<int> onDaySelected;

  const _DaySelector({
    required this.days,
    required this.selectedIndex,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(days.length, (i) {
          final active = selectedIndex == i;
          final d = days[i];
          return GestureDetector(
            onTap: () => onDaySelected(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: active ? kBlue600 : Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: active
                        ? kBlue600.withAlpha(80)
                        : const Color(0x22000000),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Day ${d.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : kSlate700,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
