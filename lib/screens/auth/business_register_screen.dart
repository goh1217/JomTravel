import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_error_messages.dart';
import '../../services/auth_service.dart';
import '../business/business_dashboard_screen.dart';
import 'login_screen.dart';

// ── Palette ───────────────────────────────────────────────────────────────────
const _ink = Color(0xFF0B1F1E);
const _deepTeal = Color(0xFF0F3D3A);
const _teal = Color(0xFF115E59);
const _sun = Color(0xFFF6A12B);
const _coral = Color(0xFFEF6F4E);
const _cream = Color(0xFFFFF8EF);
const _mist = Color(0xFFEFE7D9);
const _muted = Color(0xFF6B7B7A);

class BusinessRegisterScreen extends StatefulWidget {
  const BusinessRegisterScreen({super.key});

  @override
  State<BusinessRegisterScreen> createState() => _BusinessRegisterScreenState();
}

class _BusinessRegisterScreenState extends State<BusinessRegisterScreen>
    with SingleTickerProviderStateMixin {
  final _ownerNameController = TextEditingController();
  final _businessNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _ownerFocus = FocusNode();
  final _bizFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;

  String _selectedBusinessType = 'Restaurant';
  String _selectedState = 'Selangor';

  late final AnimationController _entrance;

  final List<String> _businessTypes = [
    'Restaurant', 'Hotel', 'Homestay', 'Tourist Attraction', 'Cafe', 'Others',
  ];

  final List<String> _malaysianStates = [
    'Johor', 'Kedah', 'Kelantan', 'Kuala Lumpur', 'Labuan', 'Malacca',
    'Negeri Sembilan', 'Pahang', 'Penang', 'Perak', 'Perlis', 'Putrajaya',
    'Sabah', 'Sarawak', 'Selangor', 'Terengganu',
  ];

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    for (final fn in [_ownerFocus, _bizFocus, _emailFocus, _passwordFocus, _confirmFocus]) {
      fn.addListener(() => setState(() {}));
    }
  }

  bool _isValidEmail(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

  Future<void> _handleRegister() async {
    if (_ownerNameController.text.isEmpty ||
        _businessNameController.text.isEmpty ||
        _emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _confirmPasswordController.text.isEmpty) {
      _showSnackBar('All fields are required');
      return;
    }
    if (!_isValidEmail(_emailController.text)) {
      _showSnackBar('Please enter a valid email');
      return;
    }
    if (_passwordController.text.length < 6) {
      _showSnackBar('Password must be at least 6 characters');
      return;
    }
    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackBar('Passwords do not match');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.registerBusiness(
        ownerName: _ownerNameController.text,
        businessName: _businessNameController.text,
        businessType: _selectedBusinessType,
        state: _selectedState,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (mounted) {
        _showSnackBar('Registration submitted — awaiting approval.');
        await Future.delayed(const Duration(milliseconds: 300));
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const BusinessDashboardScreen()),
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
    _ownerNameController.dispose();
    _businessNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _ownerFocus.dispose();
    _bizFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _entrance.dispose();
    super.dispose();
  }

  Widget _fade({required double start, required double end, required Widget child}) {
    final curve = CurvedAnimation(
      parent: _entrance,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return AnimatedBuilder(
      animation: curve,
      builder: (_, c) => Opacity(
        opacity: curve.value,
        child: Transform.translate(offset: Offset(0, (1 - curve.value) * 20), child: c),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final heroHeight = math.max(200.0, math.min(media.size.height * 0.30, 280.0));
    const cardMaxWidth = 460.0;

    return Scaffold(
      backgroundColor: _cream,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _BizHero(height: heroHeight),
          SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildBrandHeader(heroHeight, media.viewPadding.top),
                  Transform.translate(
                    offset: const Offset(0, -32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: cardMaxWidth),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: _buildFormCard(),
                        ),
                      ),
                    ),
                  ),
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
        padding: EdgeInsets.fromLTRB(24, 16 + topInset, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fade(
              start: 0.0, end: 0.4,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: _cream.withAlpha(40),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _cream.withAlpha(80)),
                  ),
                  child: const Icon(Icons.chevron_left, color: _cream, size: 22),
                ),
              ),
            ),
            const Spacer(),
            _fade(
              start: 0.1, end: 0.55,
              child: RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontFamily: 'serif',
                    color: _cream,
                    fontSize: 40,
                    height: 1.05,
                    fontWeight: FontWeight.w700,
                    fontStyle: FontStyle.italic,
                    letterSpacing: -1.0,
                  ),
                  children: [
                    TextSpan(text: 'Grow your '),
                    TextSpan(text: 'business.', style: TextStyle(color: _sun)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            _fade(
              start: 0.2, end: 0.6,
              child: Text(
                'List your venue — reach thousands of travelers.',
                style: TextStyle(color: _cream.withAlpha(200), fontSize: 12.5, height: 1.4),
              ),
            ),
            const SizedBox(height: 56),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return _fade(
      start: 0.25, end: 0.85,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: _cream,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _mist, width: 1.2),
          boxShadow: [
            BoxShadow(color: _ink.withAlpha(20), blurRadius: 40, offset: const Offset(0, 18)),
            BoxShadow(color: _sun.withAlpha(24), blurRadius: 60, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Business account',
              style: TextStyle(
                fontFamily: 'serif',
                color: _ink,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Your listing will be reviewed before going live.',
              style: TextStyle(color: _muted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 24),

            _BizField(
              label: 'OWNER FULL NAME',
              hint: 'Your legal name',
              icon: Icons.person_outline_rounded,
              controller: _ownerNameController,
              focusNode: _ownerFocus,
            ),
            const SizedBox(height: 16),
            _BizField(
              label: 'BUSINESS NAME',
              hint: 'Name customers will see',
              icon: Icons.storefront_outlined,
              controller: _businessNameController,
              focusNode: _bizFocus,
            ),
            const SizedBox(height: 18),

            _BizDropdown<String>(
              label: 'BUSINESS TYPE',
              icon: Icons.category_outlined,
              value: _selectedBusinessType,
              items: _businessTypes,
              onChanged: (v) => setState(() => _selectedBusinessType = v!),
            ),
            const SizedBox(height: 16),
            _BizDropdown<String>(
              label: 'STATE',
              icon: Icons.location_on_outlined,
              value: _selectedState,
              items: _malaysianStates,
              onChanged: (v) => setState(() => _selectedState = v!),
            ),
            const SizedBox(height: 16),

            _BizField(
              label: 'EMAIL',
              hint: 'business@example.com',
              icon: Icons.mail_outline_rounded,
              controller: _emailController,
              focusNode: _emailFocus,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            _BizField(
              label: 'PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              controller: _passwordController,
              focusNode: _passwordFocus,
              obscure: _obscurePassword,
              trailing: GestureDetector(
                onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                child: Icon(
                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 17, color: _muted,
                ),
              ),
            ),
            const SizedBox(height: 16),
            _BizField(
              label: 'CONFIRM PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              controller: _confirmPasswordController,
              focusNode: _confirmFocus,
              obscure: _obscureConfirm,
              trailing: GestureDetector(
                onTap: () => setState(() => _obscureConfirm = !_obscureConfirm),
                child: Icon(
                  _obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  size: 17, color: _muted,
                ),
              ),
            ),
            const SizedBox(height: 28),

            _RegBtn(loading: _isLoading, label: 'Register business', onPressed: _isLoading ? null : _handleRegister),

            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Already registered? ', style: TextStyle(color: _muted, fontSize: 12)),
                GestureDetector(
                  onTap: () => Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  ),
                  child: const Text(
                    'Log in',
                    style: TextStyle(
                      color: _teal, fontSize: 12, fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                      decorationStyle: TextDecorationStyle.dotted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Hero ──────────────────────────────────────────────────────────────────────

class _BizHero extends StatelessWidget {
  final double height;
  const _BizHero({required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height + 30,
      child: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [_ink, _deepTeal, Color(0xFF1A5276), Color(0xFF6E3E1F), _coral],
                stops: [0.0, 0.28, 0.55, 0.80, 1.0],
              ),
            ),
          ),
          Positioned(
            top: -70, left: -70,
            child: Container(
              width: 200, height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [_sun.withAlpha(90), Colors.transparent],
                  stops: const [0.0, 1.0],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: ClipPath(
              clipper: _BizCurveClip(),
              child: Container(height: 44, color: _cream),
            ),
          ),
        ],
      ),
    );
  }
}

class _BizCurveClip extends CustomClipper<Path> {
  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, size.height)
    ..lineTo(0, 24)
    ..quadraticBezierTo(size.width * 0.5, -18, size.width, 24)
    ..lineTo(size.width, size.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> old) => false;
}

// ── Field widgets ─────────────────────────────────────────────────────────────

class _BizField extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;

  const _BizField({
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
            Icon(icon, size: 13, color: focused ? _teal : _muted.withAlpha(180)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: focused ? _teal : _muted,
                fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 2.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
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
                style: const TextStyle(fontSize: 15, color: _ink, fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: TextStyle(color: _muted.withAlpha(140), fontWeight: FontWeight.w400),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 7),
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        const SizedBox(height: 3),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          height: focused ? 2 : 1,
          decoration: BoxDecoration(
            gradient: focused ? const LinearGradient(colors: [_teal, _coral, _sun]) : null,
            color: focused ? null : _mist,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

class _BizDropdown<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T value;
  final List<T> items;
  final ValueChanged<T?> onChanged;

  const _BizDropdown({
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: _muted.withAlpha(180)),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: _muted, fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 2.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            isExpanded: true,
            isDense: true,
            style: const TextStyle(fontSize: 15, color: _ink, fontWeight: FontWeight.w500),
            dropdownColor: _cream,
            icon: const Icon(Icons.expand_more_rounded, size: 18, color: _muted),
            onChanged: onChanged,
            items: items
                .map((item) => DropdownMenuItem<T>(
                      value: item,
                      child: Text(item.toString()),
                    ))
                .toList(),
          ),
        ),
        Container(height: 1, color: _mist),
      ],
    );
  }
}

class _RegBtn extends StatelessWidget {
  final bool loading;
  final String label;
  final VoidCallback? onPressed;
  const _RegBtn({required this.loading, required this.label, required this.onPressed});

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
                colors: onPressed == null ? [_muted, _muted] : const [_deepTeal, _ink],
              ),
              boxShadow: onPressed == null
                  ? null
                  : [BoxShadow(color: _ink.withAlpha(55), blurRadius: 16, offset: const Offset(0, 7))],
            ),
            child: Center(
              child: loading
                  ? const SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(_sun),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            color: _cream, fontSize: 14.5,
                            fontWeight: FontWeight.w600, letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 22, height: 22,
                          decoration: const BoxDecoration(color: _sun, shape: BoxShape.circle),
                          child: const Icon(Icons.arrow_forward_rounded, size: 13, color: _ink),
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
