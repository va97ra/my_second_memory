import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'wall_sheet.dart';

/// На что нажали: место и, если это листок на стене, его имя.
typedef PressTarget = ({Rect rect, Object? sheet});

/// Помечает нажимаемую вещь: из неё раскрывается открытая ею страница.
class PressOrigin extends StatelessWidget {
  const PressOrigin({required this.child, super.key});

  static const _tag = Object();

  final Widget child;

  /// Что лежит под пальцем, в координатах [frame]. Листок важнее того, что на
  /// нём: снимают его целиком.
  static PressTarget? under(PointerEvent event, RenderBox frame) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(result, event.position, event.viewId);
    RenderMetaData? touched;
    for (final entry in result.path) {
      final target = entry.target;
      if (target is RenderWallSheet) {
        return (rect: _rectOf(target, frame), sheet: target.id);
      }
      if (target is RenderMetaData && target.metaData == _tag) {
        touched ??= target;
      }
    }
    if (touched == null) return null;
    return (rect: _rectOf(touched, frame), sheet: null);
  }

  static Rect _rectOf(RenderBox box, RenderBox frame) =>
      MatrixUtils.transformRect(
        box.getTransformTo(frame),
        Offset.zero & box.size,
      );

  @override
  Widget build(BuildContext context) => MetaData(metaData: _tag, child: child);
}
