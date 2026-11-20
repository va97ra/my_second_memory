import 'package:ez_domain/ez_domain.dart';

import '../storage/entity_list_format.dart';

/// Как графики смен лежат на устройстве.
const shiftScheduleListFormat = EntityListFormat<ShiftSchedule>(
  plainKey: 'shift_schedules_v1',
  encryptedKey: 'encrypted_shift_schedules_v1',
  entityKind: 'shift_schedule',
  idOf: _idOf,
  toJson: _toJson,
  fromJson: ShiftSchedule.fromJson,
);

String _idOf(ShiftSchedule schedule) => schedule.id;

Map<String, Object?> _toJson(ShiftSchedule schedule) => schedule.toJson();
