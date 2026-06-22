import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Wraps a screen so the system back button (and other PopScope-triggering
/// gestures) navigates to a sensible parent route instead of exiting the
/// app.
///
/// Background: GoRouter's `context.go(path)` REPLACES the active location
/// instead of pushing onto a stack. So when the user deep-links straight
/// to `/journal` (or `context.go('/journal')` swaps the location in
/// place) there is no history to pop — pressing Android back goes
/// straight to the Activity-level back, which closes the app.
///
/// [BackHandler] intercepts the back gesture and calls
/// `context.go(fallbackRoute)` instead, so the user lands on the screen
/// they would expect (e.g., back from `/journal` → `/`).
class BackHandler extends StatelessWidget {
  const BackHandler({
    super.key,
    required this.fallbackRoute,
    required this.child,
  });

  /// Route to navigate to when the system back gesture fires and there's
  /// nothing to pop on the navigator stack. Typically the parent screen.
  final String fallbackRoute;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.go(fallbackRoute);
      },
      child: child,
    );
  }
}
