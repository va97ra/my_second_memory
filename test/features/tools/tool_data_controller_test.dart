import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ezhednevnik_v2/src/features/tool_data/tool_data.dart';
import '../../support/provider_test_support.dart';
import 'package:ezhednevnik_v2/src/features/tool_data/state/tool_data_controller.dart';

void main() {
  final date = DateTime.utc(2026, 8, 30);
  SavedToolCalculation calculation(String id) => SavedToolCalculation(
        id: id,
        name: id,
        payload: const SavedConversionPayload(
          category: 'length',
          fromUnit: 'm',
          toUnit: 'cm',
          value: 1,
        ),
        createdAt: date,
        updatedAt: date,
      );

  test('ошибка первой записи не прячет вторую и не переносит лишний расчёт',
      () async {
    final repo = _ToolRepository()..denyFirst = true;
    final controller = testContainer(
            overrides: [toolDataRepositoryProvider.overrideWithValue(repo)])
        .read(toolDataControllerProvider.notifier);
    await controller.load();
    await Future.wait([
      expectLater(
          controller.saveCalculation(calculation('refused')), throwsStateError),
      controller.saveCalculation(calculation('ok')),
    ]);
    expect(controller.snapshot.calculations.map((e) => e.id), ['ok']);
    expect(repo.snapshot.calculations.map((e) => e.id), ['ok']);
  });
  test('при отказе чтения нельзя затереть расчёты пустым списком', () async {
    final repo = _ToolRepository()
      ..failRead = true
      ..snapshot = ToolDataSnapshot(calculations: [calculation('old')]);
    final controller = testContainer(overrides: [
      toolDataRepositoryProvider.overrideWithValue(repo),
    ]).read(toolDataControllerProvider.notifier);
    await expectLater(
        controller.saveCalculation(calculation('new')), throwsStateError);
    expect(repo.snapshot.calculations.single.id, 'old');
    expect(controller.state.hasError, isTrue);
  });

  test('calculations can be saved, changed and deleted', () async {
    final repository = _ToolRepository();
    final controller = testContainer(overrides: [
      toolDataRepositoryProvider.overrideWithValue(repository)
    ]).read(toolDataControllerProvider.notifier);
    final date = DateTime.utc(2026, 8, 30);
    final calculation = SavedToolCalculation(
      id: 'conversion-1',
      name: 'Черновик',
      payload: const SavedConversionPayload(
        category: 'length',
        fromUnit: 'm',
        toUnit: 'cm',
        value: 1,
      ),
      createdAt: date,
      updatedAt: date,
    );

    await controller.saveCalculation(calculation);
    await controller.renameCalculation(calculation.id, 'Замер');
    expect(repository.snapshot.calculations.single.name, 'Замер');

    await controller.deleteCalculation(calculation.id);
    expect(repository.snapshot.calculations, isEmpty);
  });
}

class _ToolRepository implements ToolDataRepository {
  bool denyFirst = false, failRead = false;
  ToolDataSnapshot snapshot = const ToolDataSnapshot();

  @override
  Future<ToolDataSnapshot> load() async {
    if (failRead) throw StateError('read failed');
    return snapshot;
  }

  @override
  Future<void> replaceAll(ToolDataSnapshot snapshot) async {
    if (denyFirst) {
      denyFirst = false;
      throw StateError('no space');
    }
    this.snapshot = snapshot;
  }
}
