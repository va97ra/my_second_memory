/// Модели и чистые правила приложения.
///
/// Пакет не зависит от Flutter, от базы данных и от сети: всё здесь можно
/// выполнить и проверить без запуска приложения. Riverpod-провайдеры живут в
/// приложении, а не тут — провайдер это способ доставки, а не правило.
library;

export 'src/calculator/calculator_engine.dart';
export 'src/calculator/calculator_types.dart';
export 'src/finance/exchange_rates.dart';
export 'src/finance/finance_budget.dart';
export 'src/finance/finance_budget_progress.dart';
export 'src/finance/finance_category_total.dart';
export 'src/finance/finance_entry.dart';
export 'src/finance/finance_entry_date.dart';
export 'src/finance/finance_receipt.dart';
export 'src/finance/finance_spending_change.dart';
export 'src/finance/finance_summary.dart';
export 'src/finance/money_amount.dart';
export 'src/accounts/account_item.dart';
export 'src/calendar/holiday_calendar_service.dart';
export 'src/calendar/production_calendar.dart';
export 'src/calendar/iso_week.dart';
export 'src/calendar/workday_progress.dart';
export 'src/calendar/holiday_definition.dart';
export 'src/calendar/holiday_fixed_table.dart';
export 'src/calendar/holiday_observance_table.dart';
export 'src/calendar/holiday_occurrence.dart';
export 'src/calendar/holiday_russian_table.dart';
export 'src/feed/day_plan.dart';
export 'src/feed/feed_rules.dart';
export 'src/feed/memory_search.dart';
export 'src/search/hashtags.dart';
export 'src/search/search_index.dart';
export 'src/search/search_text.dart';
export 'src/search/search_totals.dart';
export 'src/memory/memory_item.dart';
export 'src/memory/reminder_plan.dart';
export 'src/memory/reminder_rules.dart';
export 'src/memory/memory_status.dart';
export 'src/memory/memory_title.dart';
export 'src/memory/memory_type.dart';
export 'src/memory/styled_text.dart';
export 'src/memory/voice_note.dart';
export 'src/recurrence/media_ownership.dart';
export 'src/recurrence/recurrence_occurrence_exception.dart';
export 'src/recurrence/recurrence_dates.dart';
export 'src/recurrence/recurrence_projection.dart';
export 'src/recurrence/recurrence_projection_service.dart';
export 'src/recurrence/recurrence_series.dart';
export 'src/recurrence/recurrence_split.dart';
export 'src/shopping/shopping_catalog.dart';
export 'src/shopping/shopping_expense.dart';
export 'src/shopping/shopping_hidden_template.dart';
export 'src/shopping/shopping_input.dart';
export 'src/shopping/shopping_item.dart';
export 'src/shopping/shopping_list.dart';
export 'src/shopping/shopping_section.dart';
export 'src/shifts/shift_alarm_times.dart';
export 'src/shifts/shift_presets.dart';
export 'src/shifts/shift_schedule.dart';
export 'src/shifts/shift_schedule_deduplication.dart';
export 'src/sync/list_changes.dart';
export 'src/sync/sync_backend_config.dart';
export 'src/sync/sync_merge.dart';
export 'src/sync/sync_models.dart';
export 'src/sync/sync_mutation_observer.dart';
export 'src/tools/tool_data.dart';
export 'src/tools/unit_converter.dart';
