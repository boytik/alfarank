# 08. Готовность к App Store

Документ отвечает на два вопроса исходной спецификации: как не получить отказ по пунктам
**4.2 (Minimum Functionality)** и **4.3 (Spam)** — и что ещё нужно сделать до отправки.

> Цитаты правил приведены по состоянию на **9 декабря 2026** с сайта Apple
> (developer.apple.com/app-store/review/guidelines). Правила меняются: перед отправкой сверьтесь
> с действующей редакцией. Всё ниже — снижает риск, но не гарантирует приём.

---

## 1. Что говорят правила

| Пункт | Цитата (EN) | Вывод для нас |
|---|---|---|
| **4.2 Minimum Functionality** | «Your app should include features, content, and UI that elevate it beyond a repackaged website. If your app is not particularly useful, unique, or "app-like," it doesn't belong on the App Store. If your App doesn't provide some sort of lasting entertainment value or adequate utility, it may not be accepted.» | Нужны настоящая глубина, «приложенность» и длительная ценность — не обёртка |
| **4.2.6** | «Apps created from a commercialized template or app generation service will be rejected unless they are submitted directly by the provider of the app's content.» | Приложение отправляет владелец контента со своего аккаунта разработчика |
| **4.3 (a)** | «Don't create multiple Bundle IDs of the same app…» | Один Bundle ID; все вариации — внутри одного приложения |
| **4.3 (b)** | «Don't submit apps that are indistinguishable from what's already widely available… we will not accept new submissions unless they offer a meaningfully different or improved experience.» | Тир-листы и «выбор из двух» — распространённая категория. Отличие должно быть ощутимым |
| **4.1 Copycats (a)** | «Come up with your own ideas… Don't simply copy the latest popular app on the App Store, or make some minor changes to another app's name or UI…» | Своя иконка, свой визуальный язык, свои экраны |
| **2.5.2** | «Apps should be self-contained in their bundles… nor may they download, install, or execute code which introduces or changes features or functionality of the app…» | Весь код и контент — в бандле; ничего не грузится из сети |
| **5.1.1 (i)** | «All apps must include a link to their privacy policy in the App Store Connect metadata field and within the app in easily accessible manner.» | **Нужна страница политики конфиденциальности** — даже если данные не собираются |
| **5.1.1 (ii)** | «Ensure your purpose strings clearly and completely describe your use of the data.» | Тексты разрешений — точные и понятные |

---

## 2. Защита от 4.2: «это приложение, а не сайт»

Каждый пункт — доказательство, которое видно на ревью и в скриншотах.

| Требование правила | Чем закрываем |
|---|---|
| Не «переупакованный сайт» | Нативные паттерны: жесты, тактильные отклики, системная шторка шаринга, системный выбор фото, локальные уведомления (P2). Веб-просмотра нет |
| App-like | Онбординг с живой дуэлью, церемония Альфы, подиум, переключение тем, работа в самолётном режиме |
| Useful | Полный рейтинг из любых списков за минуты; добавление без переранжирования; реванш; резервные копии |
| Unique | Финал за Альфу (гарантирован алгоритмом), цели «Пьедестал» и «Альфа», челленджи без аккаунтов, «Битва чемпионов», совместный рейтинг (P2) |
| Lasting entertainment value | 18 шаблонов, достижения, уровень, серия дней, статистика, сравнение вкусов |

**Чек-лист «приложенности»** (проверяется перед отправкой):

- [ ] Работает полностью офлайн, в том числе после первой установки
- [ ] Тактильные отклики на выбор, Альфу, отмену
- [ ] Шаринг открывает системную шторку; сохранение карточки — в медиатеку
- [ ] Заставка, иконки всех размеров, строка состояния в цвет темы
- [ ] Системный «назад» и свайп с края работают на обычных экранах; на дуэли Back открывает диалог, обход подтверждения исключён
- [ ] Нет элементов, похожих на веб-страницу: адресной строки, «хлебных крошек», гиперссылок внутри приложения
- [ ] Нет ни одного удалённого ресурса: шрифты, звуки, шаблоны — в бандле

**Чего избегать:** пустых разделов «чтобы было», заглушек, экранов «скоро», ссылок на сайт
вместо функции. Пункт 2.1 (App Completeness) отказывает за любое из этого.

---

## 3. Защита от 4.3 и 4.1: отличие и обособленность

### 3.1. Отличие от «широко доступного»

В App Store много тир-листов и приложений «выбери из двух». Наше отличие должно быть
сформулировано и заметно в первых трёх скриншотах:

