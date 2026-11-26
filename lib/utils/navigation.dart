import 'package:material_ui/material_ui.dart';

/// Shared fade + scale page route used for navigating to prayer detail.
Route<T> fadeScaleRoute<T>(
  Widget page, {
  Duration duration = const Duration(milliseconds: 300),
}) {
  return PageRouteBuilder<T>(
    pageBuilder: (context, a1, a2) => page,
    transitionsBuilder: (context, animation, a2, child) {
      return FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.95, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          ),
          child: child,
        ),
      );
    },
    transitionDuration: duration,
    reverseTransitionDuration: Duration.zero,
  );
}

/// Instant page route (no animation) used for category switching.
Route<T> instantRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, _, _) => page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}
