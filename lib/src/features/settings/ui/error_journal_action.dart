import 'dart:convert';
import 'dart:typed_data';

import 'package:ez_core/ez_core.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../shared/files/save_user_file.dart';
import '../../../shared/state/error_journal_provider.dart';

/// Отдаёт человеку журнал ошибок текстовым файлом — чтобы переслать его
/// разработчику, не подключая телефон к компьютеру.
Future<void> saveErrorJournal(BuildContext context, WidgetRef ref) async {
  final journal = ref.read(errorJournalProvider);
  if (journal == null) return;
  final strings = AppStrings.of(context);
  void show(String text) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  try {
    final text = await journal.read();
    if (!context.mounted) return;
    if (text.trim().isEmpty) {
      show(strings.errorJournalEmpty);
      return;
    }
    final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
    final fileName = 'ezhednevnik-errors-$stamp.txt';
    final saved = await saveUserFile(
      fileName: fileName,
      type: const XTypeGroup(
        label: 'TXT',
        extensions: ['txt'],
        mimeTypes: ['text/plain'],
      ),
      bytes: Uint8List.fromList(utf8.encode(text)),
    );
    switch (saved) {
      case SavedTo.downloads:
        show(strings.errorJournalSavedToDownloads);
      case SavedTo.chosenPlace:
        show(strings.errorJournalSaved);
      case SavedTo.browser:
        show(strings.checkBrowserDownloads(fileName));
      case SavedTo.nowhere:
        break;
    }
  } on Object {
    show(strings.errorJournalSaveFailed);
  }
}
