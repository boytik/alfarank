# 06. Архитектура нативного iOS-приложения

## 1. Общая схема

SwiftUI Views → @MainActor @Observable AppStore → чистый Engine / DataRepository / PlatformServices.
Движок зависит только от Swift Standard Library и Foundation; не импортирует SwiftUI, UIKit и не выполняет I/O.
Все модули — группы файлов одного приложения, не отдельные библиотеки.

## 2. Стек и границы

- Swift 6, строгая проверка concurrency; SwiftUI, Observation, Foundation, UIKit только для системных API.
- Минимальная версия iOS 17.0; iPhone-first, адаптация к компактной и широкой ширине, без отдельного iPad-продукта.
- Xcode: актуальная стабильная версия, удовлетворяющая требованиям App Store на дату отправки.
- Один распространяемый application target `AlphaRank`, один Bundle ID. Допустимы только отдельные тестовые targets, не входящие в архив приложения.
- Ноль сторонних пакетов, CocoaPods, SDK, UI-китов. Нет WidgetKit extension, Live Activities, App Clip, watchOS, Share Extension, App Groups, облака, WebView и веб-сборки.
- Системные контролы, NavigationStack, TabView, sheet, alert, confirmationDialog, PhotosPicker, SF Symbols. Фирменные карточки и подиум — собственные SwiftUI View/Shape.
- Системный шрифт SF Pro с condensed width для заголовков; без внешних шрифтов.

## 3. Структура

```
AlphaRank.xcodeproj
AlphaRank/
  App/                  AlphaRankApp.swift, AppStore.swift, Route.swift
  Engine/               Types.swift, Plan.swift, Rounds.swift, Tiers.swift,
                        Stats.swift, Text.swift, Compare.swift, ShareCodec.swift,
                        Achievements.swift, Templates.swift
  Data/                 Schema.swift, Repository.swift, PhotoStore.swift,
                        Migrations.swift, Backup.swift
  Platform/             Haptics.swift, Sound.swift, Share.swift, Photos.swift,
                        Notifications.swift
  Features/             Onboarding, Home, ListEditor, Templates, PreDuel, Duel,
                        Ranking, Stats, Share, Challenge, Compare, Champions,
                        Profile, Settings
  DesignSystem/         Tokens.swift, Components/
  Resources/            Assets.xcassets, Localizable.xcstrings,
                        InfoPlist.xcstrings, PrivacyInfo.xcprivacy, Sounds/
AlphaRankTests/
AlphaRankUITests/
scripts/                check.sh, check-localizations.swift
reference/              неизменяемый эталон алгоритма
```

## 4. Поток данных

Тап → блокировка повторного ответа → AppStore.answer → добавление Duel в кандидат нового состояния →
атомарная запись → plan(snapshot:) → следующий вопрос или готовый порядок → публикация состояния и переход.
При ошибке записи не подтверждать дуэль и не переходить; показать Retry / Export data.
Snapshot содержит goal, phase (по умолчанию rank), активные items по seed, order без pending,
pending, above и только неаннулированные duels. Не сохранять Ask или внутреннюю очередь планировщика.

## 5. Хранение

### 5.1. Логический контракт данных

Ниже сохранён язык описания исходной JSON-схемы, не язык реализации. В Swift — Codable structs/enums,
enum raw values точно соответствуют строкам контракта; ID = UUID().uuidString, даты — Int64
миллисекунд Unix epoch. Optionals соответствуют null; tierCuts проверяются на четыре значения.

```ts
interface AppData {
  schemaVersion: number;        // 1 на старте
  lists: RankList[];
  profile: Profile;
  settings: Settings;
  onboarding: { step: number; done: boolean };
}

interface RankList {
  id: string;
  title: string;
  emoji: string;
  category: CategoryId;
  accent: AccentId;               // 'red' | 'blue' | 'gold' | 'green' | 'slate' | 'ink'
  status: 'draft' | 'ranking' | 'done' | 'archived';
  goal: Goal;                     // 'full' | 'podium' | 'top1'
  mode: 'classic' | 'blitz';
  items: Item[];
  duels: Duel[];                  // полный лог, включая voided
  order: string[];                // порядок движка, лучший первый
  manualOrder: string[] | null;   // ручной порядок или null
  tierCuts: [number, number, number, number] | null;
  undos: number;                  // счётчик отмен в этом списке (для статистики и достижений)
  phase: 'rank' | 'insert' | null;
  pending: string[];
  above: string | null;
  revealSeen: boolean;
  pinned: boolean;
  createdAt: number;
  updatedAt: number;
  completedAt: number | null;
  source: ListSource | null;      // blank | template | challenge | champions
}

interface Item {
  id: string;
  name: string;
  emoji: string | null;
  photo: string | null;           // ключ в PhotoStore
  seed: number;
  unranked: boolean;
  createdAt: number;
}

interface Duel {
  id: string;
  aId: string;
  bId: string;
  winnerId: string | null;        // null = ничья
  decisionMs: number;
  mode: 'classic' | 'blitz' | 'rematch' | 'consistency';
  kind: 'rank' | 'bracket' | 'insert';
  round: number;
  createdAt: number;
  voided: boolean;
}

interface Profile {
  name: string | null;
  xp: number;
  streak: { count: number; lastDay: string | null };
  achievements: Record<string, number>;          // id → время открытия
  totals: { duels: number; listsDone: number; ties: number; undos: number; timeMs: number };
  preferredCategories: CategoryId[];
  coachMarks: string[];
  comparesSeen: string[];                        // пары списков, за которые уже дан опыт
}

interface Settings {
  theme: 'system' | 'light' | 'dark';
  accent: AccentId;
  sound: boolean;                                // по умолчанию false
  haptics: boolean;                              // по умолчанию true
  blitzSeconds: 2 | 3 | 5;                       // по умолчанию 3
  language: 'en' | 'ru';
}
```

