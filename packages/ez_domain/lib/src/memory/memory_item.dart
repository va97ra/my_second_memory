import 'memory_status.dart';
import 'memory_type.dart';
import 'voice_note.dart';
import 'styled_text.dart';

class MemoryItem {
  const MemoryItem({
    required this.id,
    required this.type,
    required this.title,
    required this.memoryDate,
    required this.createdAt,
    required this.updatedAt,
    this.body = '',
    this.timeMinutes,
    this.endMinutes,
    this.status = MemoryStatus.active,
    this.priority = 0,
    this.tags = const [],
    this.remindAt,
    this.reminderSoundUri,
    this.reminderSoundName,
    this.repeatRule,
    this.projectId,
    this.personIds = const [],
    this.placeId,
    this.voiceNotes = const [],
    this.imagePaths = const [],
    this.transcript,
    this.seriesId,
    this.amountMinor,
    this.paymentCategory,
    this.birthYear,
    this.isGeneratedOccurrence = false,
    this.isUndated = false,
  });

  final String id;
  final MemoryType type;
  final String title;
  final String body;
  final int? timeMinutes;

  /// Конец от полуночи дня начала. 23:00–02:00 хранится как 1380–1560.
  ///
  /// Пусто у всего, что стоит на шкале точкой: напоминание, заметка, платёж.
  /// Заполнено там, где у дела есть длительность, — тогда на шкале дня оно
  /// рисуется табличкой от [timeMinutes] до этого времени.
  final int? endMinutes;
  final DateTime memoryDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final MemoryStatus status;
  final int priority;
  final List<String> tags;
  final DateTime? remindAt;
  final String? reminderSoundUri;
  final String? reminderSoundName;
  final String? repeatRule;
  final String? projectId;
  final List<String> personIds;
  final String? placeId;

  /// Голосовые заметки записи по порядку записи.
  ///
  /// Их может быть несколько: раньше поле было одно, и вторая запись голоса
  /// затирала первую.
  final List<VoiceNote> voiceNotes;
  final List<String> imagePaths;
  final String? transcript;
  final String? seriesId;
  final int? amountMinor;
  final String? paymentCategory;
  final int? birthYear;
  final bool isGeneratedOccurrence;
  final bool isUndated;

  /// Текст записи без оформления — для поиска, уведомлений и названия.
  /// Сам [body] может хранить оформление ([StyledText]).
  String get plainBody => StyledText.plainOf(body);

  bool get isArchived => status == MemoryStatus.archived;

  bool get isDone => status == MemoryStatus.done;

  /// Настройка хранится и после выполнения, но действует только у активной записи.
  /// Для постановки сигнала отдельно проверяется время в wantsReminder.
  bool get hasActiveReminder =>
      status == MemoryStatus.active && remindAt != null;

  /// Все вложения записи одним списком: снимки и голосовые.
  ///
  /// Перечисление живёт здесь, а не у каждого, кому оно понадобилось: уборка
  /// файлов, резервная копия и синхронизация раньше повторяли его каждая
  /// по-своему, и добавление голосовых пришлось бы вносить в пять мест.
  List<String> get mediaReferences => [
        ...imagePaths,
        for (final note in voiceNotes) note.reference,
      ];

