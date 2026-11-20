-- Убранные заготовки закупок (20 ноября 2026).
--
-- Заготовку, убранную из разделов, отмечает строка вида
-- shopping_hidden_template: так она пропадает на всех устройствах, а не только
-- там, где её убрали. Слепок зашифрован, как и остальные.
--
-- Миграция пересобирает список видов целиком и заменяет собой
-- 202611200001_sync_shopping.sql: догнать базу можно одной ею. Пока она не
-- выполнена, сервер отклонит первую же отметку, а с ней — весь прогон.

alter table public.sync_entities
drop constraint if exists sync_entity_kind_supported;

alter table public.sync_entities
add constraint sync_entity_kind_supported
check (
  entity_kind in (
    'memory_item',
    'shift_schedule',
    'account',
    'recurrence_series',
    'recurrence_exception',
    'finance_entry',
    'tool_calculation',
    'tool_bookmark',
    'shopping_list',
    'shopping_hidden_template'
  )
);
