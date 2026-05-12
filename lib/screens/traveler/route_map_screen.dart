import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../data/malaysia_data.dart';
import 'attraction_detail_screen.dart';

/// Interactive OSM-based map showing every stop along the planned route.
///
/// Each `Activity` either carries its own `lat`/`lng` or is placed around
/// the centre of the destination state with a small deterministic offset
/// so all stops are visible.
class RouteMapScreen extends StatelessWidget {
  final String destination;
  final String stateId;
  final List<Activity> activities;

  const RouteMapScreen({
    super.key,
    required this.destination,
    required this.stateId,
    required this.activities,
  });

  static const Map<String, LatLng> _stateCenters = {
    'kuala-lumpur': LatLng(3.1390, 101.6869),
    'selangor': LatLng(3.0738, 101.5183),
    'penang': LatLng(5.4141, 100.3288),
    'perak': LatLng(4.5921, 101.0901),
    'johor': LatLng(1.4927, 103.7414),
    'pahang': LatLng(4.5025, 102.4500),
    'terengganu': LatLng(5.3117, 103.1324),
    'kelantan': LatLng(6.1254, 102.2386),
    'kedah': LatLng(6.3500, 99.8000), // Langkawi
    'melaka': LatLng(2.1896, 102.2501),
    'negeri-sembilan': LatLng(2.7297, 101.9381),
    'sabah': LatLng(5.9788, 116.0753),
    'sarawak': LatLng(1.5533, 110.3592),
    'perlis': LatLng(6.4449, 100.2048),
    'putrajaya': LatLng(2.9264, 101.6964),
  };

  LatLng _coord(int i) {
    final a = activities[i];
    if (a.lat != null && a.lng != null) return LatLng(a.lat!, a.lng!);
    final c = _stateCenters[stateId] ?? const LatLng(4.2105, 101.9758);
    // Spread stops in a small ring around the state centre
    final angle = (i / (activities.isEmpty ? 1 : activities.length)) *
        2 *
        3.141592653589793;
    const r = 0.015; // ~1.5km
    return LatLng(c.latitude + r * _cos(angle), c.longitude + r * _sin(angle));
  }

  static double _cos(double x) {
    // Use Math via simple Taylor wouldn't be precise enough; use dart:math.
    return math.cos(x);
  }

  static double _sin(double x) => math.sin(x);

  @override
  Widget build(BuildContext context) {
    final coords = List<LatLng>.generate(activities.length, _coord);
    final center = coords.isEmpty
        ? (_stateCenters[stateId] ?? const LatLng(4.2105, 101.9758))
        : coords.first;

    return Scaffold(
      appBar: AppBar(
        title: Text(destination),
        backgroundColor: Colors.white,
        foregroundColor: kSlate800,
        elevation: 1,
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: center,
              initialZoom: 12,
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.jomtravel.app',
              ),
              if (coords.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: coords,
                      strokeWidth: 4,
                      color: kBlue600,
                    ),
                  ],
                ),
              MarkerLayer(
                markers: List.generate(coords.length, (i) {
                  final a = activities[i];
                  return Marker(
                    point: coords[i],
                    width: 36,
                    height: 36,
                    child: GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              AttractionDetailScreen(activity: a),
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: kBlue600,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0x40000000),
                                blurRadius: 4,
                                offset: Offset(0, 2))
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
          // Bottom horizontal list of stops
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              height: 120,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                      color: Color(0x22000000),
                      blurRadius: 6,
                      offset: Offset(0, -2))
                ],
              ),
              child: activities.isEmpty
                  ? const Center(child: Text('No stops on this route yet'))
                  : ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: activities.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(width: 8),
                      itemBuilder: (_, i) {
                        final a = activities[i];
                        return GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => AttractionDetailScreen(
                                  activity: a),
                            ),
                          ),
                          child: Container(
                            width: 180,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: kSlate50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: kSlate100),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: const BoxDecoration(
                                      color: kBlue600,
                                      shape: BoxShape.circle),
                                  child: Center(
                                    child: Text('${i + 1}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontWeight:
                                                FontWeight.bold)),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment:
                                        MainAxisAlignment.center,
                                    children: [
                                      Text(a.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight:
                                                  FontWeight.w600,
                                              color: kSlate800)),
                                      const SizedBox(height: 2),
                                      Text(a.time,
                                          style: const TextStyle(
                                              fontSize: 10,
                                              color: kSlate500)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

