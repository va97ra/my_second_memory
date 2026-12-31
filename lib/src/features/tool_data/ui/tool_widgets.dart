import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';

import 'calculation_name_dialog.dart';

class ToolPageFrame extends StatelessWidget {
  const ToolPageFrame({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) => WarmGradientBackground(
        child: Material(
          type: MaterialType.transparency,
          child: SafeArea(
            bottom: false,
            child: PageColumn(child: child),
          ),
        ),
      );
}

Future<String?> askCalculationName(BuildContext context, {String? initial}) {
  return showDialog<String>(
    context: context,
    builder: (context) => CalculationNameDialog(initial: initial),
  );
}
