/// В браузере журнал существует только до перезагрузки страницы.
class JournalStorage {
  JournalStorage(String? directory, String fileName);

  String _text = '';

  Future<String> read(int maxBytes) async => _text;

  Future<void> write(String text, {required bool append}) async {
    _text = append ? _text + text : text;
  }
}
