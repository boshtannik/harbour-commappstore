# API Harpoon Store — справочник для клиента

**Дата исследования:** 06.12.2026
**Источники:**
* публичный API `https://harpoon-store.manisak.com`;
* исходники магазина: [`manisak/harpoon-store-source`](https://github.com/manisak/harpoon-store-source) (`server.js`);
* исходники оригинального клиента: [`manisak/harbour-hstoreclient`](https://github.com/manisak/harbour-hstoreclient) (только изучение, код не копируем);
* документация Harpoon: [`JuhaniLehtimaeki/Harpoon`](https://github.com/JuhaniLehtimaeki/Harpoon), `docs/add-to-harpoon.md`, `core/src/app/addlink.cpp`.

> Это описание — опора для нашего клиента. Всё, что помечено «проверено», сверено с живым API и исходниками сервера.

---

## 1. Общие свойства

* База: `https://harpoon-store.manisak.com`
* Формат: JSON, UTF-8.
* Только чтение. Авторизация для публичных GET-запросов не нужна.
* Сервер: Node.js + Express + SQLite, за OpenResty.
* Пагинации нет: каталог отдаётся целиком.
* Публичные GET-запросы без rate-limit (ограничения есть только у логина/регистрации).
* Ошибки:
  * `404` — приложение/разработчик не найдены, иконки/скриншота нет;
  * `500` — ошибка БД, тело `{"error": "..."}`.
* Иконки и скриншоты отдаются с `Cache-Control: public, max-age=3600`.
* CORS не нужен: клиент нативный, не веб-страница.
* Язык данных — английский. Параметр `?lang=` у API **ничего не переводит** (см. §8).

---

## 2. Эндпоинты

### 2.1. `GET /api/categories.json`

Список категорий, отсортирован по имени.

```json
{
  "categories": [
    { "id": 2, "slug": "education", "name": "Education", "count": 4 },
    { "id": 3, "slug": "entertainment", "name": "Entertainment", "count": 1 }
  ]
}
```

| Поле | Тип | Смысл |
|---|---|---|
| `id` | int | id категории в БД |
| `slug` | string | стабильный ключ (`games`, `network`, …) |
| `name` | string | английское название |
| `count` | int | число **одобренных** приложений |

Категорий всегда 13, они зашиты в сервер:

`general, education, entertainment, games, graphics, maps, multimedia, network, office, productivity, science, utilities, other`.

`science` сейчас может иметь `count: 0`.

---

### 2.2. `GET /api/apps.json`

Основной каталог. Возвращает **все** одобренные приложения и категории.

Необязательный параметр:

* `?cat=<slug>` — фильтр по одной категории на сервере.
  Неизвестный slug → `{"categories": [], "apps": []}`.

Сортировка на сервере: `ORDER BY a.id DESC` — новые сверху.

Сокращённый реальный ответ:

```json
{
  "categories": [ ... ],
  "apps": [
    {
      "id": 137,
      "name": "Flowplayer NG",
      "iconUrl": "/app/137/icon",
      "description": "A continuation of the venerable Flowplayer with numerous fixes. …",
      "repo_url": "https://github.com/spidernik84/flowplayer",
      "current_version": null,
      "version_checked_at": null,
      "category": "Multimedia",
      "cat_slug": "multimedia",
      "rating": 5,
      "ratings": 1,
      "owner": "poetaster",
      "owner_id": 38,
      "contributors": [],
      "screenshots": [
        "/api/app/137/shot/shot-137-1796467485697-161910624.png"
      ],
      "source": ""
    }
  ]
}
```

| Поле | Тип | Смысл |
|---|---|---|
| `id` | int | id приложения, монотонно растёт |
| `name` | string | название |
| `iconUrl` | string \| null | `/app/{id}/icon` или `null` |
| `description` | string | **обрезанный** текст, максимум 180 символов (см. §4.1) |
| `repo_url` | string | репозиторий/страница публикации |
| `current_version` | string \| null | последняя известная версия релиза |
| `version_checked_at` | string \| null | когда версия проверялась (`YYYY-MM-DD HH:MM:SS`) |
| `category` | string | английское имя категории |
| `cat_slug` | string | slug категории |
| `rating` | number \| null | средняя оценка (1–5), `null` если оценок нет |
| `ratings` | int | число оценок |
| `owner` | string | логин владельца |
| `owner_id` | int | id пользователя |
| `contributors` | string[] | логины контрибьюторов (GitHub и т.п.) |
| `screenshots` | string[] | относительные URL скриншотов |
| `source` | string | тип источника для Harpoon, может быть `""` |

Важно: в списке **уже есть** `screenshots` и `contributors`. Их не нужно ждать от detail-запроса.

---

### 2.3. `GET /api/app/{id}.json`

Полная карточка приложения. Только `status='approved'`.

```json
{
  "id": 136,
  "name": "The Browser",
  "description": "A Chromium-based browser for Sailfish OS …\r\n\r\n- Swipe between regular and private tabs\r\n…",
  "repo_url": "https://git.chrome.pl/api/packages/RedHerring/rpm/sailfishos",
  "current_version": null,
  "version_checked_at": null,
  "category": "Network & Communication",
  "cat_slug": "network",
  "iconUrl": "/app/136/icon",
  "rating": null,
  "ratings": 0,
  "owner": "smokku",
  "owner_id": 72,
  "contributors": [],
  "screenshots": [
    "/api/app/136/shot/shot-136-1796402067485-42334099.jpg"
  ],
  "packages": [
    {
      "id": 21,
      "label": "The Browser 1.1.0-3 aarch64 ✕",
      "url": "https://git.chrome.pl/RedHerring/-/packages/rpm/harbour-the-browser/1.1.0-3/files/17"
    }
  ],
  "comments": [],
  "more_from_developer": []
}
```

Дополнительно к полям списка:

| Поле | Тип | Смысл |
|---|---|---|
| `description` | string | **полный** текст, с `\r\n` и переносами |
| `packages` | object[] | варианты установки, максимум не ограничен |
| `comments` | object[] | до **30** последних комментариев, новые сверху |
| `more_from_developer` | object[] | до **8** других приложений владельца |

`packages[]`:

| Поле | Тип | Смысл |
|---|---|---|
| `id` | int | id пакета |
| `label` | string | человекочитаемая подпись (может содержать мусорные символы вроде `✕`) |
| `url` | string | ссылка на RPM, страницу релиза или пакет в rpm-md |

`comments[]`:

| Поле | Тип | Смысл |
|---|---|---|
| `id` | int | id комментария |
| `body` | string | текст, до 2000 символов |
| `username` | string | автор |
| `created_at` | string | `YYYY-MM-DD HH:MM:SS` |

`more_from_developer[]`: только `{ "id": int, "name": string }`.

`contributors` в detail — до **24** логинов.

> **Важно (проверено на живом API):** detail-ответ **не содержит `source`**, хотя в списке `/api/apps.json` это поле есть. Поэтому `source` нужно брать из каталога по `id` (или из строки списка, с которой открыли карточку) и подмешивать к detail перед сборкой ссылки Harpoon и `releases_url`.

404: `{"error":"not found"}`.

---

### 2.4. `GET /api/developer/{username}.json`

Профиль разработчика и его приложения. `username` нужно percent-encode.

```json
{
  "username": "poetaster",
  "role": "developer",
  "member_since": "2026-11-20 20:44:48",
  "app_count": 20,
  "apps": [
    {
      "id": 127,
      "name": "Beamdimension",
      "iconUrl": "/app/127/icon",
      "category": "Utilities",
      "current_version": null,
      "rating": null,
      "ratings": 0
    }
  ]
}
```

| Поле | Тип | Смысл |
|---|---|---|
| `username` | string | логин |
| `role` | string | `user`, `developer`, `admin` |
| `member_since` | string | дата регистрации |
| `app_count` | int | число одобренных приложений |
| `apps` | object[] | приложения, отсортированы по имени |

Приложения разработчика **беднее** обычных:

`{ id, name, iconUrl, category, current_version, rating, ratings }`

Здесь **нет** `description`, `repo_url`, `screenshots`, `owner`, `source`, `contributors`, `cat_slug`. Для строки списка этого достаточно; для карточки — открывать detail по `id`.

404: `{"error":"not found"}`.

---

### 2.5. Медиа

* `GET /app/{id}/icon` — иконка. Если в БД лежит внешний URL, сервер делает redirect. Если иконки нет — `404`.
* `GET /api/app/{id}/shot/{file}` — скриншот. Поддерживаются PNG/JPEG/WebP. `Cache-Control: max-age=3600`.

В JSON пути относительные. Абсолютный URL = `BASE + path`.

---

### 2.6. Служебное

* `POST /api/debug` — приёмник логов мобильного клиента. Нам не нужен.
* HTML-эндпоинты (`/`, `/app/{id}`, `/?q=…&cat=…`) — не API. Не используем.

---

## 3. Матрица полей по эндпоинтам

| Поле | `/api/apps.json` | `/api/app/{id}.json` | `/api/developer/…` |
|---|:---:|:---:|:---:|
| `id`, `name` | ✅ | ✅ | ✅ |
| `iconUrl` | ✅ | ✅ | ✅ |
| `description` | ⚠️ обрезано до 180 | ✅ полное | ❌ |
| `repo_url` | ✅ | ✅ | ❌ |
| `current_version`, `version_checked_at` | ✅ | ✅ | только `current_version` |
| `category`, `cat_slug` | ✅ | ✅ | только `category` |
| `rating`, `ratings` | ✅ | ✅ | ✅ |
| `owner`, `owner_id` | ✅ | ✅ | ❌ (есть `username`) |
| `contributors` | ✅ | ✅ (до 24) | ❌ |
| `screenshots` | ✅ | ✅ | ❌ |
| `source` | ✅ | ❌ (брать из каталога по `id`) | ❌ |
| `packages` | ❌ | ✅ | ❌ |
| `comments` | ❌ | ✅ (до 30) | ❌ |
| `more_from_developer` | ❌ | ✅ (до 8) | ❌ |

---

## 4. Особенности данных

### 4.1. Описание в списке обрезано

Сервер формирует список так:

```js
description: String(a.description).split("\\n")[0].slice(0, 180)
```

В исходнике именно `"\\n"` (обратный слэш + `n`), а не `"\n"`. Поэтому:

* строка **не** режется по первому переводу строки;
* просто берутся первые 180 символов;
* в списке могут быть `\r\n`, обрывы посреди предложения и незакрытые списки.

Пример: у The Browser в списке 180 символов, в detail — 1014.

Для карточки нужен собственный `summary`: первая непустая строка, схлопнутые пробелы, разумный лимит. Полный текст показываем только после detail-запроса.

### 4.2. Полное описание — сырой текст

В detail описание приходит с `\r\n`, списками `- …`, иногда с эмодзи. Это не Markdown-рендер, а обычный текст. Наш Rust-слой должен:

* нормализовать `\r\n` → `\n`;
* убрать хвостовые пробелы;
* не пытаться парсить HTML/Markdown.

### 4.3. Рейтинг

* `rating` — среднее (`AVG(stars)`), может быть `null`.
* `ratings` — количество оценок.
* Приложений с оценками мало (на момент исследования — 7 из 108).
* «Популярные» = больше `ratings`; «Лучшие» = выше `rating`, но приложения без оценок — в конце.

### 4.4. Версия

`current_version` — тег последнего релиза, а не версия RPM. Источники автообновления: GitHub, Codeberg, GitLab, Chum. Для остальных версия может быть `null`, а `version_checked_at` — давно или тоже `null`.

В UI: показывать `v…` только если `current_version` непустой. Не обещать «последнюю версию».

### 4.5. Иконки

`iconUrl` бывает `null` (на момент исследования — 1 приложение). Нужен placeholder с первой буквой названия.

### 4.6. `source`

Значения из формы магазина:

`""` (авто), `GitHub`, `Forgejo`, `GitLab`, `SourceHut`, `Tangled`, `SourceForge`, `Jenkins`, `HTML`, `DirectLink`, `RpmMdRepo`.

Фактически в каталоге сейчас встречаются:

`""`, `GitHub`, `GitLab`, `Forgejo`, `Tangled`, `RpmMdRepo`.

Пустая строка означает «Harpoon сам определит по хосту». Не надо угадывать source по хосту, если сервер уже сказал.

`source` есть **только** в `/api/apps.json`. В detail и developer-эндпоинтах его нет, поэтому клиент хранит каталог и достаёт `source` по `id`.

### 4.7. `packages`

Это **варианты установки**, а не готовый сценарий. Ссылка может быть:

* прямым `.rpm` (GitHub/Codeberg release asset);
* страницей релиза (`releases/latest`);
* страницей пакета в rpm-md-репозитории.

Для RpmMdRepo Harpoon нужен **имя RPM-пакета**, а в публичном API поля `package_name` нет (оно есть только в БД и в QR-коде сайта). Единственное RpmMdRepo-приложение сейчас — The Browser; имя `harbour-the-browser` можно вытащить из URL пакета:

```
…/packages/rpm/harbour-the-browser/1.1.0-3/files/17
                ^^^^^^^^^^^^^^^^^^^^
```

Это эвристика. Если пакетов нет — имя неизвестно.

### 4.8. Даты создания приложения нет

В API нет `created_at`. «Новые» = `id` по убыванию. Это подтверждается и сайтом (`ORDER BY a.id DESC`), и порядком `apps.json`.

---

## 5. Поиск

В API **нет** параметра поиска. Сайт ищет так:

```sql
WHERE (a.name LIKE '%q%' OR a.description LIKE '%q%')
```

То есть по **полному** описанию, одной подстрокой.

Наш клиент получает только 180-символьные summaries. Значит:

* поиск по имени, владельцу, категории и началу описания — полный;
* слово, которое есть только в глубине полного описания, может не найтись.

Это осознанное ограничение MVP. Варианты на будущее:

1. попросить автора магазина добавить `?q=` в `/api/apps.json`;
2. догружать detail только для поиска (108 запросов — плохо);
3. оставить как есть и честно указать в About.

Фильтр категорий на сервере — только одна категория (`?cat=`). Мультивыбор `cat1 OR cat2` делаем локально.

---

## 6. Harpoon: установка по ссылке

### 6.1. Официальный формат

```
harpoon://add?url=<percent-encoded URL>[&source=<тип>][&package=<имя RPM>]
```

* `url` — обязательный http(s)-адрес, percent-encoded.
* `source` — необязательный, один из:
  `GitHub`, `Forgejo`, `GitLab`, `SourceHut`, `Tangled`, `SourceForge`, `Jenkins`, `HTML`, `DirectLink`, `RpmMdRepo`.
* `package` — необязательный, но **обязателен для `RpmMdRepo`**.
* Harpoon открывает диалог добавления с заполненными полями. Пользователь подтверждает. Ссылка **ничего не устанавливает сама**.
* Голый `https://…` тоже принимается сканером QR, но при открытии из нашего приложения через `Qt.openUrlExternally` он уйдёт в браузер. Поэтому нам нужен именно `harpoon://add?…`.

Ограничения парсера Harpoon:

* `source`: `^[A-Za-z][A-Za-z0-9]{0,31}$`;
* `package`: `^[A-Za-z0-9][A-Za-z0-9._+-]{0,127}$`.

### 6.2. Как строит ссылку сам магазин

```js
function harpoonPayload(a) {
  if (a.source || a.package_name) {
    let link = 'harpoon://add?url=' + encodeURIComponent(a.repo_url);
    if (a.source) link += '&source=' + encodeURIComponent(a.source);
    if (a.package_name) link += '&package=' + encodeURIComponent(a.package_name);
    return link;
  }
  return a.repo_url; // для QR — короткая ссылка
}
```

То есть для установки нужно брать `repo_url`, `source` и (если известно) имя пакета. **Не** URL из `packages[]` — это не то, что просит Harpoon (кроме случая RpmMdRepo, где имя пакета извлекается из URL).

### 6.3. Что делать нашему клиенту

1. Всегда открывать `Qt.openUrlExternally(harpoon://add?…)`.
2. Брать `source` из **каталога** (`/api/apps.json`) по `id` и передавать как есть, если он непустой: detail-ответ этого поля не содержит.
3. Для RpmMdRepo добавлять `package`, если удалось извлечь имя из `packages[].url`; иначе открыть detail с разделом «Пакеты» и пояснением.
4. Не вызывать `harpoon://` из фоновых процессов и не пытаться установить молча.

---

## 7. Поведение оригинального клиента

`harbour-hstoreclient` — один QML-файл на 1640 строк, `Rectangle` + `sailfish-qml`, без C++/Rust.

Что он делает:

* при старте грузит `/api/categories.json` и `/api/apps.json`;
* главная: «Discover» (6 случайных), «New apps» (первые 6 из ответа), «Best apps» (рейтинг > 0, сортировка по рейтингу), «Categories»;
* поиск — локальная подстрока по `name + description + owner` (по обрезанному описанию);
* категории — отдельный серверный запрос `?cat=`;
* detail — `/api/app/{id}.json`: полное описание, скриншоты, контрибьюторы, комментарии, «ещё от разработчика»; **packages не показывает**;
* developer — `/api/developer/{username}.json`;
* установка — `harpoon://add?url=…` с эвристикой по хосту; поле `source` из API **игнорируется**;
* назад — самодельный свайп от левого края + пункт меню, без `PageStack`;
* переводы — словарь в QML, без `.ts`/`.qm`;
* кэша нет, изображения `cache: false`;
* нет состояний «пусто/ошибка/загрузка» как отдельных экранов, только `statusMsg` и общий `BusyIndicator`.

Наши решения уже закрывают эти слабые места: `PageStack`, секции, поиск + мультикатегории, Explore-пагер, ленивые детали, `Releases`, пакеты, `.ts`/`.qm`, Rust-ядро. Дополнительно нужно:

* использовать `source` из API, а не угадывать;
* показывать `summary`, а не сырые 180 символов;
* не ждать detail ради скриншотов — они уже в списке;
* аккуратно обрабатывать бедные записи developer-эндпоинта.

---

## 8. Локализация

* API всегда отдаёт английские тексты.
* Сайт умеет машинно переводить **HTML-страницы** на `de`, `fr`, `it`, `fi` через LibreTranslate.
* API-запросы этот перевод не затрагивает: `?lang=de` на `/api/app/135.json` возвращает тот же английский JSON.
* Значит:
  * интерфейс переводим сами через `.ts`/`.qm`;
  * названия категорий переводим по `slug` в `Labels.qml`;
  * описания приложений остаются английскими — это нормально и ожидаемо.

---

## 9. Снимок каталога на 06.12.2026

* 108 приложений, 13 категорий, 15 владельцев.
* `iconUrl: null` — 1 приложение.
* Без скриншотов — 27, со скриншотами — 81 (от 1 до 8).
* `packages` непустые у 7 приложений.
* Комментарии есть у 3 приложений.
* `more_from_developer` есть у 103.
* `source`: GitHub — 76, auto (`""`) — 18, Forgejo — 10, Tangled — 2, GitLab — 1, RpmMdRepo — 1.
* Приложений с оценками — 7.

Эти числа — не контракт, а ориентир для тестовых данных.

---

## 10. Выводы для нашего кода

1. **Сеть:** один `GET /api/apps.json` при старте; detail и developer — по требованию.
2. **Rust-ядро:**
   * парсить терпимо (`null`, отсутствующие поля);
   * добавлять `summary` (первая строка, схлопнутые пробелы, лимит);
   * нормализовать `\r\n` в полном описании;
   * считать home-секции, поиск, сортировки, Explore;
   * строить `harpoon_link(repo_url, source, package)`;
   * для RpmMdRepo извлекать имя пакета из `packages[].url` и класть в detail JSON как `harpoon_package`;
   * `releases_url` — отдельно, по хосту + source-подсказке.
3. **QML:**
   * скриншоты и контрибьюторы брать из списка, не ждать detail;
   * в карточке сразу показывать summary, после detail — полный текст;
   * developer-строки строить только по доступным полям;
   * «Установить» всегда через `harpoon://add`, с `source` и, если есть, `package`;
   * категории локализовать по slug;
   * честно показывать ограничение поиска в About (или не акцентировать).
4. **Не делать:** не парсить HTML сайта, не вызывать `?cat=` для мультивыбора, не пытаться установить без Harpoon, не считать `current_version` гарантией актуальности.

---

## 11. Открытые вопросы

* [ ] Как вести себя, если Harpoon не установлен: просто открыть ссылку / показать подсказку / кнопка «Установить Harpoon».
* [ ] Что делать с RpmMdRepo без извлечённого имени пакета: скрыть установку, открыть detail-пакеты или открыть ссылку без `package`.
* [ ] Нужен ли полнотекстовый поиск по полным описаниям (и готовы ли мы на 108 detail-запросов или запрос к автору магазина).
* [ ] Показывать ли `version_checked_at` и насколько заметно.
