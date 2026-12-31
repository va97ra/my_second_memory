import 'dart:async';

import 'package:ez_design/ez_design.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/memory_item_commands.dart';
import '../../../../shared/ui/save_feedback.dart';
import '../../state/sealing_items.dart';
import 'memory_sticker_face.dart';
import 'memory_sticker_strip.dart';

/// Карточка, на которую ставят печать: по галочке листок сереет, сверху
/// прилетает печать, ударяет и оставляет оттиск «Выполнено».
class SealedStickerFace extends ConsumerStatefulWidget {
  const SealedStickerFace({
    super.key,
    required this.item,
    required this.stamp,
    required this.onOpen,
  });

  final MemoryItem item;
  final StickerStamp stamp;
  final VoidCallback onOpen;

  @override
  ConsumerState<SealedStickerFace> createState() => _SealedStickerFaceState();
}

class _SealedStickerFaceState extends ConsumerState<SealedStickerFace> {
  final _mark = GlobalKey();
  final _sheet = GlobalKey<StruckSheetState>();
  late final SealingItems _sealing = ref.read(sealingItemsProvider.notifier);
  OverlayEntry? _flight;

  /// Печать в воздухе: чернил на листке ещё нет.
  bool _awaited = false;

  @override
  void dispose() {
    final id = widget.item.id;
    if (_flight != null) {
      _land();
      // Пока дерево разбирается, менять состояние нельзя.
      scheduleMicrotask(() => _sealing.release(id));
    }
    super.dispose();
  }

  Future<void> _act() async {
    final item = widget.item;
    if (item.isArchived) {
      await saveWithFeedback(context, restoreMemory(ref, item));
      return;
    }
    if (_flight != null) {
      // Галочку сняли раньше, чем печать долетела.
      _land();
      _sealing.release(item.id);
      setState(() => _awaited = false);
    }
    if (!item.isDone) {
      if (MediaQuery.disableAnimationsOf(context)) {
        PressFeedbackScope.of(context)?.press(PressFeel.seal);
      } else {
        _send(item);
      }
    }
    final flight = _flight;
    final saved = await saveWithFeedback(context, toggleMemoryDone(ref, item));
    if (!saved && mounted && flight != null && identical(flight, _flight)) {
      _land();
      _sealing.release(item.id);
      setState(() => _awaited = false);
    }
  }

  void _send(MemoryItem item) {
    _sealing.hold(item.id);
    setState(() => _awaited = true);
    final flight = _flight = OverlayEntry(
      builder: (_) => SealFlight(target: _mark, onMoment: _follow),
    );
    Overlay.of(context, rootOverlay: true).insert(flight);
  }

  void _follow(SealMoment moment) {
    if (!mounted) return;
    switch (moment) {
      case SealMoment.strike:
        PressFeedbackScope.of(context)?.press(PressFeel.seal);
        _sheet.currentState?.strike();
        setState(() => _awaited = false);
      case SealMoment.gone:
        _land();
        _sealing.release(widget.item.id);
    }
  }

  void _land() {
    _flight
      ?..remove()
      ..dispose();
    _flight = null;
  }

  @override
  Widget build(BuildContext context) => StruckSheet(
        key: _sheet,
        child: MemoryStickerFace(
          item: widget.item,
          stamp: widget.stamp,
          onOpen: widget.onOpen,
          onAction: _act,
          sealed: !_awaited,
          sealMark: _mark,
        ),
      );
}