Дополнительные поля ListSource, challengeKey, совместного рейтинга и других фич — по 02; добавлять
в схему с миграцией, если появились после первого релиза.

### 5.2. Адаптеры

- DataRepository: load, save, export, import, reset; actor сериализует I/O; JSONEncoder/JSONDecoder.
- PhotoStore: put/get/remove/list, хранит JPEG 512×512 отдельно, через FileManager.
- Приложение хранит файлы в Application Support/AlphaRank/: app-data.json, Photos/<UUID>.jpg,
  Recovery/<timestamp>.json. Исключить из автоматического iCloud backup через системный resource value;
  пользователь может вручную экспортировать резервную копию. Не хранить пользовательские данные в Caches.
- Файлы защищены системной Data Protection; атомарная запись, безопасные имена, никаких произвольных путей из импорта.

### 5.3. Сохранение

Обычные изменения — debounce 200 мс; при ответе, отмене и выходе из дуэли — await flushSave до перехода.
При scenePhase inactive/background завершить ожидающую запись; не полагаться на событие завершения процесса.
На старте дождаться загрузки, затем открыть экран. Последний успешный снимок не перезаписывать при ошибке.

### 5.4. Версии и лимиты

schemaVersion = 1. Последовательные миграции в Migrations.swift; неизвестная более новая версия
не перезаписывается. Импорт сначала проверяет всю схему, IDs, ссылки, лимиты и фото во временном каталоге,
затем заменяет данные атомарно. Повреждённый файл сохраняется в Recovery до явного удаления.
Storage used показывает фактический объём файлов; предупреждение при нехватке места, без искусственной квоты веб-хранилища.

## 6. Платформенные адаптеры

| Возможность | Apple API |
|---|---|
| Тактильный отклик | UIImpactFeedbackGenerator, UISelectionFeedbackGenerator, UINotificationFeedbackGenerator |
| Звук | AVFoundation, локальные звуки, уважение silent mode |
| Выбор фото | PhotosPicker (без доступа ко всей медиатеке), ImageIO downsample |
| Сохранение фото | PhotoKit, add-only разрешение по тапу |
| Шаринг | ShareLink / UIActivityViewController; ImageRenderer с явным scale для точных пикселей |
| Бэкап | fileExporter/fileImporter, security-scoped URL с корректным закрытием |
| Напоминания P2 | UserNotifications, deep link во внутренний Route |
| Локализация | String Catalog, English development region, явная настройка locale, FormatStyle |

Все обёртки тестируются через протоколы и тестовые doubles. Разрешения только по действию.

## 7. Кодек челленджей

Публичный формат: `alpharank://c/<код>` и `alpharank://r/<код>`, URL Types в основном target;
приём через onOpenURL и явную вставку кода/ссылки в My lists → Import challenge/result.
В 1.0 отправитель использует `0.<base64url(UTF8 JSON)>` без padding; никакого сервера/домена.
Кодек v1 проверяет до декодирования длину < 4096 символов, тип, версию, поля, размеры и индексы.
Если payload слишком длинный, предложить сократить список/названия; никогда не обрезать автоматически.
`key` — FNV-1a 32-bit по каноническому UTF-8 JSON челленджа: стабильный порядок ключей, без пробелов,
без экранирования slash. Фиксированные тест-векторы. См. F-28/F-29.
Ссылки могут не быть кликабельны в мессенджере; отправляем также копируемый код, инструкцию установить
Alpha Rank и вставить код. Без установки приложение не открывается; автоматический deferred deep link вне рамок.
Префикс 1. из прежнего веб-проекта не выпускается и не поддерживается: приложение ещё не релизилось.

## 8. Ошибки

Ожидаемые ошибки загрузки, валидации, сохранения и платформенных сервисов — Swift Error,
перехват на границе AppStore, локализованный alert/recovery screen (F-37). SwiftUI fatal errors
не перехватываются: предотвращать force unwrap и проверять инварианты тестами. Повреждённое фото —
эмодзи-заглушка. Неизвестная версия — отказ без изменения исходника. Невалидная ссылка — S21/S22 с сообщением.
Логи в OSLog без пользовательских данных.

## 9. Производительность

| Показатель | Бюджет | Проверка |
|---|---|---|
| plan() n=64 | < 5 мс | XCTest measure, Release на устройстве |
| Холодный запуск | < 2 с | XCTest launch metrics / Instruments |
| Шаринг | < 300 мс для среднего размера | XCTest measure на устройстве |
| Ответ | без заметного лага | Instruments; один переход на один ответ |
| Размер | без сторонних runtime и лишних ресурсов | Xcode archive size report |

## 10. Приватность

Нет URLSession/networking, аналитики, рекламы, iCloud/CloudKit. Внешняя политика открывается в Safari
только по явному нажатию, текст также доступен офлайн. Системный шаринг — только по инициативе пользователя;
все ресурсы приложения локальные. PrivacyInfo.xcprivacy в основном target, причины required reason API
по фактическому использованию, см. 08 §4.

## 11. CI

GitHub Actions на macOS, shared scheme AlphaRank, проверка локализаций и xcodebuild build/test
через scripts/check.sh; без секретов и подписи для симулятора. Сохранить xcresult в артефактах.
Проверять доступный simulator destination (параметр DESTINATION), не полагаться на жестко заданную версию CI образа.
Подписанный Archive для App Store создаётся владельцем отдельно.

## 12. Антипаттерны

Не сохранять производные рекорды/тиры или состояние plan; не вызывать I/O из Views; не дублировать
алгоритм, не использовать сторонние SDK, не создавать дополнительные распространяемые targets.
