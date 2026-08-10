import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import '../widgets/toast_system.dart';
import 'discover_screen.dart';
import 'ping_screen.dart';
import 'profile_screen.dart';

// ─────────────────────────────────────────────────────────
//  MAIN SHELL v3.3
//  - 3 tabs: Discover | Ping | Profile
//  - Flat tab bar — no pill/box container
//    Active tab shows a thin violet line above icon
//  - Settings gear moved to Profile screen top-right
// ─────────────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;
  int _prevIdx = 0;

  static const _screens = [
    DiscoverScreen(),
    PingScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));

    return ToastOverlay(
      child: Scaffold(
        backgroundColor: AppColors.bg,
        extendBody: true,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            final dir = _idx > _prevIdx
                ? const Offset(0.05, 0)
                : const Offset(-0.05, 0);
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(begin: dir, end: Offset.zero)
                    .animate(animation),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(key: ValueKey(_idx), child: _screens[_idx]),
        ),
        bottomNavigationBar: _FlatTabBar(
          currentIndex: _idx,
          onTap: (i) {
            if (i == _idx) return;
            HapticFeedback.selectionClick();
            setState(() { _prevIdx = _idx; _idx = i; });
          },
        ),
      ),
    );
  }
}

// ── Flat tab bar — no pill, just icons + thin active indicator ──
class _FlatTabBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const _FlatTabBar({required this.currentIndex, required this.onTap});

  static const _tabs = [
    (Icons.explore_outlined,       Icons.explore_rounded,  'Discover'),
    (Icons.bolt_outlined,          Icons.bolt_rounded,     'Ping'),
    (Icons.person_outline_rounded, Icons.person_rounded,   'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Container(
      color: AppColors.bg.withValues(alpha: 0.97),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Top border line
        Container(height: 1,
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [
              Colors.transparent,
              Color(0x44A855F7),
              Color(0x44FF3D81),
              Colors.transparent,
            ]),
          )),
        // Tab row
        SizedBox(
          height: 56 + bottomPad,
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final active = currentIndex == i;
              final tab = _tabs[i];
              final hasBadge = i == 1;

              return Expanded(
                child: MicroTapScale(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      // Thin active indicator line at very top
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        height: 2,
                        width: active ? 28 : 0,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: active
                              ? [BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.7),
                                  blurRadius: 8, spreadRadius: 1)]
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Icon with optional badge
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Icon(
                              active ? tab.$2 : tab.$1,
                              key: ValueKey(active),
                              size: 24,
                              color: active
                                  ? AppColors.primary
                                  : AppColors.t3,
                            ),
                          ),
                          if (hasBadge && !active)
                            Positioned(
                              top: -4, right: -6,
                              child: Container(
                                width: 14, height: 14,
                                decoration: BoxDecoration(
                                  gradient: brandGradient,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: AppColors.bg, width: 2)),
                                alignment: Alignment.center,
                                child: Text('1', style: GoogleFonts.outfit(
                                    fontSize: 8,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      // Label
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w400,
                          color: active ? AppColors.primary : AppColors.t3,
                        ),
                        child: Text(tab.$3),
                      ),
                      SizedBox(height: bottomPad),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ]),
    );
  }
}
