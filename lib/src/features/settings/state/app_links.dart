import 'package:ez_data/ez_data.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/provider_retry.dart';

/// Подписчик один — открытый по нажатию диалог. Вход в настройки и
/// восстановление приложения не должны обращаться к GitHub.
final windowsReleaseProvider = FutureProvider.autoDispose<Uri?>((ref) async {
  final source = WindowsReleaseSource();
  final unsubscribe = ref.onDispose(source.close);
  try {
    return await source.latest();
  } finally {
    if (ref.mounted) {
      unsubscribe();
      source.close();
    }
  }
}, retry: noProviderRetry);

final appLinksProvider = Provider((ref) => const AppLinks());

class AppLinks {
  const AppLinks();

  static final store = Uri.parse(
    'https://www.rustore.ru/catalog/app/com.va97ra.ezhednevnikv2',
  );

  Future<bool> open(Uri page) async {
    try {
      return await launchUrl(page, mode: LaunchMode.externalApplication);
    } on Exception {
      return false;
    }
  }

  Future<bool> copy(Uri page) async {
    try {
      await Clipboard.setData(ClipboardData(text: page.toString()));
      return true;
    } on Exception {
      return false;
    }
  }
}
