import 'package:flutter/material.dart';

import '../section_label.dart';

/// Раздел настроек: подпись на коже и ряд клавиш под ней.
class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key, required this.children, this.title});

  final String? title;

  /// Обычно `SettingsRow`.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title case final title?) SectionLabel(title),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: children,
          ),
        ],
      );
}
