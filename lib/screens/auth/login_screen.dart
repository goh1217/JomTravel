import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../models/app_user.dart';
import '../../services/auth_error_messages.dart';
import '../../services/auth_service.dart';
import '../traveler/traveler_shell.dart';
import '../business/business_dashboard_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import 'traveler_register_screen.dart';
import 'business_register_screen.dart';

// ── Local palette (sunset over Langkawi) ──────────────────────────────────────
const _ink = Color(0xFF0B1F1E);
const _deepTeal = Color(0xFF0F3D3A);
const _teal = Color(0xFF115E59);
const _sun = Color(0xFFF6A12B);
const _coral = Color(0xFFEF6F4E);
const _cream = Color(0xFFFFF8EF);
const _mist = Color(0xFFEFE7D9);
const _muted = Color(0xFF6B7B7A);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  bool _obscurePassword = true;
  bool _isLoading = false;

  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
    _emailFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));
  }

  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showSnackBar('Please fill in all fields');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.login(_emailController.text, _passwordController.text);

      if (mounted) {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final userProfile = await authService.getCurrentUserProfile(user.uid);

          if (userProfile != null) {
            authService.setUser(userProfile);

            if (userProfile.isSuspended) {
              await FirebaseAuth.instance.signOut();
              if (mounted) {
                _showSnackBar('Your account has been suspended. Contact support.');
              }
              return;
            }

            if (mounted) {
              if (userProfile.role == 'traveler') {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const TravelerShell()),
                  (route) => false,
                );
              } else if (userProfile.role == 'business_owner') {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const BusinessDashboardScreen()),
                  (route) => false,
                );
              } else if (userProfile.role == 'admin') {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
                  (route) => false,
                );
              }
            }
          } else {
            if (mounted) {
              _showSnackBar('User profile not found. Please contact support.');
              await FirebaseAuth.instance.signOut();
            }
          }
        }
      }
    } catch (e) {
      if (mounted) _showSnackBar(authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final result = await authService.signInWithGoogleInitial();
      if (result == null) return; // cancelled by user

      if (!mounted) return;

      // New user — go to register screen with Google data pre-filled
      if (result['isNewUser'] == true) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => TravelerRegisterScreen(
              googleUid: result['uid'] as String,
              googleName: result['name'] as String,
              googleEmail: result['email'] as String,
            ),
          ),
        );
        return;
      }

      final appUser = result['appUser'] as AppUser?;
      if (appUser == null) return;

      if (appUser.isSuspended) {
        await authService.logout();
        if (mounted) _showSnackBar('Your account has been suspended. Contact support.');
        return;
      }

      if (mounted) {
        if (appUser.role == 'traveler') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const TravelerShell()),
            (route) => false,
          );
        } else if (appUser.role == 'business_owner') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const BusinessDashboardScreen()),
            (route) => false,
          );
        } else if (appUser.role == 'admin') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboardScreen()),
            (route) => false,
          );
        }
      }
    } catch (e) {
      if (mounted) _showSnackBar(authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleForgotPassword() async {
    if (_emailController.text.isEmpty) {
      _showSnackBar('Please enter your email');
      return;
    }

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.resetPassword(_emailController.text);
      if (mounted) {
        _showSnackBar('Password reset email sent. Check your inbox.');
      }
    } catch (e) {
      if (mounted) _showSnackBar(authErrorMessage(e));
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        backgroundColor: _ink,
        content: Text(message, style: const TextStyle(color: _cream)),
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _entrance.dispose();
    super.dispose();
  }

  Widget _staggered({
    required double start,
    required double end,
    required Widget child,
    double yOffset = 28,
  }) {
    final curve = CurvedAnimation(
      parent: _entrance,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (_, c) {
        final t = curve.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * yOffset),
            child: c,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final isLandscape = media.orientation == Orientation.landscape;
    final isCompactHeight = size.height < 640;

    // Hero sizing: cap for tablets/desktop, shrink in landscape, keep room
    // for the form on short viewports.
    final heroHeight = isLandscape || isCompactHeight
        ? math.max(220.0, math.min(size.height * 0.36, 320.0))
        : math.max(260.0, math.min(size.height * 0.42, 420.0));

    // Form card max width (single-column form should never become a banner).
    const cardMaxWidth = 460.0;

    return Scaffold(
      backgroundColor: _cream,
      // Resize for the on-screen keyboard.
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _HeroBackdrop(height: heroHeight),
          SafeArea(
            // Hero contains its own top-safe padding via MediaQuery,
            // so disable SafeArea's top to avoid double padding.
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildBrandHeader(heroHeight, media.viewPadding.top),
                  Transform.translate(
                    offset: const Offset(0, -36),
                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(maxWidth: cardMaxWidth),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildFormCard(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildFooterMark(),
                  SizedBox(height: 24 + media.viewPadding.bottom),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandHeader(double heroHeight, double topInset) {
    return SizedBox(
      height: heroHeight,
      child: Padding(
        // Pad past the notch / status bar on every device.
        padding: EdgeInsets.fromLTRB(24, 20 + topInset, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _staggered(
              start: 0.0,
              end: 0.45,
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _cream.withAlpha(40),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _cream.withAlpha(80)),
                    ),
                    alignment: Alignment.center,
                    child: const Text('✦',
                        style: TextStyle(color: _cream, fontSize: 18)),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'JOMTRAVEL',
                    style: TextStyle(
                      color: _cream.withAlpha(220),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 4.0,
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            _staggered(
              start: 0.10,
              end: 0.55,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RichText(
                  text: const TextSpan(
                    style: TextStyle(
                      fontFamily: 'serif',
                      color: _cream,
                      fontSize: 56,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -1.5,
                    ),
                    children: [
                      TextSpan(text: 'Jom, '),
                      TextSpan(
                        text: 'jalan.',
                        style: TextStyle(color: _sun),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _staggered(
              start: 0.18,
              end: 0.62,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  'Plan smarter trips across Malaysia — from KL hawker crawls to Sabah summits.',
                  style: TextStyle(
                    color: _cream.withAlpha(210),
                    fontSize: 13.5,
                    height: 1.45,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 90),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return _staggered(
      start: 0.25,
      end: 0.85,
      yOffset: 44,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _mist, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: _ink.withAlpha(20),
              blurRadius: 40,
              offset: const Offset(0, 18),
            ),
            BoxShadow(
              color: _sun.withAlpha(28),
              blurRadius: 60,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome back.',
              style: TextStyle(
                fontFamily: 'serif',
                color: _ink,
                fontSize: 30,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pick up where your last trip left off.',
              style: TextStyle(
                color: _muted,
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 26),

            _UnderlineField(
              label: 'EMAIL',
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              controller: _emailController,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 18),
            _UnderlineField(
              label: 'PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              controller: _passwordController,
              focusNode: _passwordFocus,
              obscure: _obscurePassword,
              trailing: GestureDetector(
                onTap: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                child: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: _muted,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap: _handleForgotPassword,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Forgot password?',
                    style: TextStyle(
                      color: _teal,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.dotted,
                      decorationColor: _teal.withAlpha(160),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),

            _PillButton(
              loading: _isLoading,
              onPressed: _isLoading ? null : _handleLogin,
            ),

            const SizedBox(height: 14),
            _GoogleButton(onPressed: _isLoading ? null : _handleGoogleSignIn),
            const SizedBox(height: 26),
            _OrDivider(),
            const SizedBox(height: 18),

            _RegisterTile(
              emoji: '🧭',
              label: 'I\'m a traveler',
              sub: 'Plan trips, save spots',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const TravelerRegisterScreen(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            _RegisterTile(
              emoji: '🏪',
              label: 'I\'m a business owner',
              sub: 'List your venue, reach travelers',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const BusinessRegisterScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooterMark() {
    return _staggered(
      start: 0.55,
      end: 1.0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(width: 18, height: 1, color: _muted.withAlpha(80)),
            const SizedBox(width: 10),
            Text(
              'Made for Malaysia · 🇲🇾',
              style: TextStyle(
                color: _muted.withAlpha(180),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(width: 10),
            Container(width: 18, height: 1, color: _muted.withAlpha(80)),
          ],
        ),
      ),
    );
  }
}

class _HeroBackdrop extends StatelessWidget {
  final double height;
  const _HeroBackdrop({required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height + 30,
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _ink,
                  _deepTeal,
                  _teal,
                  Color(0xFF8E5A2C),
                  _coral,
                ],
                stops: [0.0, 0.30, 0.55, 0.82, 1.0],
              ),
            ),
          ),
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _sun.withAlpha(140),
                    _sun.withAlpha(28),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.6, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: -120,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    _coral.withAlpha(80),
                    _coral.withAlpha(0),
                  ],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ClipPath(
              clipper: _CurveClipper(),
              child: Container(height: 50, color: _cream),
            ),
          ),
        ],
      ),
    );
  }
}

class _CurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final p = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, 28)
      ..quadraticBezierTo(size.width * 0.5, -20, size.width, 28)
      ..lineTo(size.width, size.height)
      ..close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _UnderlineField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;

  const _UnderlineField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    required this.focusNode,
    this.obscure = false,
    this.keyboardType,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final focused = focusNode.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon,
                size: 14, color: focused ? _teal : _muted.withAlpha(180)),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: focused ? _teal : _muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focusNode,
                obscureText: obscure,
                keyboardType: keyboardType,
                cursorColor: _coral,
                style: const TextStyle(
                  fontSize: 16,
                  color: _ink,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(
                    color: _muted.withAlpha(150),
                    fontWeight: FontWeight.w400,
                  ),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: focused ? 2 : 1,
          decoration: BoxDecoration(
            gradient: focused
                ? const LinearGradient(colors: [_teal, _coral, _sun])
                : null,
            color: focused ? null : _mist,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  final bool loading;
  final VoidCallback? onPressed;
  const _PillButton({required this.loading, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              gradient: LinearGradient(
                colors: onPressed == null
                    ? [_muted, _muted]
                    : const [_deepTeal, _ink],
              ),
              boxShadow: onPressed == null
                  ? null
                  : [
                      BoxShadow(
                        color: _ink.withAlpha(60),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(_sun),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Log in',
                          style: TextStyle(
                            color: _cream,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            color: _sun,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_forward_rounded,
                              size: 14, color: _ink),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Container(height: 1, color: _mist)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            'NEW HERE',
            style: TextStyle(
              color: _muted.withAlpha(200),
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 2.4,
            ),
          ),
        ),
        Expanded(child: Container(height: 1, color: _mist)),
      ],
    );
  }
}

class _RegisterTile extends StatelessWidget {
  final String emoji;
  final String label;
  final String sub;
  final VoidCallback onTap;
  const _RegisterTile({
    required this.emoji,
    required this.label,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: _cream,
            border: Border.all(color: _mist, width: 1.4),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFF1DE), Color(0xFFFCE3D1)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(emoji, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sub,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_outward_rounded,
                  size: 16, color: _teal.withAlpha(220)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleButton extends StatelessWidget {
  final VoidCallback? onPressed;
  const _GoogleButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(40),
          onTap: onPressed,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: _mist, width: 1.4),
              boxShadow: [
                BoxShadow(
                  color: _ink.withAlpha(10),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Google 'G' logo using coloured text
                RichText(
                  text: const TextSpan(
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    children: [
                      TextSpan(text: 'G', style: TextStyle(color: Color(0xFF4285F4))),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'Continue with Google',
                  style: TextStyle(
                    color: _ink.withAlpha(200),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
