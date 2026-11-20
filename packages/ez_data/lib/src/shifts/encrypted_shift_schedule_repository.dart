import 'package:ez_domain/ez_domain.dart';

import '../security/encrypted_entity_list_store.dart';
import '../security/encrypted_json_store.dart';
import '../security/secure_entity_backend.dart';
import 'shift_schedule_list_format.dart';
import 'shift_schedule_repository.dart';

class EncryptedShiftScheduleRepository implements ShiftScheduleRepository {
  const EncryptedShiftScheduleRepository({
    required this.store,
    required this.plainRepository,
    this.backend,
  });

  static final storageKey = shiftScheduleListFormat.encryptedKey;
  static final entityKind = shiftScheduleListFormat.entityKind;

  final EncryptedJsonStore store;
  final ShiftScheduleRepository plainRepository;
  final SecureEntityBackend? backend;

  EncryptedEntityListStore<ShiftSchedule> get _list => EncryptedEntityListStore(
        format: shiftScheduleListFormat,
        store: store,
        loadPlain: plainRepository.loadSchedules,
        savePlain: plainRepository.saveSchedules,
        backend: backend,
      );

  @override
  Future<List<ShiftSchedule>> loadSchedules() => _list.loadAll();

  @override
  Future<void> saveSchedules(List<ShiftSchedule> schedules) =>
      _list.saveAll(schedules);
}
