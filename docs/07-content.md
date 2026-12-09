# 07. Контент

Всё, что пользователь читает и из чего выбирает: готовые списки, достижения, категории, правила
тона. Документ для контент-менеджера: здесь можно править тексты, не трогая остальное ТЗ.
Тексты интерфейса (EN) — в [`04-onboarding-and-screens.md`](04-onboarding-and-screens.md), §6.

---

## 1. Шаблоны списков

18 шаблонов по 12 предметов. Точный состав переносится в `AlphaRank/Engine/Templates.swift` без изменений
(орфография и заглавные буквы важны — они видны пользователю). Эмодзи предмета указан только там,
где он очевиден; иначе предмет показывается с нейтральной подстановкой (первая буква выставочным шрифтом).

**Правила контента шаблонов**
- Темы только нейтральные: еда, развлечения, спорт, животные, путешествия, быт.
- Никакого здоровья, финансов, политики, религии, алкоголя и контента для взрослых. (Пиво и вино
  в списке «Drinks» убраны по этой причине.)
- Имена собственные и бренды — только текстом, без логотипов.
- Без эмодзи-флагов: для стабильного отображения в экспортируемых изображениях.
- Названия — до 40 символов, уникальны внутри шаблона.

### Еда 🍔

| № | Шаблон | Предметы |
|---|---|---|
| 1 | 🍕 **Pizza Toppings** | Pepperoni · Mushrooms · Extra cheese · Olives · Pineapple · Bacon · Jalapeños · Basil · Onions · Sausage · Spinach · Anchovies |
| 2 | 🍦 **Ice Cream Flavors** | Vanilla · Chocolate · Strawberry · Mint chocolate chip · Cookie dough · Pistachio · Salted caramel · Rocky road · Butter pecan · Mango · Lemon · Neapolitan |
| 3 | 🍔 **Fast Food Chains** | McDonald's · KFC · Burger King · Subway · Wendy's · Taco Bell · Chick-fil-A · Domino's · Pizza Hut · Five Guys · Popeyes · Chipotle |
| 4 | 🍜 **World Cuisines** | Italian 🍝 · Japanese 🍣 · Mexican 🌮 · Thai 🍜 · Indian 🍛 · Chinese 🥡 · French 🥐 · Korean 🍲 · Turkish 🥙 · Spanish 🥘 · Greek 🫒 · Lebanese 🧆 |
| 5 | ☕ **Drinks** | Coffee ☕ · Tea 🍵 · Hot chocolate 🍫 · Fresh juice 🧃 · Lemonade 🍋 · Cola 🥤 · Smoothie 🥤 · Water 💧 · Milkshake 🥛 · Matcha 🍵 · Hot apple cider 🍎 · Iced tea 🧊 |
| 6 | 🎃 **Halloween Candy** | Snickers · Kit Kat · Twix · M&M's · Reese's Peanut Butter Cups · Skittles · Sour Patch Kids · Toblerone · Ferrero Rocher · Gummy bears · Candy corn · Lollipops 🍭 |

### Кино и ТВ 🎬

| № | Шаблон | Предметы |
|---|---|---|
| 7 | 🎬 **Movies of the 90s** | Pulp Fiction · The Matrix · Titanic · Jurassic Park · Forrest Gump · The Lion King · Terminator 2 · Home Alone · Toy Story · Fight Club · The Silence of the Lambs · Groundhog Day |
| 8 | 🎄 **Holiday Movies** | Home Alone · Elf · Die Hard · The Grinch · Love Actually · It's a Wonderful Life · The Polar Express · Miracle on 34th Street · Bad Santa · The Nightmare Before Christmas · Gremlins · Jingle All the Way |
| 9 | 📺 **Binge-worthy TV Shows** | Breaking Bad · The Wire · The Sopranos · Game of Thrones · Stranger Things · Friends · The Office · Fleabag · Chernobyl · Succession · Black Mirror · Severance |
| 10 | 🦸 **Superheroes** | Spider-Man · Batman · Superman · Wonder Woman · Iron Man · Thor · Hulk · Black Panther · Captain America · Deadpool · Wolverine · Doctor Strange |

