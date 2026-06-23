import 'package:flutter/material.dart';
import '../../data/malaysia_data.dart';
import '../../widgets/logout_action.dart';
import 'traveler_home_screen.dart';
import 'plan_trip_screen.dart';
import 'community_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';

class TravelerShell extends StatefulWidget {
  const TravelerShell({super.key});

  @override
  State<TravelerShell> createState() => _TravelerShellState();
}

class _TravelerShellState extends State<TravelerShell> {
  int _currentIndex = 0;

  static const _screens = <Widget>[
    TravelerHomeScreen(),
    CommunityScreen(),
    PlanTripScreen(),
    WishlistScreen(),
    ProfileScreen(),
  ];

  static const _titles = <String>[
    'Home',
    'Community',
    'Plan Trip',
    'Wishlist',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex]),
        backgroundColor: Colors.white,
        foregroundColor: kSlate800,
        elevation: 1,
        actions: const [LogoutAction()],
      ),
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: _TravelerNavBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

class _TravelerNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _TravelerNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Color(0x14000000),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            _NavItem(
              index: 0,
              currentIndex: currentIndex,
              icon: Icons.home_outlined,
              activeIcon: Icons.home,
              label: 'Home',
              onTap: onTap,
            ),
            _NavItem(
              index: 1,
              currentIndex: currentIndex,
              icon: Icons.people_outline,
              activeIcon: Icons.people,
              label: 'Community',
              onTap: onTap,
            ),
            _PlanNavItem(selected: currentIndex == 2, onTap: () => onTap(2)),
            _NavItem(
              index: 3,
              currentIndex: currentIndex,
              icon: Icons.bookmark_border,
              activeIcon: Icons.bookmark,
              label: 'Wishlist',
              onTap: onTap,
            ),
            _NavItem(
              index: 4,
              currentIndex: currentIndex,
              icon: Icons.person_outline,
              activeIcon: Icons.person,
              label: 'Profile',
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final int index;
  final int currentIndex;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final ValueChanged<int> onTap;

  const _NavItem({
    required this.index,
    required this.currentIndex,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = currentIndex == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onTap(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 22,
                color: selected ? kBlue600 : kSlate400,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? kBlue600 : kSlate400,
                  fontSize: 10,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanNavItem extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;

  const _PlanNavItem({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? kBlue700 : kBlue600,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: kBlue600.withAlpha(selected ? 90 : 55),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_location_alt, size: 22, color: Colors.white),
              SizedBox(height: 2),
              Text(
                'Plan',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