1. **Дуэль как основной жест** — не перетаскивание, не звёзды.
2. **Гарантированный Финал** за Альфу в каждом списке.
3. **Три цели** — полный рейтинг, пьедестал, только Альфа.
4. **Челленджи без аккаунтов и серверов** — ссылкой.
5. **Предметы добавляются без полного переранжирования**, реванш переранжирует один предмет.

### 3.2. Обособленность от других приложений разработчика

Если у аккаунта уже есть похожие приложения (в исходнике упомянуто «Alpha Academy»), ревьюер
может счесть новое приложение «вариантом того же». Поэтому **ни один видимый элемент не повторяется**:

| Элемент | Требование |
|---|---|
| Иконка | своя композиция (подиум с короной), не общая с другими приложениями |
| Палитра | тёплая бумага + красный/синий/золотой ([`05-design-system.md`](05-design-system.md)) — не палитра других приложений |
| Шрифт | Системный SF Pro condensed для спортивной типографики |
| Первый экран и онбординг | своя структура, свои иллюстрации, свои тексты |
| Скриншоты и описание | свои; не переиспользовать шаблоны метаданных |
| Ключевики | не совпадать с набором ключей других приложений аккаунта |
| Bundle ID | один на приложение; никаких «Alpha Rank Pro», «Alpha Rank Lite» и т. п. |

Имя «Alpha Rank» само по себе — не проблема; проблемой выглядит одинаковый *вид*.

### 3.3. Отправка

- Приложение отправляет владелец контента со своего аккаунта разработчика (4.2.6).
- Никаких «сгенерировано сервисом X» в описании, названии или на экранах.
- Одна версия приложения на все вариации списков (4.3 a).

---

## 4. Приватность и разрешения

### 4.1. Какие данные и где

| Данные | Где хранятся | Покидают устройство? |
|---|---|---|
| Списки, дуэли, профиль, настройки | JSON в Application Support на устройстве | нет |
| Фото предметов | файловое хранилище приложения на устройстве | нет |
| Резервная копия | только когда пользователь сам её экспортировал | по выбору пользователя |
| Имя (необязательное) | на устройстве; попадает в ссылки-челленджи, если пользователь их создаёт | по выбору пользователя |

**Приложение не собирает ничего.** В App Store Connect → App Privacy: «Data Not Collected».
Запрос на отслеживание (App Tracking Transparency) не нужен — отслеживания нет.

### 4.2. Политика конфиденциальности — обязательна

По 5.1.1 (i) ссылка нужна **в метаданных App Store Connect и внутри приложения** (у нас — в
Настройках → About; открывается в Safari только по тапу, текст доступен офлайн). До Фазы 6 нужно:

- разместить статическую страницу по постоянному адресу (например, `https://<домен>/privacy`);
- в тексте прямо сказать: данные хранятся только на устройстве, не собираются, не передаются
  третьим лицам; удаление — удалением приложения или кнопкой «Delete all data»;
- указать дату и контакт для вопросов.

### 4.3. Разрешения

Запрашиваются **только по действию пользователя**, никогда — при запуске или в онбординге.

| Разрешение | Когда запрашивается | `Info.plist` | Текст (EN) |
|---|---|---|---|
| Добавление в медиатеку | пользователь нажал «Save to photos» | `NSPhotoLibraryAddUsageDescription` | Alpha Rank saves a ranking card to your photo library only when you tap “Save to photos”. |
| Медиатека (выбор фото) | пользователь нажал «добавить фото» | `не требуется для PhotosPicker | Alpha Rank adds a photo to your list item only when you choose it. |
| Уведомления (P2) | пользователь нажал «Remind me» | — (системный запрос) | — |

Камера не используется — ключ `NSCameraUsageDescription` не добавлять. Русские тексты — те же по смыслу.

### 4.4. Манифест приватности

В основном app target — PrivacyInfo.xcprivacy. Проверить фактические required reason API
по [документации Apple](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api).
Указать только действительно используемые категории и соответствующие разрешённые причины.
NSPrivacyTracking = false, tracking domains и collected data types — пустые.
Сверить итоговый privacy report из Xcode Archive. Сторонних SDK нет.

---

## 5. Метаданные

Основная локаль App Store Connect — English (U.S.); русская дополнительная. Только iPhone в 1.0. Проверить актуальные требования SDK, размеры скриншотов и возрастной рейтинг перед отправкой.

| Поле | Значение | Лимит |
|---|---|---|
| Название | `Alpha Rank: Duel & Rank Lists` | 29 / 30 символов. Занятость имени проверить перед подачей |
| Подзаголовок | `Two at a time to your #1` | 24 / 30 |
| Ключевые слова | `tier list,rank,ranking,versus,duel,tournament,bracket,pairwise,favorites,top ten,list maker` | 91 / 100 |
| Категория | Entertainment; вторичная — Utilities | — |
| Возрастной рейтинг | 4+ | — |
| Цена | Бесплатно; без встроенных покупок | — |
| Copyright | `© <год> <владелец>` | — |

