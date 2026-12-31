import 'dart:math' as math;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/ui/device_key.dart';
import '../../state/converter_controller.dart';
import 'converter_header.dart';
import 'converter_keyboard.dart';
import 'converter_readout.dart';
import 'saved_conversions.dart';

/// Конвертер — такой же прибор, как калькулятор: табло и клавиши, без
/// прокрутки и без клавиатуры телефона.
class ConverterForm extends ConsumerWidget {
  const ConverterForm({super.key});

  /// Клавиатура ниже этого не нажимается: лёжа она встаёт сбоку от табло.
  static const _keyboardHeight = 200.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(converterControllerProvider);
    final controller = ref.read(converterControllerProvider.notifier);
    final answer = state.reading(_answering(state.entry));
    final head = ConverterHeader(
      category: state.category,
      onCategory: controller.setCategory,
      onSaved: () => showSavedConversions(context),
    );
    final readout = ConverterReadout(
      state: state,
      onActivate: controller.activate,
      onUnit: controller.setUnit,
    );
    final keyboard = ConverterKeyboard(
      state: state,
      onKey: controller.press,
      onSwap: controller.swap,
      onCopy: answer == null
          ? null
          : () => Clipboard.setData(ClipboardData(text: answer.number)),
    );
    return Focus(
      autofocus: true,
      onKeyEvent: (_, event) => _type(event, controller),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          deviceKeyGap,
          2,
          deviceKeyGap,
          deviceKeyGap,
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final below = box.maxHeight - notebookIconButtonSize;
            if (below < converterReadoutHeight + _keyboardHeight) {
              return Row(
                spacing: deviceKeyGap,
                children: [
                  Expanded(
                    child: Column(
                      spacing: deviceKeyGap,
                      children: [head, Expanded(child: readout)],
                    ),
                  ),
                  Expanded(child: keyboard),
                ],
              );
            }
            final keys = math.min(
              // Клавиши повыше своей ширины, как у калькулятора.
              box.maxWidth * 1.22,
              below - converterReadoutHeight - deviceKeyGap * 2,
            );
            return Column(
              spacing: deviceKeyGap,
              children: [
                head,
                Flexible(child: readout),
                SizedBox(height: keys, child: keyboard),
              ],
            );
          },
        ),
      ),
    );
  }

  static ConverterSide _answering(ConverterSide entry) =>
      entry == ConverterSide.left ? ConverterSide.right : ConverterSide.left;

  /// С настоящей клавиатуры набирают те же клавиши.
  static KeyEventResult _type(KeyEvent event, ConverterController controller) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    if (keys.isControlPressed || keys.isMetaPressed || keys.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final key = switch (event.logicalKey) {
      LogicalKeyboardKey.backspace => 'backspace',
      LogicalKeyboardKey.delete => 'C',
      _ => switch (event.character) {
          ',' => '.',
          '-' => '±',
          final typed? when RegExp(r'^[\d./ ]$').hasMatch(typed) => typed,
          _ => null,
        },
    };
    if (key == null) return KeyEventResult.ignored;
    controller.press(key);
    return KeyEventResult.handled;
  }
}
