# Ежедневник V2

Дневник для Android и Windows: календарь, лента, записки, покупки, финансы,
аккаунты, графики смен, калькулятор и конвертер. Работает без сети,
синхронизация включается по желанию.

## Где что поправить

Страницы лежат в `lib/src/features`. У каждой папки две части: `ui` — как
выглядит, `state` — как работает.

| Что на экране | Папка |
| --- | --- |
| Календарь, день, праздники | `lib/src/features/calendar` |
| Лента | `lib/src/features/home_feed` |
| Записки | `lib/src/features/notes` |
| Запись, её редактор и архив | `lib/src/features/memory_items` |
| Повторы | `lib/src/features/recurrence` |
| Покупки | `lib/src/features/shopping` |
| Финансы, лимиты, чеки | `lib/src/features/finance` |
| Аккаунты | `lib/src/features/accounts` |
| Калькулятор, конвертер | `lib/src/features/calculator`, `lib/src/features/converter` |
| Графики смен | `lib/src/features/shift_schedules` |
| Настройки, темы, нажатия, будильники | `lib/src/features/settings` |
| PIN и отпечаток | `lib/src/features/security` |
| Резервные копии, синхронизация | `lib/src/features/backup`, `lib/src/features/sync` |
| Верхняя и нижняя панели | `lib/src/navigation` |

| Что поменять | Где |
| --- | --- |
| Любую надпись | `packages/ez_core/lib/src/localization` |
| Цвета, бумагу, кожу, кнопки | `packages/ez_design` |
| Правила: повторы, смены, праздники, счёт | `packages/ez_domain` |
| Базу, копии, облако | `packages/ez_data` |
| Картинки, шрифты, звуки | `assets` |

Остальные папки нужны сборке: `android`, `windows` и `web` — оболочки программы,
`shaders` — рисование бумаги и клавиш, `installer` и `tool` — установщик и
подготовка картинок, `supabase` — сервер синхронизации, `test`,
`integration_test` и `test_driver` — проверки.

В `RuStore Release` и `windows/release` лежат два последних выпуска, не больше.
`build` и `.dart_tool` — кэш, его можно удалять, он соберётся заново. Старый код
хранить копиями не нужно: он весь есть в истории git.

## Запуск

```powershell
flutter pub get
flutter run
```

Перед правкой откройте [`00_READ_THIS_FIRST.md`](00_READ_THIS_FIRST.md): он
короткий и говорит, какой документ нужен под задачу.