### Музыка 🎵

| № | Шаблон | Предметы |
|---|---|---|
| 11 | 🎤 **Music Genres** | Pop · Rock · Hip-hop · Jazz · Classical · Electronic · R&B · Country · Reggae · Metal · Soul · Punk |

### Спорт ⚽

| № | Шаблон | Предметы |
|---|---|---|
| 12 | ⚽ **Football Legends** | Lionel Messi · Cristiano Ronaldo · Pelé · Diego Maradona · Zinedine Zidane · Ronaldinho · Ronaldo Nazário · Kylian Mbappé · Johan Cruyff · Franz Beckenbauer · Andrés Iniesta · Luka Modrić |
| 13 | 🏀 **NBA All-Time Greats** | Michael Jordan · LeBron James · Kobe Bryant · Kareem Abdul-Jabbar · Magic Johnson · Larry Bird · Tim Duncan · Shaquille O'Neal · Stephen Curry · Kevin Durant · Bill Russell · Wilt Chamberlain |

### Игры 🎮

| № | Шаблон | Предметы |
|---|---|---|
| 14 | 🎮 **Video Game Classics** | Tetris · Minecraft · The Legend of Zelda: Breath of the Wild · Super Mario 64 · The Witcher 3 · Dark Souls · Portal · Half-Life 2 · Pac-Man · GTA V · Elden Ring · Doom |

### Животные 🐶

| № | Шаблон | Предметы |
|---|---|---|
| 15 | 🐶 **Dog Breeds** | Labrador · Golden Retriever · German Shepherd · French Bulldog · Beagle · Poodle · Corgi · Husky · Dachshund · Border Collie · Boxer · Chihuahua |

### Путешествия ✈️

| № | Шаблон | Предметы |
|---|---|---|
| 16 | 🌴 **Dream Destinations** | Japan 🗻 · Italy 🍕 · Iceland 🌋 · New Zealand 🏔️ · Thailand 🏝️ · Greece 🏛️ · Brazil 🌴 · Canada 🍁 · Morocco 🐪 · Australia 🦘 · Switzerland ⛰️ · Mexico 🏖️ |

### Лайфстайл ✨

| № | Шаблон | Предметы |
|---|---|---|
| 17 | ☀️ **Ways to Spend a Summer Day** | Beach day 🏖️ · Pool party 🏊 · Road trip 🚗 · Camping ⛺ · City break 🏙️ · Music festival 🎶 · Theme park 🎢 · Hiking 🥾 · Picnic 🧺 · Bike ride 🚲 · Barbecue 🍖 · Stargazing 🌌 |
| 18 | 🚗 **Car Brands** | Ferrari · Porsche · Tesla · BMW · Mercedes-Benz · Audi · Toyota · Lamborghini · Ford · Honda · Jeep · Rolls-Royce |

Формат записи в `Templates.swift`:

```ts
export interface TemplateItem { name: string; emoji?: string }
export interface Template {
  id: string;          // 'pizza-toppings'
  title: string;       // 'Pizza Toppings'
  emoji: string;       // '🍕'
  category: CategoryId;
  items: TemplateItem[];
}
```

---

## 2. Достижения

| ID | Название | Условие | Текст в профиле |
|---|---|---|---|
| `first_duel` | First Duel | Ответить на первый дуэль | Everyone starts here. |
| `first_alpha` | Crowned | Завершить первый рейтинг | Your first Alpha. |
| `no_regrets` | No Regrets | Завершить рейтинг с `undos = 0` и без активных ничьих | You never looked back. |
| `photo_finish` | Photo Finish | Назвать ничьёй 10 дуэлей | Some calls are just too close. |
| `run_it_back` | Run It Back | Изменить результат реваншем | Second thoughts, better ranking. |
| `underdog` | Upset Alert | Предмет с сидом 5+ финиширует первым | Nobody saw it coming. |
| `true_to_seed` | True to Seed | Первый по вводу побеждает | You knew all along. |
| `big_bracket` | Big Bracket | Завершить рейтинг из 32+ предметов | A real marathon. |
| `ranking_machine` | Ranking Machine | Завершить 10 рейтингов | Ten lists and counting. |
| `duelist` | 500 Duels | Ответить на 500 дуэлей | Half a thousand choices. |
| `on_a_roll` | On a Roll | Серия из 7 дней | Seven days in a row. |
| `your_turn` | Your Turn | Отправить челлендж-ссылку | Let's see what they've got. |
| `challenge_accepted` | Challenge Accepted | Завершить рейтинг из челленджа | You showed up. |
| `twin_taste` | Twin Taste | Совпадение 90%+ с другим рейтингом | Great minds. |
| `clash` | Alpha of Alphas | Завершить «Битву чемпионов» | One champion to rule them all. |
| `blitz_champion` | Blitz Champion | Завершить рейтинг из 8+ предметов в Блице | *(открывается в версии 1.1 — с Блиц-режимом)* |