  MemoryItem copyWith({
    String? id,
    MemoryType? type,
    String? title,
    String? body,
    int? timeMinutes,
    int? endMinutes,
    bool clearTime = false,
    DateTime? memoryDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    MemoryStatus? status,
    int? priority,
    List<String>? tags,
    DateTime? remindAt,
    bool clearReminder = false,
    String? reminderSoundUri,
    String? reminderSoundName,
    bool clearReminderSound = false,
    String? repeatRule,
    bool clearRepeatRule = false,
    String? projectId,
    List<String>? personIds,
    String? placeId,
    List<VoiceNote>? voiceNotes,
    List<String>? imagePaths,
    String? transcript,
    String? seriesId,
    bool clearSeries = false,
    int? amountMinor,
    bool clearAmount = false,
    String? paymentCategory,
    bool clearPaymentCategory = false,
    int? birthYear,
    bool clearBirthYear = false,
    bool? isGeneratedOccurrence,
    bool? isUndated,
  }) {
    return MemoryItem(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      timeMinutes: clearTime ? null : timeMinutes ?? this.timeMinutes,
      endMinutes: clearTime ? null : endMinutes ?? this.endMinutes,
      memoryDate: memoryDate ?? this.memoryDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      tags: tags ?? this.tags,
      remindAt: clearReminder ? null : remindAt ?? this.remindAt,
      reminderSoundUri:
          clearReminderSound ? null : reminderSoundUri ?? this.reminderSoundUri,
      reminderSoundName: clearReminderSound
          ? null
          : reminderSoundName ?? this.reminderSoundName,
      repeatRule: clearRepeatRule ? null : repeatRule ?? this.repeatRule,
      projectId: projectId ?? this.projectId,
      personIds: personIds ?? this.personIds,
      placeId: placeId ?? this.placeId,
      voiceNotes: voiceNotes ?? this.voiceNotes,
      imagePaths: imagePaths ?? this.imagePaths,
      transcript: transcript ?? this.transcript,
      seriesId: clearSeries ? null : seriesId ?? this.seriesId,
      amountMinor: clearAmount ? null : amountMinor ?? this.amountMinor,
      paymentCategory:
          clearPaymentCategory ? null : paymentCategory ?? this.paymentCategory,
      birthYear: clearBirthYear ? null : birthYear ?? this.birthYear,
      isGeneratedOccurrence:
          isGeneratedOccurrence ?? this.isGeneratedOccurrence,
      isUndated: isUndated ?? this.isUndated,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'type': type.name,
      'title': title,
      'body': body,
      'timeMinutes': timeMinutes,
      'endMinutes': endMinutes,
      'memoryDate': memoryDate.toIso8601String(),
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      'status': status.name,
      'priority': priority,
      'tags': tags,
      'remindAt': remindAt?.toUtc().toIso8601String(),
      'reminderSoundUri': reminderSoundUri,
      'reminderSoundName': reminderSoundName,
      'repeatRule': repeatRule,
      'projectId': projectId,
      'personIds': personIds,
      'placeId': placeId,
      'voiceNotes': [for (final note in voiceNotes) note.toJson()],
      // Первая заметка дублируется старыми полями, чтобы устройство со
      // сборкой до 1.1.0 не потеряло голос совсем. Убрать, когда все
      // устройства обновятся.
      'audioPath': voiceNotes.isEmpty ? null : voiceNotes.first.reference,
      'audioDurationSeconds':
          voiceNotes.isEmpty ? null : voiceNotes.first.durationSeconds,
      'imagePaths': imagePaths,
      'transcript': transcript,
      'seriesId': seriesId,
      'amountMinor': amountMinor,
      'paymentCategory': paymentCategory,
      'birthYear': birthYear,
      'isGeneratedOccurrence': isGeneratedOccurrence,
      'isUndated': isUndated,
    };
  }

  factory MemoryItem.fromJson(Map<String, Object?> json) {
    return MemoryItem(
      id: json['id'] as String,
      type: MemoryType.values.byName(json['type'] as String),
      title: json['title'] as String,
      body: json['body'] as String? ?? '',
      timeMinutes: json['timeMinutes'] as int?,
      endMinutes: json['endMinutes'] as int?,
      memoryDate: DateTime.parse(json['memoryDate'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      status: MemoryStatus.values.byName(json['status'] as String),
      priority: json['priority'] as int? ?? 0,
      tags: (json['tags'] as List<dynamic>? ?? const []).cast<String>(),
      remindAt: switch (json['remindAt']) {
        final String value => DateTime.parse(value).toLocal(),
        _ => null,
      },
      reminderSoundUri: json['reminderSoundUri'] as String?,
      reminderSoundName: json['reminderSoundName'] as String?,
      repeatRule: json['repeatRule'] as String?,
      projectId: json['projectId'] as String?,
      personIds:
          (json['personIds'] as List<dynamic>? ?? const []).cast<String>(),
      placeId: json['placeId'] as String?,
      voiceNotes: _voiceNotesFromJson(json),
      imagePaths:
          (json['imagePaths'] as List<dynamic>? ?? const []).cast<String>(),
      transcript: json['transcript'] as String?,
      seriesId: json['seriesId'] as String?,
      amountMinor: json['amountMinor'] as int?,
      paymentCategory: json['paymentCategory'] as String?,
      birthYear: json['birthYear'] as int?,
      isGeneratedOccurrence: json['isGeneratedOccurrence'] as bool? ?? false,
      isUndated: json['isUndated'] as bool? ?? false,
    );
  }
}

/// Голосовые заметки из слепка записи.
///
/// Записи со сборок до 1.1.0 несут одно поле `audioPath`; из него получается
/// список из одной заметки. Условие уйдёт вместе с обратной совместимостью в
/// [MemoryItem.toJson].
List<VoiceNote> _voiceNotesFromJson(Map<String, Object?> json) {
  if (json['voiceNotes'] case final List<dynamic> notes) {
    return [
      for (final note in notes)
        VoiceNote.fromJson(Map<String, Object?>.from(note as Map)),
    ];
  }
  if (json['audioPath'] case final String reference) {
    return [
      VoiceNote(
        reference: reference,
        durationSeconds: json['audioDurationSeconds'] as int? ?? 0,
      ),
    ];
  }
  return const [];
}

/// Порядок записей внутри одного дня: по времени, а при равном времени — по
/// тому, что завели раньше.
int compareByVisibleTime(MemoryItem a, MemoryItem b) {
  final byTime = _visibleTimeMinutes(a).compareTo(_visibleTimeMinutes(b));
  return byTime != 0 ? byTime : a.createdAt.compareTo(b.createdAt);
}

/// Время, по которому запись стоит в дне. У записи без времени это час её
/// появления: иначе все такие записи слиплись бы в начале дня.
int _visibleTimeMinutes(MemoryItem item) {
  return item.timeMinutes ?? item.createdAt.hour * 60 + item.createdAt.minute;
}
