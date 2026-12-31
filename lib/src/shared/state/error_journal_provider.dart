import 'package:ez_data/ez_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Только для проверочной сборки. Флаг читается и в android/app/build.gradle.kts.
const diaryDiagnostics = bool.fromEnvironment('DIARY_DIAGNOSTICS');

/// Единственный экземпляр приходит из main. В обычной сборке никто
/// не открывает файл, в том числе оставшийся от старой версии.
final errorJournalProvider = Provider<ErrorJournal?>((ref) => null);

/// При сбое провайдера его имя, аргументы и последнее значение не нужны.
final class JournalObserver extends ProviderObserver {
  const JournalObserver(this.journal);
  final ErrorJournal journal;

  @override
  void providerDidFail(
      ProviderObserverContext context, Object error, StackTrace stackTrace) {
    journal.capture(ErrorArea.provider, error, stackTrace);
  }
}
