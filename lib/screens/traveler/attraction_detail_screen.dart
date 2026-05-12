import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';

/// Read-only attraction detail screen — shows the activity's photos,
/// opening hours, dietary compatibility, description and location.
class AttractionDetailScreen extends StatefulWidget {
  final Activity activity;
  final VoidCallback? onRemove;

  const AttractionDetailScreen({
    super.key,
    required this.activity,
    this.onRemove,
  });

  @override
  State<AttractionDetailScreen> createState() => _AttractionDetailScreenState();
}

class _AttractionDetailScreenState extends State<AttractionDetailScreen> {
  int _photoIdx = 0;

  Activity get _a => widget.activity;

  @override
  Widget build(BuildContext context) {
    final gallery = _a.gallery;
    return Scaffold(
      backgroundColor: kSlate50,
      body: SafeArea(
        child: Column(
          children: [
            // Hero photo carousel
            SizedBox(
              height: 240,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    itemCount: gallery.length,
                    onPageChanged: (i) => setState(() => _photoIdx = i),
                    itemBuilder: (_, i) => Image.network(
                      gallery[i],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: kSlate200,
                        child: const Icon(Icons.image, color: kSlate400),
                      ),
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x66000000), Colors.transparent],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back,
                          color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  if (gallery.length > 1)
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(gallery.length, (i) {
                          final active = i == _photoIdx;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: active ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: active
                                  ? Colors.white
                                  : Colors.white.withAlpha(120),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _a.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: kSlate800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            size: 14, color: kSlate500),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _a.location,
                            style: const TextStyle(
                                fontSize: 13, color: kSlate600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Type pill + duration
                    Wrap(
                      spacing: 8,
                      children: [
                        _chip(_a.type.toUpperCase(),
                            activityTypeBg(_a.type),
                            activityTypeText(_a.type)),
                        _chip('⏱ ${_a.duration}', kSlate100, kSlate700),
                        _chip('🕒 ${_a.time}', kBlue50, kBlue700),
                      ],
                    ),
                    const SizedBox(height: 20),

                    _sectionTitle('About'),
                    Text(
                      _a.description,
                      style: const TextStyle(
                          fontSize: 13, color: kSlate700, height: 1.5),
                    ),
                    const SizedBox(height: 20),

                    _sectionTitle('Opening Hours'),
                    Row(
                      children: [
                        const Icon(Icons.access_time,
                            size: 16, color: kBlue600),
                        const SizedBox(width: 8),
                        Text(
                          _a.openingHours,
                          style: const TextStyle(
                            fontSize: 13,
                            color: kSlate700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    _sectionTitle('Dietary Compatibility'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _a.dietary
                          .map((d) => _chip('🍽 $d', kGreen50, kGreen700))
                          .toList(),
                    ),
                    const SizedBox(height: 24),

                    if (widget.onRemove != null)
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Remove from itinerary'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red),
                            padding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () {
                            widget.onRemove!();
                            Navigator.pop(context);
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          t,
          style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: kSlate800),
        ),
      );

  Widget _chip(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
