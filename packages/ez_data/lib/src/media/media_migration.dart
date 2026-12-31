/// Файлы, подлежащие удалению после проверки, и созданные этой попыткой.
/// При повторе часть назначения уже могла существовать с предыдущего запуска.
final class MediaMigration {
  final targets = <String, String>{};
  final created = <String>{};
  bool committing = false;
}
