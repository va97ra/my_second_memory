enum MemoryType {
  task,
  note,
  voiceNote,
  event,
  person,
  habit,
  goal,
  project,
  purchase,
  document,
  place,
  birthday,
  payment;

  String label(String languageCode) {
    final ru = languageCode == 'ru';
    return switch (this) {
      MemoryType.task => ru ? 'Задача' : 'Task',
      MemoryType.note => ru ? 'Заметка' : 'Note',
      MemoryType.voiceNote => ru ? 'Голос' : 'Voice',
      MemoryType.event => ru ? 'Событие' : 'Event',
      MemoryType.person => ru ? 'Человек' : 'Person',
      MemoryType.habit => ru ? 'Привычка' : 'Habit',
      MemoryType.goal => ru ? 'Цель' : 'Goal',
      MemoryType.project => ru ? 'Проект' : 'Project',
      MemoryType.purchase => ru ? 'Покупка' : 'Purchase',
      MemoryType.document => ru ? 'Документ' : 'Document',
      MemoryType.place => ru ? 'Место' : 'Place',
      MemoryType.birthday => ru ? 'День рождения' : 'Birthday',
      MemoryType.payment => ru ? 'Платёж' : 'Payment',
    };
  }
}

/// Виды, которые можно выбрать в редакторе записи.
///
/// Покупки здесь нет с 20 ноября 2026 (решение владельца): закупка —
/// отдельная вещь во вкладке «Покупки», и второй способ завести то же самое
/// запутал бы, где что лежит. Старая запись этого вида лежит как была, а в
/// редакторе открывается записью, как и другие снятые виды.
const editableMemoryTypes = [
  MemoryType.task,
  MemoryType.note,
  MemoryType.event,
  MemoryType.goal,
  MemoryType.project,
  MemoryType.document,
  MemoryType.place,
  MemoryType.birthday,
  MemoryType.payment,
];