Условия считаются чистой функцией `evaluateAchievements(profile, lists, event)`; в интерфейсе
достижение `blitz_champion` до появления Блица показывается серым с пометкой «Coming in v1.1».

---

## 3. Категории

| ID | Название (EN) | Название (RU) | Эмодзи |
|---|---|---|---|
| `food` | Food | Еда | 🍔 |
| `movies` | Movies & TV | Кино и сериалы | 🎬 |
| `music` | Music | Музыка | 🎵 |
| `sports` | Sports | Спорт | ⚽ |
| `games` | Games | Игры | 🎮 |
| `animals` | Animals | Животные | 🐶 |
| `travel` | Travel | Путешествия | ✈️ |
| `lifestyle` | Lifestyle | Лайфстайл | ✨ |
| `other` | Other | Другое | 📦 |

---

## 4. Уровни

| Уровень | Порог опыта | Название (EN) | Название (RU) |
|---:|---:|---|---|
| 1 | 0 | Rookie | Новичок |
| 2 | 100 | Challenger | Претендент |
| 3 | 300 | Contender | Соискатель |
| 4 | 600 | Duelist | Дуэлянт |
| 5 | 1000 | Quarterfinalist | Четвертьфиналист |
| 6 | 1500 | Semifinalist | Полуфиналист |
| 7 | 2100 | Finalist | Финалист |
| 8 | 2800 | Champion | Чемпион |
| 9 | 3600 | Grand Champion | Гранд-чемпион |
| 10 | 4500 | Alpha | Альфа |

---

## 5. Вердикты сравнения

| Совпадение | EN | RU |
|---|---|---|
| ≥ 90% | Twin taste 👯 | Один вкус на двоих 👯 |
| 70–89% | Great minds | Мыслим одинаково |
| 50–69% | Friendly rivalry | Дружеское соперничество |
| 30–49% | Debatable taste | Вкусы спорят |
| < 30% | Opposites attract | Противоположности притягиваются |

---

## 6. Звуки

Три коротких звука, ≤ 30 КБ каждый, в бандле (`src/assets/sounds/`): `tap` (выбор в дуэли),
`whoosh` (смена пары), `fanfare` (Альфа). Источник — сгенерированные или CC0; каждый файл
записывается в `CREDITS.md` с лицензией. Звук по умолчанию выключен.

---

## 7. Тон и правила текстов

- Коротко и по делу. Одно предложение — одна мысль.
- Без канцелярита и без технических слов: пользователь не должен видеть «schemaVersion», «JSON», «фаза».
- Ошибки — спокойные, с действием: что случилось и что нажать.
- Восклицательные знаки — только в моментах победы («YOUR ALPHA»).
- Названия предметов пользователь вводит свои; приложение никогда не «исправляет» их.

## 8. Русская локаль

- Обращение на «ты» (как в большинстве развлекательных приложений).
- Термины: список, предмет, дуэль, раунд, финал, Альфа, тир, пьедестал, реванш, челлендж.
- «Too close» → «Примерно равно»; «Grand Final» → «Финал»; «Alpha» → «Альфа»;
  «Rank together» → «Ранжируем вместе»; «Clash of Champions» → «Битва чемпионов».
- Числа и даты — через `Intl` с локалью `ru`.
