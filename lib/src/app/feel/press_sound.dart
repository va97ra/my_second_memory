/// Звуки на выбор. Имя совпадает с именем файлов в `assets/sounds`: их
/// собирает `tool/sounds/taps.py`.
enum PressSound {
  soft(PressSoundFamily.keys),
  tap(PressSoundFamily.keys),
  wood(PressSoundFamily.keys),
  typing(PressSoundFamily.keys, takes: 5),
  typewriter(PressSoundFamily.keys),
  latch(PressSoundFamily.keys),
  toggle(PressSoundFamily.keys),
  pen(PressSoundFamily.keys),

  bubble(PressSoundFamily.things),
  pop(PressSoundFamily.things),
  cork(PressSoundFamily.things),
  drop(PressSoundFamily.things),
  stone(PressSoundFamily.things),
  cup(PressSoundFamily.things),
  coin(PressSoundFamily.things, struck: false),
  seal(PressSoundFamily.things, struck: false),

  marimba(PressSoundFamily.notes, takes: 5),
  kalimba(PressSoundFamily.notes, takes: 5),
  harp(PressSoundFamily.notes, takes: 5),
  musicBox(PressSoundFamily.notes, takes: 5, file: 'music_box'),
  glass(PressSoundFamily.notes),
  check(PressSoundFamily.notes),

  card(PressSoundFamily.paper),
  page(PressSoundFamily.paper),
  crumple(PressSoundFamily.paper),

  off(PressSoundFamily.silence);

  const PressSound(this.family, {this.takes = 3, bool? struck, this.file})
      : _struck = struck;

  final PressSoundFamily family;

  /// Исполнений у звука: одно и то же подряд быстро надоедает.
  final int takes;

  /// Имя файлов, если оно не такое, как у звука.
  final String? file;
  final bool? _struck;

  String get stem => file ?? name;

  /// Записаны ли у звука ещё лёгкий удар и отпускание. Нота, монета и бумага
  /// дозванивают сами, и обрывать их стуком нельзя.
  bool get struck =>
      _struck ??
      switch (family) {
        PressSoundFamily.keys || PressSoundFamily.things => true,
        PressSoundFamily.notes ||
        PressSoundFamily.paper ||
        PressSoundFamily.silence =>
          false,
      };

  /// Все записи звука, без номера исполнения.
  List<String> get stems => [
        if (this != off) ...[
          stem,
          if (struck) ...['${stem}_light', '${stem}_up'],
          if (this == toggle) switchedOff,
        ],
      ];

  /// Выключатель щёлкает в обе стороны по-разному.
  static const switchedOff = 'toggle_off';
}

/// Чем звучит вещь. Так звуки разложены в списке.
enum PressSoundFamily { keys, things, notes, paper, silence }
