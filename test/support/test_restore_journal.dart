import 'package:ez_data/ez_data.dart';

class TestRestoreJournal extends RestoreJournal {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> create(String value) async {
    if (this.value != null) throw StateError('Restore already started');
    this.value = value;
  }

  @override
  Future<void> remove() async {
    value = null;
  }
}
