import 'dart:math' as math;
import 'dart:ui';

/// Бумажный лист, который переворачивают за нижний правый угол.
///
/// Лист накручивается на невидимый наклонный цилиндр, а тот едет к корешку у
/// левого края. Наклон к концу сходит на нет: лист пришит к корешку, и под
/// конец он загибается ровно.
class PageSheetGeometry {
  factory PageSheetGeometry(Size size, double progress) {
    final p = progress.clamp(0.0, 1.0);
    final radius = (size.width * (0.065 + 0.055 * math.sin(math.pi * p)))
        .clamp(22.0, 60.0);
    final fold = lerpDouble(startOf(size), -math.pi * radius, p)!;
    final slope = math.min(
      _slope * math.pow(1 - p, 0.8),
      1.8 * math.max(fold, 0) / size.height,
    );
    return PageSheetGeometry._(size, radius, fold, slope.toDouble());
  }

  PageSheetGeometry._(this.size, this.radius, this.fold, double slope)
      : normal = Offset(1, slope) / math.sqrt(1 + slope * slope);

  static const _slope = 0.32;

  /// Насколько далеко глаз: лист, поднявшись, становится чуть крупнее.
  static const _eye = 1600.0;

  /// Где стоит сгиб, пока лист лежит: правее угла, за который его возьмут.
  static double startOf(Size size) => size.width + _slope * size.height / 2;

  /// Какой доле переворота соответствует сгиб в [fold].
  static double progressAt(Size size, double fold) {
    final start = startOf(size);
    final end = -math.pi * (size.width * 0.065).clamp(22.0, 60.0);
    return ((start - fold) / (start - end)).clamp(0.0, 1.0);
  }

  final Size size;
  final double radius;

  /// Где сгиб посередине листа.
  final double fold;

  /// Куда листу загибаться, поперёк сгиба.
  final Offset normal;

  /// Как далеко точка листа ушла за сгиб. Меньше нуля — лежит.
  double bendOf(double x, double y) =>
      (x - fold) * normal.dx + (y - size.height / 2) * normal.dy;

  /// На какой угол загнута бумага: 0 — лежит лицом вверх, π — перевёрнута.
  double angleOf(double bend) => (bend / radius).clamp(0.0, math.pi);

  SheetPoint place(double x, double y) {
    final bend = bendOf(x, y);
    if (bend <= 0) return (position: Offset(x, y), angle: 0);
    final angle = angleOf(bend);
    final along = bend < math.pi * radius
        ? radius * math.sin(angle)
        : math.pi * radius - bend;
    final lifted = Offset(x, y) + normal * (along - bend);
    final height = radius * (1 - math.cos(angle));
    final center = size.center(Offset.zero);
    return (
      position: center + (lifted - center) * (_eye / (_eye - height)),
      angle: angle,
    );
  }

  /// Кромка загнутого листа: дальше неё видно только то, что под ним.
  double get crest => math.pi / 2 * radius;
}

typedef SheetPoint = ({Offset position, double angle});
