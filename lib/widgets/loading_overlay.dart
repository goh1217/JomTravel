import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';

class TravelLoadingOverlay extends StatefulWidget {
  final bool isVisible;

  const TravelLoadingOverlay({super.key, required this.isVisible});

  @override
  State<TravelLoadingOverlay> createState() => _TravelLoadingOverlayState();
}

class _TravelLoadingOverlayState extends State<TravelLoadingOverlay>
    with TickerProviderStateMixin {
  late AnimationController _bounceController;
  late AnimationController _rotateController;
  late AnimationController _pulseController;

  late Animation<double> _bounceAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<double> _pulseOpacityAnimation;

  int _factIndex = 0;
  int _stepIndex = 0;
  Timer? _timer;

  static const List<String> _funFacts = [
    'Petronas Twin Towers in Kuala Lumpur are the tallest twin towers in the world!',
    'Taman Negara is one of the oldest rainforests in the world, estimated at 130 million years old.',
    'Nasi Lemak is Malaysia\'s beloved national dish, traditionally wrapped in fragrant banana leaves.',
    'The Rafflesia, the world\'s largest flower, grows in the rainforests of Sabah and Sarawak.',
    'The Sarawak Chamber in Mulu National Park is the largest known cave chamber by area in the world.',
    'George Town in Penang is a UNESCO World Heritage site famous for its street art and heritage food.',
    'Mount Kinabalu in Sabah is the tallest peak in Malaysia, standing at 4,095 meters.',
    'Malaysia has over 800 beautiful tropical islands, including Langkawi, Redang, and Perhentian.',
    'The Malayan Tiger, native to Peninsular Malaysia, is an endangered national symbol of strength.',
    'Malaysia\'s multi-cultural heritage means there are major festivals celebrated year-round!',
  ];

  static const List<String> _progressSteps = [
    'Packing virtual bags...',
    'Consulting local travel guides...',
    'Mapping optimal routes...',
    'Clustering nearby attractions...',
    'Arranging food and dining stops...',
    'Verifying operating hours...',
    'Optimizing transport and transit times...',
    'Polishing your personalized daily itinerary...',
  ];

  @override
  void initState() {
    super.initState();

    // Bouncing animation for suitcase/pin
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _bounceAnimation = Tween<double>(begin: 0.0, end: -20.0).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );

    // Continuous rotation for orbiting airplane
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    // Pulse effect for background rings
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _pulseAnimation = Tween<double>(begin: 40.0, end: 120.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    _pulseOpacityAnimation = Tween<double>(begin: 0.6, end: 0.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOut),
    );

    // Timer to rotate facts & steps
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        setState(() {
          _factIndex = (_factIndex + 1) % _funFacts.length;
          _stepIndex = (_stepIndex + 1) % _progressSteps.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _rotateController.dispose();
    _pulseController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible) return const SizedBox.shrink();

    return PopScope(
      canPop: false, // Prevents Android back button from dismissing
      child: Stack(
        children: [
          // Glassmorphic Backdrop
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
              child: Container(
                color: Colors.black.withOpacity(0.75),
              ),
            ),
          ),

          // Central content card
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Animated Cartoon Travel Scene
                  SizedBox(
                    height: 180,
                    width: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Pulsing Ring 1
                        AnimatedBuilder(
                          animation: _pulseAnimation,
                          builder: (context, child) {
                            return Container(
                              width: _pulseAnimation.value,
                              height: _pulseAnimation.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: const Color(0xFF7C3AED).withOpacity(
                                    _pulseOpacityAnimation.value,
                                  ),
                                  width: 2.0,
                                ),
                              ),
                            );
                          },
                        ),

                        // Stationary Globe Circle
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7C3AED), Color(0xFF4F46E5)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF7C3AED).withOpacity(0.5),
                                blurRadius: 15,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.public,
                            color: Colors.white70,
                            size: 50,
                          ),
                        ),

                        // Orbiting Airplane
                        AnimatedBuilder(
                          animation: _rotateController,
                          builder: (context, child) {
                            final angle =
                                _rotateController.value * 2.0 * math.pi;
                            const radius = 65.0;
                            final x = radius * math.cos(angle);
                            final y = radius * math.sin(angle);
                            // Calculate rotation angle for plane icon so it faces direction of flight
                            final planeRotation = angle + math.pi / 2.0;

                            return Transform.translate(
                              offset: Offset(x, y),
                              child: Transform.rotate(
                                angle: planeRotation,
                                child: const Icon(
                                  Icons.flight,
                                  color: Colors.cyanAccent,
                                  size: 26,
                                ),
                              ),
                            );
                          },
                        ),

                        // Bouncing Suitcase / Bag
                        AnimatedBuilder(
                          animation: _bounceAnimation,
                          builder: (context, child) {
                            return Transform.translate(
                              offset: Offset(0, _bounceAnimation.value),
                              child: child,
                            );
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white, width: 2),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(6),
                            child: const Icon(
                              Icons.card_travel,
                              color: Colors.brown,
                              size: 24,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // Progress Label with animated dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.cyanAccent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'JomTravel Planner',
                        style: TextStyle(
                          color: Colors.cyanAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Dynamic Action Sub-step text
                  SizedBox(
                    height: 24,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 500),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.0, 0.3),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        _progressSteps[_stepIndex],
                        key: ValueKey<int>(_stepIndex),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Fun Fact Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.12),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.lightbulb_outline,
                              color: Colors.amber,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'DID YOU KNOW?',
                              style: TextStyle(
                                color: Colors.amber[300],
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 60, // reserve height to avoid layout shift
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 600),
                            transitionBuilder: (child, animation) =>
                                FadeTransition(
                              opacity: animation,
                              child: child,
                            ),
                            child: Align(
                              alignment: Alignment.topLeft,
                              child: Text(
                                _funFacts[_factIndex],
                                key: ValueKey<int>(_factIndex),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  height: 1.4,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
