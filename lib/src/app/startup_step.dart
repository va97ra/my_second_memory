import 'dart:async';

import 'package:ez_core/ez_core.dart';
import 'package:ez_data/ez_data.dart' show ErrorArea, ErrorJournal;
import 'package:ez_design/ez_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// До открытия локального хранилища нельзя подставлять пустой дневник.
/// Повторяем только незавершённый шаг. Остальные сервисы и замок запускаются
/// один раз, когда для этого готовы данные.
Future<T> startupStep<T>(Future<T> Function() open,
    {ErrorJournal? journal}) async {
  while (true) {
    try {
      return await open();
    } on Object catch (error, stack) {
      journal?.capture(ErrorArea.startup, error, stack);
      final retry = Completer<void>();
      runApp(_StartupFailure(key: ObjectKey(retry), retry: retry));
      await retry.future;
    }
  }
}

class _StartupFailure extends StatelessWidget {
  const _StartupFailure({required super.key, required this.retry});
  final Completer<void> retry;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: const Locale('ru'),
        supportedLocales: AppStrings.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildNotebookTheme(),
        darkTheme: buildNotebookTheme(brightness: Brightness.dark),
        home: Scaffold(
            body: SafeArea(
                child: Center(
                    child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: FutureBuilder<void>(
                future: retry.future,
                builder: (context, _) {
                  final strings = AppStrings.of(context);
                  return Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.lock_outline_rounded, size: 44),
                    const SizedBox(height: 16),
                    Text(strings.startupFailed,
                        style: Theme.of(context).textTheme.titleLarge,
                        textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    Text(strings.startupRetryHint, textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    if (retry.isCompleted)
                      const CircularProgressIndicator()
                    else
                      FilledButton(
                          onPressed: () {
                            if (!retry.isCompleted) retry.complete();
                          },
                          child: Text(strings.retry)),
                  ]);
                }),
          ),
        )))),
      );
}
