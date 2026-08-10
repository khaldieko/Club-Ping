import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

// ─────────────────────────────────────────────────────────
//  IN-APP TOAST NOTIFICATION SYSTEM
//  Usage:
//    ToastManager.of(context).show(ClubToast(...));
//  Or globally:
//    AppToasts.show(context, message: '...', type: ToastType.match);
// ─────────────────────────────────────────────────────────

enum ToastType { match, message, nearby, vip, system }

class ClubToast {
  final String title;
  final String? subtitle;
  final ToastType type;
  final VoidCallback? onTap;
  final Duration duration;

  const ClubToast({
    required this.title,
    this.subtitle,
    this.type = ToastType.system,
    this.onTap,
    this.duration = const Duration(seconds: 3),
  });
}

extension ToastTypeX on ToastType {
  Color get color {
    switch (this) {
      case ToastType.match:   return AppColors.magenta;
      case ToastType.message: return AppColors.cyan;
      case ToastType.nearby:  return AppColors.violet;
      case ToastType.vip:     return const Color(0xFFFFD700);
      case ToastType.system:  return AppColors.like;
    }
  }

  IconData get icon {
    switch (this) {
      case ToastType.match:   return Icons.favorite_rounded;
      case ToastType.message: return Icons.chat_bubble_rounded;
      case ToastType.nearby:  return Icons.near_me_rounded;
      case ToastType.vip:     return Icons.star_rounded;
      case ToastType.system:  return Icons.info_rounded;
    }
  }
}

// ── Toast overlay wrapper — wrap MaterialApp body with this
class ToastOverlay extends StatefulWidget {
  final Widget child;
  const ToastOverlay({super.key, required this.child});

  @override
  State<ToastOverlay> createState() => ToastOverlayState();

  static ToastOverlayState of(BuildContext context) {
    return context.findAncestorStateOfType<ToastOverlayState>()!;
  }
}

class ToastOverlayState extends State<ToastOverlay> {
  final List<_ActiveToast> _toasts = [];
  int _nextId = 0;

  void show(ClubToast toast) {
    final id = _nextId++;
    setState(() => _toasts.add(_ActiveToast(id: id, toast: toast)));
    Future.delayed(toast.duration, () {
      if (mounted) setState(() => _toasts.removeWhere((t) => t.id == id));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      widget.child,
      // Toast stack at top
      Positioned(
        top: MediaQuery.of(context).padding.top + 8,
        left: 14, right: 14,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _toasts.map((t) => _ToastWidget(
            key: ValueKey(t.id),
            toast: t.toast,
            onDismiss: () => setState(() =>
                _toasts.removeWhere((x) => x.id == t.id)),
          )).toList(),
        ),
      ),
    ]);
  }
}

class _ActiveToast {
  final int id;
  final ClubToast toast;
  _ActiveToast({required this.id, required this.toast});
}

// ── Individual toast widget ────────────────────────────────
class _ToastWidget extends StatefulWidget {
  final ClubToast toast;
  final VoidCallback onDismiss;
  const _ToastWidget({super.key, required this.toast, required this.onDismiss});

  @override
  State<_ToastWidget> createState() => _ToastWidgetState();
}

class _ToastWidgetState extends State<_ToastWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 340));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, -1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final color = widget.toast.type.color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: GestureDetector(
            onTap: widget.toast.onTap,
            onHorizontalDragEnd: (d) {
              if (d.primaryVelocity!.abs() > 200) widget.onDismiss();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.97),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
                boxShadow: [
                  BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 20, offset: const Offset(0, 4)),
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 30, offset: const Offset(0, 8)),
                ],
              ),
              child: Row(children: [
                // Icon
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(widget.toast.type.icon, color: color, size: 18),
                ),
                const SizedBox(width: 12),
                // Text
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.toast.title, style: GoogleFonts.nunito(
                        fontSize: 14, fontWeight: FontWeight.w700,
                        color: AppColors.t1)),
                    if (widget.toast.subtitle != null)
                      Text(widget.toast.subtitle!, style: GoogleFonts.nunito(
                          fontSize: 12, color: AppColors.t2)),
                  ],
                )),
                // Dismiss
                GestureDetector(
                  onTap: widget.onDismiss,
                  child: const Icon(Icons.close_rounded, color: AppColors.t3, size: 16),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Convenience helper ─────────────────────────────────────
class AppToasts {
  static void show(
    BuildContext context, {
    required String title,
    String? subtitle,
    ToastType type = ToastType.system,
    VoidCallback? onTap,
  }) {
    try {
      ToastOverlay.of(context).show(ClubToast(
        title: title, subtitle: subtitle, type: type, onTap: onTap));
    } catch (_) {
      // Overlay not found — show snackbar fallback
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(title, style: GoogleFonts.nunito(color: Colors.white)),
            backgroundColor: AppColors.surface,
            duration: const Duration(seconds: 3)),
      );
    }
  }

  static void showMatch(BuildContext context, String name) {
    show(context,
      title: "It's a Ping! 🎉",
      subtitle: 'You and $name matched — say hi!',
      type: ToastType.match,
    );
  }

  static void showMessage(BuildContext context, String from, String preview) {
    show(context,
      title: 'New message from $from',
      subtitle: preview,
      type: ToastType.message,
    );
  }

  static void showNearby(BuildContext context, String name) {
    show(context,
      title: '$name is nearby',
      subtitle: 'Less than 10m from you right now',
      type: ToastType.nearby,
    );
  }
}
