import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import 'src/trace_report.dart';
import 'src/trace_server.dart';
import 'src/trace_stack.dart';

final parser = ArgParser()
  ..addFlag('watch',
      abbr: 'w',
      negatable: false,
      help: 'Следить за сохранёнными изменениями до Ctrl+C.')
  ..addOption('at',
      valueHelp: 'строка:столбец',
      help: 'Показать вызовы функции в указанной позиции.')
  ..addOption('depth',
      defaultsTo: '3', help: 'Глубина поиска вызывающих функций от 0 до 8.')
  ..addOption('stack',
      valueHelp: 'лог', help: 'Отдельно показать кадры проекта из лога тестов.')
  ..addFlag('help', abbr: 'h', negatable: false, help: 'Справка.');

class UsageError extends FormatException {
  const UsageError(super.message);
}

Future<void> main(List<String> args) async {
  try {
    final ArgResults options;
    try {
      options = parser.parse(args);
    } on FormatException catch (error) {
      throw UsageError(error.message);
    }
    exitCode = await run(options);
  } on UsageError catch (error) {
    stderr.writeln(error.message);
    stderr.writeln(parser.usage);
    exitCode = 64;
  } on Object catch (error) {
    stderr.writeln('Проверка не завершена. $error');
    exitCode = 2;
  }
}

Future<int> run(ArgResults options) async {
  if (options.flag('help')) {
    stdout.writeln('dart run tool/trace.dart [параметры] путь.dart ...');
    stdout.writeln(parser.usage);
    return 0;
  }
  final stack = options.option('stack');
  final args = options.rest;
  final watch = options.flag('watch');
  final at = options.option('at');
  final depth = int.tryParse(options.option('depth')!);
  if (depth == null || depth < 0 || depth > 8) {
    throw const UsageError('Глубина должна быть от 0 до 8.');
  }
  if (stack != null) {
    if (watch || at != null || args.isNotEmpty) {
      throw const UsageError('Для --stack укажите только путь к логу.');
    }
    final frames =
        projectFrames(await File(stack).readAsLines(), localPackages())
            .toList();
    if (frames.isEmpty) {
      stderr.writeln('Кадры проекта в стеке не найдены.');
      return 1;
    }
    stdout.writeln('Стек из лога, порядок кадров сохранён');
    for (final line in frames) {
      stdout.writeln(line);
    }
    return 0;
  }
  if (args.isEmpty || (at != null && args.length != 1)) {
    throw const UsageError('Укажите файлы Dart. Для --at нужен один файл.');
  }
  Json? point;
  if (at != null) {
    final match = RegExp(r'^([1-9]\d*):([1-9]\d*)$').firstMatch(at);
    if (match == null) throw const UsageError('Пример позиции --at 12:3');
    point = {
      'line': int.parse(match[1]!) - 1,
      'character': int.parse(match[2]!) - 1
    };
  }
  final paths = <String>{};
  for (final arg in args) {
    final file = File(arg);
    if (!arg.endsWith('.dart') || !file.existsSync()) {
      throw UsageError('Нет файла Dart $arg');
    }
    final path = file.resolveSymbolicLinksSync();
    if (!p.isWithin(Directory.current.path, path)) {
      throw UsageError('Файл за пределами проекта $arg');
    }
    paths.add(path);
  }
  final report = TraceReport(paths.toList(), depth, point);
  final stop = Completer<void>();
  void quit(Object _) {
    if (!stop.isCompleted) stop.complete();
  }

  final signals = [
    ProcessSignal.sigint.watch().listen(quit),
    if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(quit),
  ];
  StreamSubscription<String>? commands;
  DartServer? server;
  try {
    server = await DartServer.start(report.receive);
    report.server = server;
    await report.init();
    if (watch) {
      stdout.writeln(
          'Наблюдаю за сохранениями. Для выхода нажмите Ctrl+C или введите q.');
      commands = stdin
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        if (line.trim() == 'q') quit(0);
      });
    }
    return await Future.any<int>([
      report.run(watch, stop.future),
      server.disconnected.then<int>((error) => throw error),
    ]);
  } finally {
    quit(0);
    try {
      await commands?.cancel();
      await server?.close();
    } finally {
      for (final subscription in signals) {
        await subscription.cancel();
      }
    }
  }
}
