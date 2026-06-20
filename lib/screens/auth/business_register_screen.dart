import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/auth_error_messages.dart';
import '../../services/auth_service.dart';
import '../business/business_dashboard_screen.dart';
import 'login_screen.dart';

const _ink = Color(0xFF0B1F1E);
const _deepTeal = Color(0xFF0F3D3A);
const _sun = Color(0xFFF6A12B);
const _coral = Color(0xFFEF6F4E);
const _cream = Color(0xFFFFF8EF);
const _mist = Color(0xFFEFE7D9);
const _muted = Color(0xFF6B7B7A);
const _warmGold = Color(0xFFD97706);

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

  String _selectedBusinessType = 'Restaurant';
  String _selectedState = 'Selangor';
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  late final AnimationController _entrance;

  final List<String> _businessTypes = [
    'Restaurant',
    'Hotel',
    'Homestay',
    'Tourist Attraction',
    'Cafe',
    'Others',
  ];

  final List<String> _malaysianStates = [
    'Johor',
    'Kedah',
    'Kelantan',
    'Kuala Lumpur',
    'Labuan',
    'Malacca',
    'Negeri Sembilan',
    'Pahang',
    'Penang',
    'Perak',
    'Perlis',
    'Putrajaya',
    'Sabah',
    'Sarawak',
    'Selangor',
    'Terengganu',
  ];

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _businessNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _entrance.dispose();
    super.dispose();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);
  }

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
        _showSnackBar('Account created! Add your first listing to get started.');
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

    final heroHeight = isLandscape || isCompactHeight
        ? math.max(180.0, math.min(size.height * 0.28, 240.0))
        : math.max(220.0, math.min(size.height * 0.35, 340.0));

    const cardMaxWidth = 460.0;

    return Scaffold(
      backgroundColor: _cream,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          _HeroBackdrop(
            height: heroHeight,
            gradientColors: const [
              _ink,
              _deepTeal,
              Color(0xFF1E3A8A), // deep business blue
              _coral,
              _warmGold,
            ],
            circleColor1: _coral,
            circleColor2: _warmGold,
          ),
          SafeArea(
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
                        constraints: const BoxConstraints(
                          maxWidth: cardMaxWidth,
                        ),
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
        padding: EdgeInsets.fromLTRB(24, 20 + topInset, 24, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _staggered(
              start: 0.0,
              end: 0.45,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: _cream.withAlpha(40),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _cream.withAlpha(80)),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: _cream,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                      fontSize: 44,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      letterSpacing: -1.2,
                    ),
                    children: [
                      TextSpan(text: 'Grow '),
                      TextSpan(
                        text: 'local.',
                        style: TextStyle(color: _coral),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _staggered(
              start: 0.18,
              end: 0.62,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  'Register as a business owner to list your venue, offer unique local activities, and reach global travelers.',
                  style: TextStyle(
                    color: _cream.withAlpha(210),
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 50),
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
              color: _coral.withAlpha(20),
              blurRadius: 60,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Partner Registration.',
              style: TextStyle(
                fontFamily: 'serif',
                color: _ink,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.6,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Register your business venue.',
              style: TextStyle(color: _muted, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 24),

            _UnderlineTextField(
              label: 'OWNER FULL NAME',
              hint: 'Tan Kah Kee',
              icon: Icons.person_outline_rounded,
              controller: _ownerNameController,
              activeColor: _deepTeal,
            ),
            const SizedBox(height: 18),

            _UnderlineTextField(
              label: 'BUSINESS NAME',
              hint: 'Langkawi Bistro & Resort',
              icon: Icons.business_outlined,
              controller: _businessNameController,
              activeColor: _deepTeal,
            ),
            const SizedBox(height: 18),

            _UnderlineDropdownField<String>(
              label: 'BUSINESS TYPE',
              icon: Icons.category_outlined,
              value: _selectedBusinessType,
              items: _businessTypes,
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedBusinessType = val);
                }
              },
              itemToString: (v) => v,
              activeColor: _deepTeal,
            ),
            const SizedBox(height: 18),

            _UnderlineDropdownField<String>(
              label: 'STATE',
              icon: Icons.location_on_outlined,
              value: _selectedState,
              items: _malaysianStates,
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedState = val);
                }
              },
              itemToString: (v) => v,
              activeColor: _deepTeal,
            ),
            const SizedBox(height: 18),

            _UnderlineTextField(
              label: 'EMAIL',
              hint: 'partner@example.com',
              icon: Icons.mail_outline_rounded,
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              activeColor: _deepTeal,
            ),
            const SizedBox(height: 18),

            _UnderlineTextField(
              label: 'PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              controller: _passwordController,
              obscure: _obscurePassword,
              activeColor: _deepTeal,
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
            const SizedBox(height: 18),

            _UnderlineTextField(
              label: 'CONFIRM PASSWORD',
              hint: '••••••••',
              icon: Icons.lock_outline_rounded,
              controller: _confirmPasswordController,
              obscure: _obscureConfirmPassword,
              activeColor: _deepTeal,
              trailing: GestureDetector(
                onTap: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
                child: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: _muted,
                ),
              ),
            ),
            const SizedBox(height: 26),

            _PillButton(
              label: 'Register Venue',
              loading: _isLoading,
              activeColor: _deepTeal,
              iconCircleColor: _coral,
              onPressed: _isLoading ? null : _handleRegister,
            ),

            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  "Already have an account? ",
                  style: TextStyle(color: _muted, fontSize: 13),
                ),
                GestureDetector(
                  onTap: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  },
                  child: const Text(
                    'Log in',
                    style: TextStyle(
                      color: _deepTeal,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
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
  final List<Color> gradientColors;
  final Color circleColor1;
  final Color circleColor2;

  const _HeroBackdrop({
    required this.height,
    required this.gradientColors,
    required this.circleColor1,
    required this.circleColor2,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height + 30,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
                stops: const [0.0, 0.30, 0.55, 0.82, 1.0],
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
                    circleColor1.withAlpha(140),
                    circleColor1.withAlpha(28),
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
                    circleColor2.withAlpha(80),
                    circleColor2.withAlpha(0),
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

class _UnderlineTextField extends StatefulWidget {
  final String label;
  final String hint;
  final IconData icon;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final Widget? trailing;
  final Color activeColor;

  const _UnderlineTextField({
    required this.label,
    required this.hint,
    required this.icon,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.trailing,
    required this.activeColor,
  });

  @override
  State<_UnderlineTextField> createState() => _UnderlineTextFieldState();
}

class _UnderlineTextFieldState extends State<_UnderlineTextField> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focusNode.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              widget.icon,
              size: 14,
              color: focused ? widget.activeColor : _muted.withAlpha(180),
            ),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: TextStyle(
                color: focused ? widget.activeColor : _muted,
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
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: widget.obscure,
                keyboardType: widget.keyboardType,
                cursorColor: widget.activeColor,
                style: const TextStyle(
                  fontSize: 15,
                  color: _ink,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: widget.hint,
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
            if (widget.trailing != null) widget.trailing!,
          ],
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: focused ? 2 : 1,
          decoration: BoxDecoration(
            gradient: focused
                ? LinearGradient(colors: [widget.activeColor, _coral, _sun])
                : null,
            color: focused ? null : _mist,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    );
  }
}

class _UnderlineDropdownField<T> extends StatefulWidget {
  final String label;
  final IconData icon;
  final T value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) itemToString;
  final Color activeColor;

  const _UnderlineDropdownField({
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.itemToString,
    required this.activeColor,
  });

  @override
  State<_UnderlineDropdownField<T>> createState() =>
      _UnderlineDropdownFieldState<T>();
}

class _UnderlineDropdownFieldState<T>
    extends State<_UnderlineDropdownField<T>> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focusNode.hasFocus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              widget.icon,
              size: 14,
              color: focused ? widget.activeColor : _muted.withAlpha(180),
            ),
            const SizedBox(width: 6),
            Text(
              widget.label,
              style: TextStyle(
                color: focused ? widget.activeColor : _muted,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        DropdownButtonHideUnderline(
          child: DropdownButtonFormField<T>(
            initialValue: widget.value,
            focusNode: _focusNode,
            onChanged: widget.onChanged,
            icon: Icon(
              Icons.arrow_drop_down,
              color: focused ? widget.activeColor : _muted,
            ),
            style: const TextStyle(
              fontSize: 15,
              color: _ink,
              fontWeight: FontWeight.w500,
            ),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
              border: InputBorder.none,
            ),
            dropdownColor: _cream,
            items: widget.items.map((item) {
              return DropdownMenuItem<T>(
                value: item,
                child: Text(
                  widget.itemToString(item),
                  style: const TextStyle(
                    fontSize: 15,
                    color: _ink,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          height: focused ? 2 : 1,
          decoration: BoxDecoration(
            gradient: focused
                ? LinearGradient(colors: [widget.activeColor, _coral, _sun])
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
  final String label;
  final bool loading;
  final Color activeColor;
  final Color iconCircleColor;
  final VoidCallback? onPressed;

  const _PillButton({
    required this.label,
    required this.loading,
    required this.activeColor,
    required this.iconCircleColor,
    required this.onPressed,
  });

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
                    : [activeColor, _ink],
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
                        Text(
                          label,
                          style: const TextStyle(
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
                          decoration: BoxDecoration(
                            color: iconCircleColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: _ink,
                          ),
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
