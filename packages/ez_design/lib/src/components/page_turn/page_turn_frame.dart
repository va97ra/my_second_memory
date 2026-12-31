import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../themes/surface_palette.dart';
import '../page_motion/page_motion_coordinator.dart';
import '../page_motion/page_snapshot.dart';
import '../press_feedback.dart';
import 'page_paper_back.dart';
import 'page_sheet_geometry.dart';
import 'page_turn_painter.dart';
import 'paper_texture_cache.dart';

enum PageTurnDirection { forward, backward }

/// Лист, который переворачивают: месяц, день, период ленты.
///
/// Переворачивают его кнопкой ([turn]) или пальцем ([grab], [pull],
/// [release]). Содержимое под листом живое, сам лист — снимок. Отпустили
/// раньше времени — лист ложится обратно и содержимое возвращается.
class PageTurnFrame extends StatefulWidget {
  const PageTurnFrame({required this.child, super.key});

  final Widget child;

  @override
  State<PageTurnFrame> createState() => PageTurnFrameState();
}

class PageTurnFrameState extends State<PageTurnFrame>
    with SingleTickerProviderStateMixin {
  /// Какую долю ширины надо протянуть, чтобы лист перевернулся сам.
  static const _enough = 0.3;

  /// На широком экране — не больше этого: палец там тот же, что на телефоне.
  static const _enoughMost = 110.0;
  static const _flick = 350.0;

  final GlobalKey _page = GlobalKey();
  final PaperTextureCache _texture = PaperTextureCache();

  /// 0 — лист лежит, 1 — перевёрнут.
  late final AnimationController _turned;

  PageMotionCoordinator? _coordinator;
  PageTurnDirection _direction = PageTurnDirection.forward;
  bool _isTurning = false;
  ui.Image? _front;
  ui.Image? _back;

  /// Страница, на которую ложится лист, когда листают назад.
  ui.Image? _under;

  Future<bool>? _lifted;
  VoidCallback? _revert;
  double _travel = 0;

  bool get isTurning => _isTurning;

  bool get _forward => _direction == PageTurnDirection.forward;

  /// Переворачивает лист целиком. `false` — другая страница ещё в движении.
  Future<bool> turn({
    required PageTurnDirection direction,
    required VoidCallback switchContent,
  }) async {
    if (!_begin(direction)) return false;
    PressFeedbackScope.of(context)?.press(PressFeel.page);
    if (!await _lift(switchContent)) return mounted;
    return _settle(turned: true);
  }

  /// Палец взялся за лист. `false` — вести нечего: анимации выключены или
  /// идёт другое движение.
  bool grab({
    required PageTurnDirection direction,
    required VoidCallback switchContent,
    required VoidCallback revertContent,
  }) {
    if (MediaQuery.disableAnimationsOf(context) || !_begin(direction)) {
      return false;
    }
    _revert = revertContent;
    _travel = 0;
    _lifted = _lift(switchContent);
    return true;
  }

  /// Палец ушёл на [travel] в сторону листания.
  void pull(double travel) {
    _travel = math.max(0, travel);
    if (_front != null) _turned.value = _progressAt(_travel);
  }

  /// Палец отпустил лист; [velocity] — скорость в сторону листания.
  Future<void> release(double velocity) async {
    final lifted = _lifted;
    if (lifted == null) return;
    _lifted = null;
    final enough = math.min((context.size?.width ?? 1) * _enough, _enoughMost);
    final turned =
        velocity > _flick || (velocity > -_flick && _travel > enough);
    if (!await lifted || !mounted) return;
    if (turned) PressFeedbackScope.of(context)?.press(PressFeel.page);
    await _settle(turned: turned);
  }

  bool _begin(PageTurnDirection direction) {
    if (_isTurning) return false;
    final coordinator = PageMotionCoordinatorScope.maybeOf(context);
    if (coordinator != null && !coordinator.tryAcquire(this, onCut: _cut)) {
      return false;
    }
    _coordinator = coordinator;
    _direction = direction;
    _isTurning = true;
    return true;
  }

  /// Снимает лист и меняет содержимое под ним. `false` — листа не вышло,
  /// содержимое уже сменилось.
  Future<bool> _lift(VoidCallback switchContent) async {
    final source = MediaQuery.disableAnimationsOf(context) ? null : _sheet();
    if (source == null) {
      switchContent();
      _finish();
      return false;
    }
    if (_forward) {
      _turned.value = 0;
      setState(() => _take(source));
      switchContent();
      return true;
    }
    setState(() => _under = source);
    switchContent();
    // Лист, который вернётся, — новая страница: её надо сначала нарисовать.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_isTurning) return false;
    final target = _sheet();
    if (target == null) {
      _finish();
      return false;
    }
    _turned.value = _progressAt(_travel);
    setState(() => _take(target));
    return true;
  }

  ui.Image? _sheet() => sheetOf(
        _page,
        fallback: AppSurfacePalette.of(context).backgroundStart,
      );

  void _take(ui.Image sheet) {
    _front = sheet;
    _back = PagePaperBack.of(context).compose(
      sheet,
      _texture.image,
      MediaQuery.devicePixelRatioOf(context),
    );
  }

  /// Где должен быть лист, когда палец прошёл [travel]. Вперёд палец держит
  /// край листа, назад — ведёт сгиб, который выходит из-за корешка.
  double _progressAt(double travel) {
    final size = context.size ?? Size.zero;
    if (size.isEmpty) return _forward ? 0 : 1;
    if (!_forward) return 1 - (travel / (size.width * 0.95)).clamp(0.0, 1.0);
    final held = size.width - travel * 0.62 - 40;
    final grip = Curves.easeOut.transform(
      (travel / (size.width * 0.25)).clamp(0.0, 1.0),
    );
    return PageSheetGeometry.progressAt(
      size,
      ui.lerpDouble(PageSheetGeometry.startOf(size), held, grip)!,
    );
  }

  /// Доводит лист до конца или кладёт обратно.
  Future<bool> _settle({required bool turned}) async {
    final target = turned == _forward ? 1.0 : 0.0;
    final rest = (target - _turned.value).abs();
    try {
      await _turned
          .animateTo(
            target,
            // Обратно лист ложится молча, и ждать звука ему незачем.
            duration: turned
                ? paperRustle
                : Duration(
                    milliseconds:
                        120 + (paperRustle.inMilliseconds * rest * 0.7).round(),
                  ),
            curve: rest > 0.99 ? Curves.easeInOutCubic : Curves.easeOutCubic,
          )
          .orCancel;
    } on TickerCanceled {
      return false;
    }
    if (!mounted) return false;
    if (!turned) _revert?.call();
    _finish();
    return turned;
  }

  /// Кладёт лист сразу: со страницы уже уходят.
  void _cut() {
    _turned.stop();
    _finish();
  }

  void _finish() {
    _isTurning = false;
    _revert = null;
    _lifted = null;
    _travel = 0;
    _releaseCoordinator();
    if (mounted) setState(_disposeImages);
  }

  void _releaseCoordinator() {
    _coordinator?.release(this);
    _coordinator = null;
  }

  void _disposeImages() {
    for (final image in [_front, _back, _under]) {
      image?.dispose();
    }
    _front = _back = _under = null;
  }

  @override
  void initState() {
    super.initState();
    _turned = AnimationController(vsync: this, duration: paperRustle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    unawaited(_texture.load(context, PagePaperBack.textureAsset));
  }

  @override
  void dispose() {
    _turned.dispose();
    _releaseCoordinator();
    _disposeImages();
    _texture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(key: _page, child: widget.child),
            if (_under case final under?)
              IgnorePointer(child: RawImage(image: under, fit: BoxFit.fill)),
            if ((_front, _back) case (final front?, final back?))
              IgnorePointer(
                child: RepaintBoundary(
                  key: const ValueKey('page_turn_sheet'),
                  child: CustomPaint(
                    painter: PageTurnPainter(
                      progress: _turned,
                      front: front,
                      back: back,
                      shadow: Colors.black.withValues(
                        alpha: Theme.of(context).brightness == Brightness.dark
                            ? 0.6
                            : 0.36,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}
