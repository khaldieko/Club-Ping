import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';
import 'discover_screen.dart';
import 'ping_screen.dart';
import 'profile_screen.dart';

// ─────────────────────────────────────────────────────────
//  MAIN SHELL v4
//  Glass nav bar, 3 tabs, animated tab switching
// ─────────────────────────────────────────────────────────
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0, _prev = 0;

  static const _screens = [DiscoverScreen(), PingScreen(), ProfileScreen()];

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
    ));
    return Scaffold(
      backgroundColor: AppColors.bg,
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) {
          final dir = _idx > _prev ? const Offset(0.05, 0) : const Offset(-0.05, 0);
          return FadeTransition(opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(begin: dir, end: Offset.zero).animate(anim),
              child: child));
        },
        child: KeyedSubtree(key: ValueKey(_idx), child: _screens[_idx]),
      ),
      bottomNavigationBar: GlassNavBar(
        currentIndex: _idx,
        onTap: (i) {
          if (i == _idx) return;
          setState(() { _prev = _idx; _idx = i; });
        },
      ),
    );
  }
}
