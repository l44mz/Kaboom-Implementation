import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// How long a page takes to appear, and to go away when going back.
const pageEnterDuration = Duration(milliseconds: 300);
const pageExitDuration = Duration(milliseconds: 250);

/// The same smooth change for every page, on the phone and on the website:
/// the new page fades in while growing a little (96% to 100%), the page it covers
/// fades out a little. Before, each platform used its own default (a zoom on
/// Android and Windows, a slide on iPhone), which felt jumpy.
///
/// A "page" here is what GoRouter puts on the screen for one route.
CustomTransitionPage<void> fadeThroughPage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    // The key tells Flutter when it is a different page, so it animates.
    key: state.pageKey,
    child: child,
    transitionDuration: pageEnterDuration,
    reverseTransitionDuration: pageExitDuration,
    transitionsBuilder: fadeThroughTransition,
  );
}

/// [animation] runs 0 to 1 while this page comes in (and 1 to 0 when it leaves).
/// [secondaryAnimation] runs 0 to 1 while another page comes in on top of it.
Widget fadeThroughTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final enter = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  // The page underneath dims a bit as the new one arrives.
  final cover = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOut);

  return FadeTransition(
    opacity: Tween<double>(begin: 1, end: 0.6).animate(cover),
    child: FadeTransition(
      opacity: enter,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(enter),
        child: child,
      ),
    ),
  );
}
