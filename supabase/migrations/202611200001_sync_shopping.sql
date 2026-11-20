-- Закупки: вкладка «Покупки» (20 ноября 2026).
--
-- Закупка уезжает в облако своей строкой вида shopping_list — тем же
-- зашифрованным слепком, что и остальные данные. Сервер её не читает.
--
-- Миграция пересобирает список видов целиком, поэтому догнать базу можно
-- одной этой миграцией: старые запускать не нужно, они вернут короткий
-- список. Пока она не выполнена, сервер отклонит первую же закупку, а с ней
-- — весь прогон: apply_sync_changes пишет изменения одной транзакцией.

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
    'shopping_list'
  )
);
