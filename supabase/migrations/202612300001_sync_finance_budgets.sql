-- Лимиты в финансах (30 декабря 2026).
--
-- Сумму, выделенную на поездку или ремонт, держит строка вида finance_budget;
-- к какому лимиту относится операция, записано в самой операции. Слепок
-- зашифрован, как и остальные.
--
-- Миграция пересобирает список видов целиком и заменяет собой
-- 202611200002_sync_shopping_templates.sql: догнать базу можно одной ею. Пока
-- она не выполнена, сервер отклоняет лимиты; всё остальное приложение успевает
-- отправить до них.

-- Замена одним ALTER, чтобы сбой проверки сохранил прежнее ограничение
-- даже при исполнении отдельных команд с автоподтверждением.
alter table public.sync_entities
drop constraint sync_entity_kind_supported,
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
    'shopping_hidden_template',
    'finance_budget'
  )
);
