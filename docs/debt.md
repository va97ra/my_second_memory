# Долг: чем код расходится с картой

Список ведётся вручную и обновляется в том же коммите, что и код: исчезло из
кода — исчезает и отсюда. Число строк не записано намеренно, оно меняется от
каждой правки. Сверено 31 декабря 2026.

## К разбору

```text
packages/ez_design/lib/src/themes/notebook/notebook_background.dart
   в одном файле три виджета: фон приложения, заливка листа, поверхность карточки

lib/src/features/shopping/ui/widgets/shopping_shelf.dart
   нижний лист растёт с каждой правкой; следующая должна вынуть из него список

lib/src/shared/ui/keycap_picker_sheet.dart
   вариант, сетка и столбик меню вместе; подпись столбика просится отдельно
```

## Сверх потолка осознанно

Второй ответственности внутри нет, резать нечего. Правило — в
[«Размерных потолках»](architecture.md#размерные-потолки).

**Таблицы и строки**

```text
packages/ez_domain/lib/src/calendar/holiday_fixed_table.dart
packages/ez_domain/lib/src/calendar/holiday_observance_table.dart
packages/ez_domain/lib/src/calendar/holiday_russian_table.dart
packages/ez_core/lib/src/localization/app_strings.dart
packages/ez_design/lib/src/themes/app_theme.dart
```

**Одна машина состояний или один инвариант**

```text
lib/src/features/recurrence/state/recurrence_series_controller.dart
   инвариант серии: настройки и правка вхождения держат его вместе. По двум
   объектам он уже был разложен, и так выросли три дефекта повторов
lib/src/features/recurrence/state/recurrence_legacy_repair.dart
   помеченный ремонт данных прошлых версий
lib/src/features/sync/state/sync_controller_impl.dart
   загрузка, вход, хранилище, прогон, фон, выход посреди прогона: одно
   состояние и время жизни ключа
lib/src/features/memory_items/state/memory_items_controller.dart
   одно хранилище записей и его состояние
```

**Одна анимация или один жест**

```text
packages/ez_design/lib/src/components/page_turn/page_turn_frame.dart
packages/ez_design/lib/src/components/page_motion/page_motion_frame.dart
packages/ez_design/lib/src/components/page_motion/page_motion_stage.dart
packages/ez_design/lib/src/components/page_swipe_area.dart
packages/ez_design/lib/src/components/pinned_sheet.dart
packages/ez_design/lib/src/components/seal/seal_flight.dart
packages/ez_design/lib/src/themes/notebook/leather_light.dart
```

**Экран или форма, которым осталось только связать вынутые части**

```text
lib/src/app/app.dart
lib/src/features/accounts/ui/account_editor_screen.dart
lib/src/features/memory_items/ui/memory_item_detail_screen.dart
lib/src/features/security/ui/security_gate.dart
lib/src/features/memory_items/ui/widgets/time_reminder_sheet.dart
lib/src/features/memory_items/ui/widgets/memory_sticker.dart
lib/src/features/memory_items/ui/widgets/inline_time_field.dart
lib/src/features/home_feed/ui/widgets/feed_day_rail.dart
```
