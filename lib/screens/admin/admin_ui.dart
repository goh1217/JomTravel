import 'package:flutter/material.dart';

import '../../data/malaysia_data.dart';

/// Shared visual language for the JomTravel admin console.
///
/// One ocean-blue brand colour, soft slate surfaces, rounded geometry and a
/// single elevation token keep every admin screen (dashboard, reports, users,
/// businesses, settings) feeling like one product.

const kAdminPrimary = Color(0xFF1B6CA8);
const kAdminPrimaryDark = Color(0xFF0F4D78);

const kAdminCardShadow = BoxShadow(
  color: Color(0x0F0F172A),
  blurRadius: 22,
  offset: Offset(0, 10),
);

/// Floating, colour-coded snackbar with an icon.
void adminToast(BuildContext context, String msg, {bool good = true}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: good ? kGreen600 : kRed600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(
              good ? Icons.check_circle_outline : Icons.error_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
      ),
    );
}

/// White, flat admin app-bar with a hairline bottom border.
PreferredSizeWidget adminAppBar(String title, {List<Widget>? actions}) {
  return AppBar(
    title: Text(title),
    centerTitle: true,
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    foregroundColor: kSlate800,
    elevation: 0,
    actions: actions,
    shape: const Border(bottom: BorderSide(color: kSlate200)),
  );
}

/// Uppercase micro label that opens a section.
class AdminSectionLabel extends StatelessWidget {
  final String text;
  final EdgeInsetsGeometry padding;
  const AdminSectionLabel(
    this.text, {
    super.key,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 10),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
          color: kSlate500,
        ),
      ),
    );
  }
}

/// Small tinted pill (status / role / tag).
class AdminPill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color fg;
  final Color bg;
  const AdminPill({
    super.key,
    this.icon,
    required this.label,
    required this.fg,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Plain white surface with the console's border + shadow tokens.
class AdminCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? border;
  const AdminCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: border ?? kSlate100),
    );
    return Material(
      color: Colors.white,
      shape: shape,
      shadowColor: const Color(0x0F0F172A),
      elevation: 6,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

/// Rich navigation row: tinted icon tile, title, subtitle, chevron.
class AdminActionRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;
  const AdminActionRow({
    super.key,
    required this.icon,
    required this.color,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: kSlate800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12.5, color: kSlate500),
                ),
              ],
            ),
          ),
          trailing ??
              const Icon(Icons.chevron_right, color: kSlate300, size: 22),
        ],
      ),
    );
  }
}

/// Centres + width-clamps page content so wide web layouts stay readable.
class AdminPage extends StatelessWidget {
  final Widget child;
  const AdminPage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: child,
      ),
    );
  }
}
