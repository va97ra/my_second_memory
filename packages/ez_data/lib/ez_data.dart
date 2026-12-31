/// Хранение и платформенный ввод-вывод.
///
/// Пакет знает про базу, файлы, шифрование и облако, но ничего не знает про
/// виджеты и маршруты. Riverpod-провайдеры, которые собирают всё это вместе,
/// живут в приложении.
///
/// Реализации под конкретную платформу (`*_io.dart`, `*_web.dart`) наружу не
/// торчат: их подключают условные экспорты внутри пакета.
///
/// Всё, что требует SQLite и `dart:ffi`, вынесено в отдельный вход
/// `package:ez_data/ez_data_io.dart`. В вебе такого нет, и один общий вход
/// сломал бы сборку под веб самим фактом импорта.
library;

export 'src/calendar/production_calendar_source.dart';
export 'src/calendar/production_calendar_repository.dart';

export 'src/diagnostics/error_journal.dart';
export 'src/releases/windows_release_source.dart';
export 'src/finance/encrypted_finance_repository.dart';
export 'src/finance/exchange_rate_repository.dart';
export 'src/finance/exchange_rate_source.dart';
export 'src/finance/finance_budget_repository.dart';
export 'src/finance/finance_repository.dart';
export 'src/finance/local_finance_repository.dart';
export 'src/accounts/account_repository.dart';
export 'src/accounts/encrypted_account_repository.dart';
export 'src/accounts/local_account_repository.dart';
export 'src/files/downloads_saver.dart';
export 'src/backup/backup_media_file.dart';
export 'src/backup/backup_media_store.dart';
export 'src/backup/backup_service.dart';
export 'src/backup/restore_journal.dart';
export 'src/backup/streaming_backup.dart';
export 'src/media/media_storage.dart';
export 'src/memory/encrypted_memory_repository.dart';
export 'src/memory/local_memory_repository.dart';
export 'src/memory/memory_repository.dart';
export 'src/notifications/notification_service.dart';
export 'src/notifications/reminder_access.dart';
export 'src/recurrence/encrypted_recurrence_exception_repository.dart';
export 'src/recurrence/encrypted_recurrence_repository.dart';
export 'src/recurrence/local_recurrence_exception_repository.dart';
export 'src/recurrence/local_recurrence_repository.dart';
export 'src/recurrence/recurrence_exception_repository.dart';
export 'src/recurrence/recurrence_repository.dart';
export 'src/security/app_cipher.dart';
export 'src/security/encrypted_json_store.dart';
export 'src/security/pin_attempt_limit.dart';
export 'src/security/secure_entity_backend.dart';
export 'src/security/secure_entity_codec.dart';
export 'src/security/security_data_migration_service.dart';
export 'src/security/security_service.dart';
export 'src/shifts/encrypted_shift_schedule_repository.dart';
export 'src/shifts/local_shift_schedule_repository.dart';
export 'src/shifts/shift_schedule_repository.dart';
export 'src/shopping/encrypted_shopping_list_repository.dart';
export 'src/shopping/local_shopping_list_repository.dart';
export 'src/shopping/shopping_checkout.dart';
export 'src/shopping/shopping_hidden_template_repository.dart';
export 'src/shopping/shopping_list_repository.dart';
export 'src/storage/checked_preferences.dart';
export 'src/storage/local_storage_scope.dart';
export 'src/storage/local_storage_scope_factory.dart';
export 'src/tools/encrypted_tool_data_repository.dart';
export 'src/tools/local_tool_data_repository.dart';
export 'src/tools/tool_data_repository.dart';
export 'src/sync/app_sync_engine.dart';
export 'src/sync/cloud_snapshot.dart';
export 'src/sync/encrypted_entity_sync_engine.dart';
export 'src/sync/media_sync_engine.dart';
export 'src/sync/supabase_sync_remote_store.dart';
export 'src/sync/sync_local_store.dart';
export 'src/sync/sync_remote_store.dart';
export 'src/sync/timed_sync_remote_store.dart';
export 'src/sync/sync_vault_crypto.dart';