### Описание (структура)

1. Первые три строки (видны до «Ещё»): *Rank anything. Two at a time, down to your number one.*
2. Как это работает — три шага.
3. Возможности списком: дуэли, тиры, Финал за Альфу, три цели, добавление без переранжирования,
   реванш, статистика, челленджи, сравнение, «Битва чемпионов», достижения, 18 шаблонов.
4. Закрытие: *No accounts. No ads. Everything stays on your device.*
5. Ссылки: поддержка, политика конфиденциальности.

### Скриншоты (6, для 6.9″ и 6.5″; с подписями)

| № | Экран | Подпись |
|---|---|---|
| 1 | Дуэль | Two at a time. Just tap. |
| 2 | Финал за Альфу | Every list ends with a final. |
| 3 | Рейтинг с подиумом | Your Alpha, with tiers. |
| 4 | Статистика | Your biggest upset. Your hardest call. |
| 5 | Шаринг-карточка | Share your ranking as a card. |
| 6 | Сравнение / челлендж | Challenge a friend. Compare tastes. |

---

## 6. Note for Review (шаблон)

```
Alpha Rank is a local-only ranking app. The user adds a list of any items and ranks them
through pairwise duels; the app builds a full ranking with tiers, stats and a share card.

There are no accounts and no backend. All data is stored on the device. The app collects
no data, makes no network requests and includes no analytics, advertising or tracking SDKs.
All code and content are bundled with the app.

To review:
1. Tap "Try a duel" in onboarding, or "Skip".
2. Templates → "Pizza Toppings" → Start dueling (about 20–30 quick taps).
3. The result screen shows the ranking: tiers, drag to reorder, Share (card image / text),
   Stats, "Add items" (the new item is placed with a few targeted duels).
4. "Challenge a friend" produces a custom-scheme link and copyable code that contains the list (no server). Import the code in My lists on another installation.

Photos: the user may optionally attach a photo to an item through the system photo picker,
and may save a share card to the photo library. Both happen only on explicit user action.
```

---

## 7. Чек-лист перед отправкой

- [ ] `./scripts/check.sh` зелёный; нативный Xcode Archive подписан, содержит один .app без .appex
- [ ] Приложение работает в самолётном режиме с чистой установки
- [ ] Ни одного запроса разрешения при первом запуске и в онбординге
- [ ] В настройках есть ссылка на политику конфиденциальности; страница опубликована
- [ ] App Privacy: «Data Not Collected»; поля заполнены
- [ ] `PrivacyInfo.xcprivacy` добавлен; категории сверены с документацией Apple
- [ ] Тексты разрешений соответствуют §4.3
- [ ] Иконки всех размеров и сплеш-скрин без «рыбы»
- [ ] Метаданные и скриншоты не повторяют другие приложения аккаунта
- [ ] Название свободно; на товарный знак не посягает
- [ ] В приложении нет заглушек, «Coming soon» вместо функций (кроме помеченной в профиле), битых ссылок
- [ ] Пройден TestFlight на реальных устройствах
- [ ] Note for Review заполнено (шаблон в §6)

---

## 8. Если пришёл отказ

| Отказ по | Что делать |
|---|---|
| 4.2 | В ответе в Resolution Center перечислить конкретные возможности и нативные интеграции (§2). Если не помогло — усилить приложение: локальные уведомления и улучшение основных нативных сценариев без extensions; затем повторно отправить с обновлённым Note for Review |
| 4.3 (b) | Показать отличие: Финал за Альфу, три цели, челленджи без сервера, «Битва чемпионов». Проверить, что скриншоты и описание передают отличие с первого экрана |
| 4.3 (a) / 4.1 | Убедиться, что нет нескольких Bundle ID и что визуал не повторяет другие приложения аккаунта; при совпадении — переработать иконку, палитру, первые экраны |
| 2.1 | Убрать всё, что ревьюер может счесть заглушкой; повторить путь из Note for Review на чистом устройстве |
| 5.1.1 | Опубликовать политику конфиденциальности, добавить ссылку в метаданные и в приложение |

Не создавать новое приложение с другим Bundle ID ради обхода отказа — это прямой путь к 4.3 (a).
