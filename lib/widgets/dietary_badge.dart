import 'package:flutter/material.dart';

/// Reusable badge that displays the user's dietary preference.
///
/// Use [compact] = true for smaller pill chips.
/// Use [onDark] = true when placed on a dark/gradient background.
class DietaryBadge extends StatelessWidget {
  final String dietary;
  final bool compact;
  final bool onDark;

  const DietaryBadge({
    super.key,
    required this.dietary,
    this.compact = false,
    this.onDark = false,
  });

  static String emojiFor(String diet) {
    switch (diet.toLowerCase()) {
      case 'halal':
        return '🕌';
      case 'vegetarian':
        return '🥗';
      case 'vegan':
        return '🌱';
      case 'gluten-free':
        return '🌾';
      default:
        return '🍽️';
    }
  }

  static Color _textColor(String diet) {
    switch (diet.toLowerCase()) {
      case 'halal':
        return const Color(0xFF059669);
      case 'vegetarian':
        return const Color(0xFF16A34A);
      case 'vegan':
        return const Color(0xFF15803D);
      case 'gluten-free':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFF6B7280);
    }
  }

  static Color _bgColor(String diet) {
    switch (diet.toLowerCase()) {
      case 'halal':
        return const Color(0xFFD1FAE5);
      case 'vegetarian':
        return const Color(0xFFDCFCE7);
      case 'vegan':
        return const Color(0xFFBBF7D0);
      case 'gluten-free':
        return const Color(0xFFFEF3C7);
      default:
        return const Color(0xFFF3F4F6);
    }
  }

  static Color _borderColor(String diet) => _textColor(diet).withAlpha(80);

  @override
  Widget build(BuildContext context) {
    final emoji = emojiFor(dietary);
    final fontSize = compact ? 10.0 : 12.0;
    final emojiSize = compact ? 10.0 : 13.0;
    final hPad = compact ? 8.0 : 12.0;
    final vPad = compact ? 3.0 : 6.0;
    final spacing = compact ? 3.0 : 6.0;

    if (onDark) {
      return Container(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(38),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withAlpha(80)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: TextStyle(fontSize: emojiSize)),
            SizedBox(width: spacing),
            Text(
              dietary,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
      decoration: BoxDecoration(
        color: _bgColor(dietary),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor(dietary)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: TextStyle(fontSize: emojiSize)),
          SizedBox(width: spacing),
          Text(
            dietary,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              color: _textColor(dietary),
            ),
          ),
        ],
      ),
    );
  }
}
