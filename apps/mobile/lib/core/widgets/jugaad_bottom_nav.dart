import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../localization/app_localizations.dart';
import '../theme/portal_mode.dart';

/// Premium pill-shaped animated bottom navigation bar.
/// Active tab: orange/green pill with white icon + label.
/// Inactive: grey icon only, no label.
class JugaadBottomNav extends ConsumerStatefulWidget {
  final PortalMode mode;
  final int currentIndex;
  final Function(int) onTap;

  const JugaadBottomNav({
    super.key,
    required this.mode,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  ConsumerState<JugaadBottomNav> createState() => _JugaadBottomNavState();
}

class _JugaadBottomNavState extends ConsumerState<JugaadBottomNav>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..forward();
  }

  @override
  void didUpdateWidget(JugaadBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _animController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tr = ref.watch(translationsProvider);
    final isUser = widget.mode == PortalMode.user;
    final activeColor = const Color(0xFF0F172A);
    final inactiveColor = isUser ? const Color(0xFF94A3B8) : const Color(0xFF9CA3AF);

    final List<_NavItem> items = isUser
        ? [
            _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: tr.home),
            _NavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: tr.jobs),
            _NavItem(icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: tr.chat),
            _NavItem(icon: Icons.people_outline_rounded, activeIcon: Icons.people_rounded, label: tr.workers),
            _NavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: tr.profile),
          ]
        : [
            _NavItem(icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded, label: tr.home),
            _NavItem(icon: Icons.assignment_outlined, activeIcon: Icons.assignment_rounded, label: tr.jobs),
            _NavItem(icon: Icons.account_balance_wallet_outlined, activeIcon: Icons.account_balance_wallet_rounded, label: tr.earnings),
            _NavItem(icon: Icons.person_outline_rounded, activeIcon: Icons.person_rounded, label: tr.profile),
          ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: isUser
            ? const [
                BoxShadow(
                  color: Color(0x0A000000),
                  blurRadius: 20,
                  offset: Offset(0, -4),
                )
              ]
            : [],
        border: Border(
          top: BorderSide(
            color: isUser ? const Color(0xFFE2E8F0) : const Color(0xFFEEEEEE),
            width: isUser ? 0.8 : 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isActive = index == widget.currentIndex;

              return Expanded(
                child: GestureDetector(
                  onTap: () => widget.onTap(index),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedBuilder(
                    animation: _animController,
                    builder: (context, child) {
                      final scale = isActive
                          ? Curves.easeOutBack.transform(_animController.value)
                          : 1.0;
                      return Transform.scale(
                        scale: scale.clamp(0.9, 1.1),
                        child: _buildTabItem(
                          item: item,
                          isActive: isActive,
                          activeColor: activeColor,
                          inactiveColor: inactiveColor,
                          isUser: isUser,
                        ),
                      );
                    },
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required _NavItem item,
    required bool isActive,
    required Color activeColor,
    required Color inactiveColor,
    required bool isUser,
  }) {
    if (isUser) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isActive ? item.activeIcon : item.icon,
            color: isActive ? activeColor : inactiveColor,
            size: 23,
          ),
          const SizedBox(height: 3),
          Text(
            item.label,
            style: GoogleFonts.plusJakartaSans(
              color: isActive ? activeColor : inactiveColor,
              fontSize: 10.5,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              letterSpacing: -0.1,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: isActive ? 5 : 0,
            height: isActive ? 5 : 0,
            decoration: BoxDecoration(
              color: activeColor,
              shape: BoxShape.circle,
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          isActive ? item.activeIcon : item.icon,
          color: isActive ? activeColor : inactiveColor,
          size: 23,
        ),
        const SizedBox(height: 3),
        Text(
          item.label,
          style: GoogleFonts.plusJakartaSans(
            color: isActive ? activeColor : inactiveColor,
            fontSize: 10.5,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
            letterSpacing: -0.1,
          ),
        ),
        const SizedBox(height: 3),
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: isActive ? 5 : 0,
          height: isActive ? 5 : 0,
          decoration: BoxDecoration(
            color: activeColor,
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

