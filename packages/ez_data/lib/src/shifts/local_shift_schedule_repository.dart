import 'package:ez_domain/ez_domain.dart';

import '../storage/local_entity_list_store.dart';
import 'shift_schedule_list_format.dart';
import 'shift_schedule_repository.dart';

class LocalShiftScheduleRepository implements ShiftScheduleRepository {
  const LocalShiftScheduleRepository();

  static const _store = LocalEntityListStore(shiftScheduleListFormat);

  @override
  Future<List<ShiftSchedule>> loadSchedules() => _store.loadAll();

  @override
  Future<void> saveSchedules(List<ShiftSchedule> schedules) =>
      _store.saveAll(schedules);
}
