# Wengallbi PN — iOS-клиент на SwiftUI

Исходный код iOS-приложения **Wengallbi PN** на SwiftUI: четыре темы оформления, четыре варианта фона, подписка с кабинетом, флаги/города серверов, собственный Speedtest. Используются только системные фреймворки **SwiftUI, Foundation, Network, Security**; сторонних Swift-пакетов нет.

> **Важно и честно:** в этой сборке по-прежнему нет VPN-туннеля. В проект не входят `NetworkExtension`/PacketTunnel и Xray/libXray, поэтому реальное VPN-подключение невозможно. Работают подписка (ключ или прямая ссылка), кабинет, список серверов, выбор сервера, экран деталей, обновление подписки, TCP-пинг, Speedtest, темы и кэширование. Кнопка питания не имитирует защиту: она показывает экран с объяснением, а статус остаётся **«НЕ ЗАЩИЩЕНО»**. Speedtest в такой сборке честно показывает статус **«НАПРЯМУЮ»**. Что нужно для настоящего туннеля — в разделе [«Реальный VPN на iOS»](#реальный-vpn-на-ios) и в [Docs/REAL_TUNNEL.md](Docs/REAL_TUNNEL.md).

Логотип и исходная палитра взяты из макета `wengallbi-pn-design` (файлы `renders/iphone.png` и `assets/logo.png`).

---

## Что уже работает

**Интерфейс (русский язык):**

- **Главная** — логотип и название `Wengallbi PN`, статус «ЗАЩИЩЕНО»/«НЕ ЗАЩИЩЕНО», большая красная кнопка питания с пульсирующим свечением, таймер `00:00:00`, плитки **Загрузка / Отдача / Пинг**, карточка выбранного сервера, блок **«Серверы рядом»** с флагами и городами.
- **Шапка блока «Серверы»** на главной и на странице «Серверы» — компактное «окошко» с двумя действиями: **«Обновить подписку»** и **«Пинг»**. Во время работы действия показывают индикатор и блокируются.
- **Серверы** — карточка подписки (тариф, дата окончания, срок, устройства, трафик, клиент, маска ключа), список серверов с флагами, страной/городом, протоколом и пингом, выбор сервера, экран деталей (протокол, хост, порт, страна, город, имя из подписки, ссылка конфигурации, «Поделиться», «Выбрать сервер»).
- **Профиль** — тариф, клиент, дата окончания, срок и остаток, устройства, трафик, маска ключа, источник подписки, время обновления, состояние соединения, выбор темы и фона, настройка URL Speedtest, сброс подписки, версия приложения и ссылки **wengallbi.pro** / **@wengallbipn** внизу экрана.
- **Speedtest** — отдельная вкладка: крупная шкала и цифра текущей скорости, плитки **Пинг / Загрузка / Отдача**, кнопка «Запустить тест»/«Остановить»/«Повторить тест», прогресс, этапы, статус **«ЧЕРЕЗ VPN»/«НАПРЯМУЮ»**, понятные ошибки.
- **Активация** — одна строка для ключа `WGL-XXXXX-XXXXX-XXXXX-XXXXX` или прямой ссылки `http(s)://…`; ошибки показываются понятным текстом; при успехе приложение сразу загружает серверы. Прямая ссылка считается полноценной подпиской, WGL-ключ для неё не нужен.
- **Нижняя таб-панель** — Главная / Серверы / Speedtest / Профиль (кастомная, в стиле макета).
- **Темы:** «Красно-чёрная» (по умолчанию), «Тёмно-красная», «Графит», «Рубиновая ночь».
- **Фоны:** «Свечение» (по умолчанию), «Сетка», «Туман», «Минимум».

**Оформление и темы:**

- Палитры перенесены из Windows-версии (`EmberTheme.cs`) и лежат в `Theme/AppearanceStore.swift` (`ThemeCatalog`).
- `Theme` больше не набор статических констант: это фасад, который читает текущую палитру (`Theme/Theme.swift`). Переключение темы меняет цвета **всех** экранов, карточек, фонов и акцентов.
- Выбор темы и фона находится в «Профиле» (секция «ОФОРМЛЕНИЕ») и сохраняется в `UserDefaults`:
  - `wengallbi.theme` — `ember`, `crimson`, `graphite`, `ruby`;
  - `wengallbi.background` — `glow`, `grid`, `fog`, `minimal`.
- Экраны подписаны на `AppearanceStore` через `EnvironmentObject`, поэтому перекрашиваются без перезапуска и без потери прокрутки.

**Подписка и кабинет:**

- **Активация ключа:** `POST https://wengallbi.pro/api/activate` с JSON `{"key":"WGL-…"}`, разбор ответа и получение `subscription.vpn_subscription_url`.
- **Прямая ссылка:** загрузка подписки по `GET`, без обращения к API активации. После успешной загрузки подписка считается активной, даже если WGL-ключа нет.
- **Обновление подписки:** повторная загрузка и разбор, перезапись списка серверов, сброс старых пингов, сохранение кэша.
- **Заголовки ответа подписки:**
  - `Subscription-Userinfo` (`upload=…; download=…; total=…; expire=<unix>`) — трафик использовано/всего и дата окончания;
  - `Profile-Web-Page-Url` — ссылка кабинета вида `https://app.wengallbi.pro/lk/<token>`.
- **Кабинет:** из токена в `/lk/<token>` запрашивается `GET https://app.wengallbi.pro/api/cabinet/<token>`; читаются `tariff_name`, `start_date`/`activated_at`, `expires_at`, `days_left`, `duration_months`, `bonus_months`, `devices_limit`, `subscription_key`, `name` (при необходимости `user.display_name`). Ошибка кабинета не ломает подписку: она уже загружена.
- **Слияние:** для WGL-ключа сначала берётся ответ активации, затем его дополняют/уточняют заголовки и кабинет. Для прямой ссылки профиль создаётся с нуля; если кабинет вернул `subscription_key`, появляется маска ключа.
- **Отображение:** тариф, дата окончания, срок и остаток в годах/месяцах/днях (`73 г. · осталось 72 г. 11 мес. 25 дн.`), устройства, трафик, имя клиента, маска ключа. Срок считается по датам `start → expires`, иначе по `total_months` (или `duration_months + bonus_months`). Полный список — в «Профиле», краткая версия — в карточке на странице «Серверы».
- **Парсер подписки:** plain-список ссылок; base64 (standard и URL-safe, без padding); **двойной base64** (реальные ответы `key.wengallbi.pro`), до трёх слоёв; JSON-обёртка `{"response": "…"}`; протоколы `vless://`, `vmess://`, `trojan://`, `ss://`, `hysteria2://`/`hy2://`. Извлекаются имя (fragment/`ps`), хост, порт и протокол; исходная ссылка сохраняется в `rawLink`.

**Флаги и названия серверов:**

- Флаг-эмодзи берётся из названия подписки (🇩🇪, 🇪🇺 и т. д.). Работают русские и английские названия стран, города и коды стран в хосте (`de-01.example.com`, `node.nl.example.com`, `nl3.example.com`) и в имени (`NL-01`).
- В справочник добавлены **EU (Европа), HR (Хорватия), TH (Таиланд), NG (Нигерия), BY (Беларусь)**; флаги для них формируются автоматически из кода.
- Служебные названия **«ИИ-сервисы», «YouTube без рекламы», «Торренты»** показываются как есть, с флагом **EU** и страной **«Европа»**. Если в названии есть другой явный флаг/страна, приоритет у него.
- Заголовки строк и карточек очищаются от флагов-эмодзи и служебных разделителей; сырое имя с эмодзи остаётся только в данных подписки. Название-страна превращается в город (Нидерланды → Амстердам), название-город — в русское название (Frankfurt → Франкфурт), остальные названия выводятся как есть.
- Неизвестные страны: если в названии есть флаг-эмодзи, он всё равно отображается; русское название страны может отсутствовать.

**Пинг серверов:**

- TCP-задержка через `Network` (`NWConnection`, TCP) до `host:port` каждого сервера, таймаут 2,5 с, не более 8 одновременных соединений; после проверки выбирается сервер с минимальным пингом.
- Это не ICMP и не задержка внутри VPN-туннеля; если порт закрыт или сеть блокирует соединение, пинг будет `—`.

**Speedtest:**

- Собственный экран и собственный движок на `URLSession`:
  - пинг — 4 запроса (первый прогревочный), среднее по трём;
  - загрузка — 4 параллельных потока, около 6 секунд;
  - отдача — 3 параллельных POST-потока, около 5 секунд;
  - подсчёт байт через `URLSessionDataDelegate`/`URLSessionTaskDelegate`, обновление UI на главном потоке, полная отмена кнопкой «Остановить».
- Адреса по умолчанию (как в Windows):
  - загрузка: `https://speed.cloudflare.com/__down?bytes=25000000`;
  - отдача: `https://speed.cloudflare.com/__up`;
  - пинг: `https://speed.cloudflare.com/__down?bytes=0` (если задан свой URL загрузки — используется он).
- Свои URL задаются в «Профиле» → «SPEEDTEST» и хранятся в `UserDefaults` под ключами **`speedtest_download_url`** и **`speedtest_upload_url`**. Пустое поле означает значение по умолчанию. Неверный URL показывается понятной ошибкой при запуске.
- После настройки реального VPN-туннеля Speedtest автоматически пойдёт через него (URLSession использует системный туннель), а статус сменится на «ЧЕРЕЗ VPN». В текущей сборке туннеля нет — статус «НАПРЯМУЮ».

**Туннель (честное состояние):**

- Протокол `TunnelEngine`, контроллер `VPNController` и состояние `TunnelState`. Пока используется `UnconfiguredTunnelEngine`: `connect()` всегда бросает ошибку с объяснением, состояние остаётся `.unconfigured`, а `VPNController` не может перевести его в `.connected`.

**Ограничения, которые видны в интерфейсе:**

- Плитки «Загрузка» и «Отдача» на главной показывают `—`: это счётчики трафика туннеля, а не результат Speedtest. Отдельный экран Speedtest измеряет скорость канала и работает.
- Таймер на главной всегда `00:00:00`, пока туннель не подключён настоящим движком.
- Пинг на главной и в списке серверов — TCP-соединение до сервера, а не ICMP и не задержка внутри туннеля.
- «Серверы рядом» — выбранный сервер плюс серверы с наименьшим измеренным пингом (или первые из списка, пока пинг не измерялся). Геолокация не используется.
- Город/страна определяются эвристически. Если название не распознано, показывается имя сервера и протокол; для незнакомого флага страна может не иметь русского названия.

---

## Как открыть и запустить

### Требования

- macOS с **Xcode 16 или новее** — для готового `WengallbiPN.xcodeproj` (проект использует синхронизируемые папки Xcode 16, `objectVersion = 77`);
- либо macOS с более старым Xcode и [XcodeGen](https://github.com/yonaskolb/XcodeGen) — тогда проект генерируется из `project.yml`;
- iOS 16.0+ (симулятор iPhone; target семьи устройств — только iPhone, ориентация — портретная).

### Вариант A. Готовый проект Xcode (рекомендуется)

1. Откройте `WengallbiPN.xcodeproj` в Xcode 16+.
2. Выберите схему **WengallbiPN** и любой симулятор iPhone (iOS 16+).
3. Нажмите **Run** (⌘R). Для симулятора подпись не нужна.
4. Для запуска на устройстве выберите свою команду в **Signing & Capabilities → Team** (Bundle ID: `pro.wengallbi.pn`). Текущий target не содержит entitlements NetworkExtension — это ожидаемо.

Проект использует `PBXFileSystemSynchronizedRootGroup` для папки `WengallbiPN/`: все Swift-файлы и `Resources/Assets.xcassets` внутри неё автоматически входят в target, включая новые файлы тем, Speedtest и оформления. `Config/Info.plist` указан в `INFOPLIST_FILE`.

### Вариант B. Через XcodeGen

Если Xcode старее 16 или хочется пересоздать проект:

```bash
brew install xcodegen
cd WengallbiPN-iOS
xcodegen generate
open WengallbiPN.xcodeproj
```

`project.yml` описывает target, настройки сборки, `Info.plist`, ассеты и общую схему. XcodeGen перезапишет `WengallbiPN.xcodeproj` своим вариантом. После добавления новых файлов запустите `xcodegen generate` ещё раз.

### Вариант C. Вручную

1. Xcode → **File → New → Project → iOS → App**.
2. Product Name: `WengallbiPN`, Interface: **SwiftUI**, Language: **Swift**, минимальная версия iOS **16.0**, устройства: iPhone.
3. Удалите сгенерированные `ContentView.swift` и `WengallbiPNApp.swift`.
4. Перетащите папки из `WengallbiPN/` (`App`, `Theme`, `Models`, `Services`, `VPN`, `Views`) с опцией **Create groups** (не `Create folder references`), чтобы файлы попали в target.
5. Замените `Assets.xcassets` на `WengallbiPN/Resources/Assets.xcassets`; убедитесь, что target использует `AppIcon` и `AccentColor`.
6. В **Build Settings → Info.plist File** укажите `Config/Info.plist`.
7. Bundle ID — `pro.wengallbi.pn` (или свой), минимальная версия iOS 16.0, Swift 5.

---

## Проверка на симуляторе

1. Запустите приложение на симуляторе iPhone. Главная откроется с пустой подпиской и статусом «НЕ ЗАЩИЩЕНО».
2. Нажмите **«Активировать подписку»** (на главной или в «Серверах») и введите:
   - рабочий ключ `WGL-XXXXX-XXXXX-XXXXX-XXXXX` — приложение обратится к `https://wengallbi.pro/api/activate`;
   - либо прямую ссылку на подписку. После загрузки она сразу считается активной; при наличии заголовков `Subscription-Userinfo`/`Profile-Web-Page-Url` подтянутся трафик, дата окончания и кабинет.
3. После загрузки серверы появятся в списке, на главной и в блоке «Серверы рядом».
4. Нажмите **«Пинг»** в окне справа от заголовка — значения обновятся, лучший сервер станет выбранным. **«Обновить подписку»** перезагрузит список.
5. Откройте вкладку **Speedtest**, нажмите «Запустить тест». Скорость и пинг измеряются через URLSession; статус в текущей сборке — «НАПРЯМУЮ». Кнопка «Остановить» прерывает замер.
6. В «Профиле»:
   - выберите тему и фон — все экраны перекрасятся, выбор сохранится после перезапуска;
   - при необходимости задайте свои URL Speedtest;
   - внизу нажмите на `wengallbi.pro` или `@wengallbipn`.
7. Кнопка питания показывает экран «VPN-туннель не настроен» с объяснением; статус не меняется.

### Тестовые подписки без реального ключа

В `Tools/` лежат файлы-примеры:

- `sample-subscription.txt` — plain-список из шести ссылок разных протоколов;
- `sample-subscription-base64.txt` — тот же список в base64;
- `sample-subscription-double-base64.txt` — он же в двойном base64;
- `sample-flags.txt` — примеры с флагами и служебными названиями (🇩🇪 Frankfurt, 🇪🇺 YouTube без рекламы, ИИ-сервисы, Торренты, 🇭🇷 Zagreb, 🇹🇭 Bangkok, 🇳🇬 Lagos, 🇧🇾 Minsk).

Во всех примерах фиктивные ключи/пароли. В качестве хостов указаны публичные домены (`example.com`, `example.org`, `example.net`, `www.cloudflare.com`, `www.google.com`, `github.com`) только для проверки парсинга и TCP-пинга по порту 443. Это **не** рабочие VPN-конфигурации.

На Mac поднимите локальный HTTP-сервер из папки `Tools`:

```bash
cd Tools
python3 -m http.server 8000
```

В симуляторе введите прямую ссылку, например:

```text
http://127.0.0.1:8000/sample-subscription.txt
http://127.0.0.1:8000/sample-subscription-base64.txt
http://127.0.0.1:8000/sample-subscription-double-base64.txt
http://127.0.0.1:8000/sample-flags.txt
```

Для запуска на физическом iPhone замените `127.0.0.1` на IP Mac в локальной сети; при первом обращении система может запросить разрешение на локальную сеть (текст описан в `NSLocalNetworkUsageDescription`).

> В `Info.plist` включён `NSAppTransportSecurity → NSAllowsArbitraryLoads = YES`. Это нужно, чтобы прямые ссылки на подписку и пользовательские URL Speedtest могли быть `http://` (включая локальный тестовый сервер). Активация ключа при этом всегда идёт только по `https://wengallbi.pro`. Если вы используете исключительно HTTPS, исключение ATS можно убрать.

---

## API активации и формат подписки

### Запрос активации

```http
POST https://wengallbi.pro/api/activate
Content-Type: application/json
Accept: application/json
User-Agent: WengallbiPN-iOS/1.0

{"key":"WGL-XXXXX-XXXXX-XXXXX-XXXXX"}
```

Клиент нормализует ключ так же, как сервер панели: удаляет всё, кроме ASCII-букв и цифр, приводит к верхнему регистру, убирает префикс `WGL`, берёт первые 20 символов и разбивает их на группы по 5 через дефис. Если после этого не набралось 20 символов — ошибка ввода.

### Успешный ответ (пример структуры)

```json
{
  "ok": true,
  "first_activation": true,
  "subscription": {
    "key": "WGL-XXXXX-XXXXX-XXXXX-XXXXX",
    "client_name": "Имя клиента",
    "tariff_name": "Тариф",
    "tariff_devices": 3,
    "duration_months": 1,
    "bonus_months": 0,
    "total_months": 1,
    "expires_at": "2027-01-24",
    "days_left": 31,
    "status": "active",
    "activated_at": "2026-12-24T00:00:00Z",
    "brand": "Wengallbi VPN",
    "vpn_subscription_url": "https://…"
  }
}
```

Клиент использует поле `vpn_subscription_url`. Если сервер вернул ошибку (`{"error": "…"}`) или HTTP-код вне 2xx, текст ошибки показывается в листе активации. Если ключ активирован, но ссылки на подписку ещё нет, приложение сообщает об этом отдельно.

### Загрузка, заголовки и кабинет

- `GET` по ссылке из `vpn_subscription_url` (или введённой напрямую), таймаут 25 с, `Accept: */*`, `User-Agent: WengallbiPN-iOS/1.0`, без кэша.
- Поддерживаются: plain-список ссылок, base64-строка (до трёх слоёв base64), JSON-обёртка `{"response": "…"}`. Если вместо конфигурации пришла HTML-страница, показывается ошибка.
- **`Subscription-Userinfo`** разбирается как `upload=…; download=…; total=…; expire=<unix>`. Трафик = `upload + download` / `total`; `expire` преобразуется в дату окончания.
- **`Profile-Web-Page-Url`**: из последнего сегмента пути `/lk/<token>` берётся токен и запрашивается `https://app.wengallbi.pro/api/cabinet/<token>`. Используются поля:
  - `subscription.tariff_name`, `subscription.status`;
  - `subscription.activated_at` (если пусто — `subscription.start_date`);
  - `subscription.expires_at`, `subscription.days_left`;
  - `subscription.duration_months`, `subscription.bonus_months`;
  - `subscription.devices_limit`, `subscription.subscription_key`, `subscription.name`;
  - при пустом `name` — `user.display_name`.
- Ошибка запроса кабинета не отменяет загрузку подписки и не показывается как фатальная: уже загруженные серверы и заголовки остаются в силе.
- **Срок:** дата окончания, срок и остаток считаются по датам `start → expires`; если дат нет — по `total_months` или `duration_months + bonus_months`. Формат остатка: `73 г. · осталось 72 г. 11 мес. 25 дн.`.
- Поддерживаемые схемы: `vless://`, `vmess://`, `trojan://`, `ss://`, `hysteria2://`, `hy2://`.
- Парсер извлекает имя, хост, порт и протокол; для `vmess://` декодирует base64-JSON (`add`, `port`, `ps`). Неизвестные параметры (UUID, пароль, SNI, transport и т. п.) не разбираются в отдельные поля, но вся исходная ссылка сохраняется в `VPNServer.rawLink`.
- JSON-конфигурация Xray (`outbounds`) не поддерживается: такой ответ даст ошибку «В подписке не найдено ни одного сервера».

---

## Хранение данных

| Что | Где | Ключ/сервис |
|---|---|---|
| Ключ активации и ссылка на подписку (JSON `SubscriptionCredentials`) | Keychain, `kSecClassGenericPassword` | service `pro.wengallbi.pn.subscription`, account `credentials` |
| Список серверов с пингами | UserDefaults, JSON | `wengallbi.servers.v1` |
| Профиль подписки (тариф, срок, даты, трафик, источник) | UserDefaults, JSON | `wengallbi.profile.v1` |
| ID выбранного сервера | UserDefaults | `wengallbi.selectedServer.v1` |
| Тема оформления | UserDefaults | `wengallbi.theme` |
| Фон | UserDefaults | `wengallbi.background` |
| URL Speedtest (загрузка) | UserDefaults / `@AppStorage` | `speedtest_download_url` |
| URL Speedtest (отдача) | UserDefaults / `@AppStorage` | `speedtest_upload_url` |

«Сбросить подписку и данные» в «Профиле» удаляет ключ/ссылку из Keychain, список серверов, профиль и выбранный сервер. Тема, фон и URL Speedtest при этом сохраняются. Настройки Keychain доступны только после первой разблокировки устройства (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`) и не синхронизируются между устройствами.

> Примечание по безопасности: кэш серверов в UserDefaults содержит исходные ссылки конфигурации (`rawLink`), то есть параметры подключения (UUID/пароль и т. п.). Они не шифруются Keychain'ом. Если это критично, перенесите ключ `wengallbi.servers.v1` в Keychain или не сохраняйте `rawLink` в кэше — для работы списка и пинга он не нужен.

---

## Структура проекта

```text
WengallbiPN-iOS/
├── README.md
├── project.yml
├── .gitignore
├── WengallbiPN.xcodeproj/
│   ├── project.pbxproj
│   └── xcshareddata/xcschemes/WengallbiPN.xcscheme
├── Config/
│   └── Info.plist
├── Docs/
│   ├── REAL_TUNNEL.md
│   └── FEATURES.md
├── Tools/
│   ├── sample-subscription.txt
│   ├── sample-subscription-base64.txt
│   ├── sample-subscription-double-base64.txt
│   └── sample-flags.txt
└── WengallbiPN/
    ├── App/
    │   ├── WengallbiPNApp.swift
    │   └── RootView.swift
    ├── Theme/
    │   ├── AppearanceStore.swift
    │   ├── Theme.swift
    │   └── Components.swift
    ├── Models/
    │   ├── AppError.swift
    │   ├── VPNServer.swift
    │   ├── CountryCatalog.swift
    │   ├── ActivationModels.swift
    │   ├── SubscriptionProfile.swift
    │   └── PlanFormatting.swift
    ├── Services/
    │   ├── ActivationClient.swift
    │   ├── SubscriptionParser.swift
    │   ├── PingService.swift
    │   ├── KeychainStore.swift
    │   ├── SubscriptionStore.swift
    │   ├── SpeedtestEngine.swift
    │   └── SpeedtestController.swift
    ├── VPN/
    │   ├── TunnelEngine.swift
    │   └── VPNController.swift
    ├── Views/
    │   ├── HomeView.swift
    │   ├── ServersView.swift
    │   ├── ServerDetailView.swift
    │   ├── ProfileView.swift
    │   ├── SpeedtestView.swift
    │   ├── ActivationSheet.swift
    │   ├── TunnelInfoSheet.swift
    │   └── Components/
    │       ├── CompactActionWindow.swift
    │       ├── ServersBlockHeader.swift
    │       ├── WTabBar.swift
    │       ├── ServerComponents.swift
    │       ├── SubscriptionSummaryCard.swift
    │       └── AppearanceSettingsCard.swift
    └── Resources/
        └── Assets.xcassets/
            ├── AppIcon.appiconset/       (AppIcon.png 1024×1024)
            ├── AccentColor.colorset/
            ├── LaunchBackground.colorset/
            └── Logo.imageset/            (logo@1x/@2x/@3x.png)
```

Ключевые точки кода:

- `Theme/AppearanceStore.swift` — 4 палитры (`ThemeCatalog`), 4 фона, `AppearanceStore` с сохранением выбора; `Theme/Theme.swift` — фасад текущей палитры; `Theme/Components.swift` — динамический фон, карточки, кнопки, статусная пилюля.
- `Views/Components/AppearanceSettingsCard.swift` — селектор темы и фона в «Профиле».
- `Views/Components/CompactActionWindow.swift` — компактное окно с «Обновить подписку» и «Пинг».
- `Services/SubscriptionStore.swift` — состояние подписки, активация, загрузка, заголовки/кабинет, пинг, кэш.
- `Services/ActivationClient.swift` — API активации и запрос кабинета.
- `Services/SubscriptionParser.swift` — разбор plain/base64/двойного base64 и JSON-обёрток.
- `Models/CountryCatalog.swift` — страны, города, флаги, служебные названия и правила заголовка.
- `Models/PlanFormatting.swift` — сроки, остаток, трафик и сводка подписки.
- `Services/PingService.swift` — TCP-пинг через `NWConnection`.
- `Services/SpeedtestEngine.swift` — движок Speedtest (пинг, загрузка, отдача, отмена); `Services/SpeedtestController.swift` — состояние и UI-поток; `Views/SpeedtestView.swift` — экран.
- `VPN/TunnelEngine.swift` — протокол движка и честная заглушка; `VPN/VPNController.swift` — контроллер состояния. **Сюда подключается реальный VPN.**

Дополнительное описание новых функций и ограничений — в [Docs/FEATURES.md](Docs/FEATURES.md).

---

## Реальный VPN на iOS

Коротко: для настоящего туннеля нужны **PacketTunnel (Network Extension)** и **VPN-ядро (Xray/libXray или совместимое)**. В этом репозитории их нет — ни кода расширения, ни бинарника ядра, ни entitlements NetworkExtension.

1. Добавьте **новый target** типа *Network Extension → Packet Tunnel Provider* (например, `PacketTunnel`).
2. Включите для приложения и расширения capability **Network Extensions → Packet Tunnel** и **App Groups** (например, `group.pro.wengallbi.pn`). Добавьте entitlements-файлы.
3. Подключите Xray/libXray (или другое ядро с поддержкой ваших протоколов) к **target расширения**, а не к основному приложению. Соберите его как XCFramework/статическую библиотеку и проверьте лицензию (Xray-core распространяется под MPL-2.0).
4. В основном приложении реализуйте `TunnelEngine` через `NETunnelProviderManager` + `NETunnelProviderProtocol` (передача конфигурации сервера в `providerConfiguration`) и `NETunnelProviderSession.startVPNTunnel(options:)`. Наблюдайте `NEVPNStatusDidChange` и переводите статусы в `TunnelState`.
5. В `PacketTunnelProvider` реализуйте `startTunnel`/`stopTunnel`: прочитайте конфигурацию, запустите ядро, настройте `NEPacketTunnelNetworkSettings` и передайте трафик из `packetFlow` в ядро.
6. В `WengallbiPNApp.init()` замените `VPNController()` на `VPNController(engine: NetworkExtensionTunnelEngine())`. Дополнительно расширьте `TunnelEngine` потоком статусов (например, `onStateChange` или `AsyncStream<TunnelState>`) и подпишитесь на `NEVPNStatusDidChange`, чтобы `VPNController` не ставил `.connected` преждевременно.
7. Speedtest и запросы подписки/кабинета используют `URLSession`, поэтому после включения реального туннеля они пойдут через него без изменений; статус Speedtest берётся из `VPNController.state`. Для плиток «Загрузка»/«Отдача» на главной нужны отдельные счётчики трафика туннеля (App Group/расширение протокола).

Подробная пошаговая инструкция с примерами кода — в [Docs/REAL_TUNNEL.md](Docs/REAL_TUNNEL.md).

Учтите также:

- Для Network Extension нужен платный аккаунт Apple Developer и одобрение Network Extension entitlement у Apple.
- Реальный публичный VPN в App Store должен соблюдать правила Apple (использовать только публичные API, иметь политику конфиденциальности и т. д.).
- Xray/libXray увеличивает размер и потребление памяти расширения; на iOS у расширений жёсткие лимиты памяти.

---

## Ограничения текущей версии

- Нет реального VPN-туннеля (см. выше): статус всегда «НЕ ЗАЩИЩЕНО»; кнопка питания показывает объяснение.
- Плитки «Загрузка»/«Отдача» на главной всегда `—` (счётчиков трафика туннеля нет); таймер работает только для состояния `.connected`, которое в этой сборке не достигается.
- Speedtest измеряет скорость прямого подключения; он не является частью VPN-туннеля и не гарантирует, что трафик защищён.
- Пинг в списке серверов — TCP-соединение до `host:port`, не ICMP и не через туннель; может быть заблокирован сервером.
- Speedtest-запросы к пользовательским URL могут не работать, если сервер не поддерживает нужный метод/диапазон; ошибка показывается в интерфейсе.
- Нет отдельной проверки пинга одного сервера — только общая кнопка «Пинг».
- Парсер не поддерживает JSON-конфиги Xray (`outbounds`) и неизвестные схемы; поля вроде UUID/SNI сохраняются только внутри `rawLink`.
- Страна/город и служебные названия определяются эвристически по названию, флагу и хосту; полного геосправочника и определения по IP нет.
- WGL-ключ можно активировать только при наличии сети; кабинет и заголовки читаются только при загрузке подписки. При ошибке кабинета данные активации/заголовков сохраняются.
- Интерфейс только на русском (названия протоколов и Speedtest — латиницей); iPad не является целевым устройством; ориентация только портретная.
- Приложение использует ATS-исключение `NSAllowsArbitraryLoads` для прямых HTTP-ссылок и пользовательских URL Speedtest.
- В проекте нет unit-тестов и нет собранного бинарника.

### Статус проверки

Исходники подготовлены в Windows-окружении, где Xcode и Swift-компилятор недоступны. Сборка в Xcode не выполнялась; типы, импорты, ссылки на файлы и конфигурация проекта проверены статически. Перед использованием в Xcode ожидайте обычные для нового проекта мелкие правки (например, предупреждения Swift о строгой конкурентности или версии API) — их стоит исправить по выводу компилятора.

---

## Лицензии и атрибуция

- Логотип и визуальная концепция — из макета `wengallbi-pn-design` (файл `assets/logo.png` и рендер `renders/iphone.png`).
- Палитры четырёх тем и параметры фонов синхронизированы с Windows-версией клиента (`EmberTheme.cs`).
- Сторонние Swift-пакеты не используются. Задействованы только системные фреймворки SwiftUI, Foundation, Network и Security.
- При добавлении Xray/libXray необходимо соблюдать лицензию MPL-2.0 и включить её текст в поставку.
