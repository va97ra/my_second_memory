import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

/// Бумага шкалы дней и подписи рядом с ней.
class FeedDayRailPaper extends StatelessWidget {
  const FeedDayRailPaper({
    super.key,
    required this.radius,
    required this.elevation,
    required this.child,
  });

  final BorderRadius radius;
  final double elevation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: paperColorOf(context),
      elevation: elevation,
      shadowColor: paperShadowColor(context),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
