import 'dart:ui' as ui;

import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Клавиши не делят параметры шейдера и освобождают их при снятии',
      (tester) async {
    final instances = <int, ui.FragmentShader?>{};
    final asset = ShaderAsset(AppTextures.keycap);
    addTearDown(asset.dispose);

    Widget pair({required bool second}) => Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              for (var i = 0; i <= 1; i++)
                ShaderBuilder(
                  asset: i == 1 && !second ? null : asset,
                  builder: (context, shader) {
                    instances[i] = shader;
                    return SizedBox.square(dimension: i == 0 ? 44 : 88);
                  },
                ),
            ],
          ),
        );

    await tester.runAsync(asset.load);
    await tester.pumpWidget(pair(second: true));
    final first = instances[0]!;
    final other = instances[1]!;
    expect(first, isNot(same(other)));
    await tester.pumpWidget(pair(second: true));
    expect(instances[0], same(first));
    expect(instances[1], same(other));
    await tester.pumpWidget(pair(second: false));
    expect(instances[0], same(first));
    expect(instances[1], isNull);
    expect(other.debugDisposed, isTrue);
    expect(first.debugDisposed, isFalse);
    await tester.pumpWidget(pair(second: true));
    expect(instances[1], isNotNull);
    expect(instances[1], isNot(same(other)));
    await tester.pumpWidget(const SizedBox());
    expect(first.debugDisposed, isTrue);
    expect(instances[1]!.debugDisposed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Снятие до загрузки не оставляет слушателей', (tester) async {
    final asset = ShaderAsset(AppTextures.keycap);
    addTearDown(asset.dispose);
    await tester.pumpWidget(ShaderBuilder(
      asset: asset,
      builder: (context, shader) => const SizedBox(),
    ));
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(asset.load);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
