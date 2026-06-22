import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Factory for the paper-turn page transition used across all routes.
///
/// On entry, the page rotates from +0.07 rad → 0 (like turning a page
/// toward you) with a simultaneous opacity fade. On exit, it rotates
/// 0 → -0.07 rad (page turning away). A `Matrix4` perspective entry is set so
/// the rotation reads as a genuine 3-D tilt, not a flat skew.
///
/// When `MediaQuery.disableAnimationsOf(context)` is true, the transition
/// degrades to a plain `FadeTransition` with no rotation.
CustomTransitionPage<T> paperTurnPage<T>({
  required Widget child,
  required GoRouterState state,
  LocalKey? key,
}) {
  return CustomTransitionPage<T>(
    key: key ?? state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 350),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Respect the system "reduce motion" preference.
      if (MediaQuery.disableAnimationsOf(context)) {
        return FadeTransition(opacity: animation, child: child);
      }

      // Incoming: opacity 0 → 1, rotateY +0.07 → 0.
      final incomingOpacity = animation;

      final incomingRotate = Tween<double>(
        begin: 0.07,
        end: 0.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

      // Outgoing: rotateY 0 → -0.07 (the leaving page turns away).
      final outgoingRotate = Tween<double>(
        begin: 0.0,
        end: -0.07,
      ).animate(
        CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeInCubic,
        ),
      );

      return AnimatedBuilder(
        animation: Listenable.merge([incomingRotate, outgoingRotate]),
        child: child,
        builder: (context, child) {
          final angle = incomingRotate.value + outgoingRotate.value;
          final matrix = Matrix4.identity()
            ..setEntry(3, 2, 0.001) // perspective
            ..rotateY(angle);

          return FadeTransition(
            opacity: incomingOpacity,
            child: Transform(
              transform: matrix,
              alignment: Alignment.center,
              child: child,
            ),
          );
        },
      );
    },
  );
}
