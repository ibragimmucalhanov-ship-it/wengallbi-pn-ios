# Как подключить реальный VPN-туннель (PacketTunnel + Xray)

Этот документ — план интеграции, а не часть текущей сборки. В репозитории **нет** target'а PacketTunnel, entitlements NetworkExtension и VPN-ядра. Код в блоках ниже приведён для примера: он не компилировался в этом проекте, а конкретные имена API Xray/libXray зависят от выбранной вами сборки ядра.

Описание остальных возможностей iOS-клиента (тем, фонов, флагов, подписки/кабинета, Speedtest и ссылок) — в [FEATURES.md](FEATURES.md).

## 1. Что добавится

| Компонент | Где | Назначение |
|---|---|---|
| `PacketTunnel` (app extension) | новый target | `NEPacketTunnelProvider`, который поднимает TUN и запускает ядро |
| Xray/libXray (XCFramework/статическая библиотека) | только в target расширения | VPN-ядро (VLESS/VMess/Trojan/Shadowsocks/Hysteria2 и т. д.) |
| `NetworkExtensionTunnelEngine` | основной target, например `WengallbiPN/VPN/NetworkExtensionTunnelEngine.swift` | реализация `TunnelEngine` через `NETunnelProviderManager` |
| entitlement `packet-tunnel-provider` + App Group | оба target'а | разрешение на VPN и обмен данными |
| Конвертер `VPNServer.rawLink` → JSON-конфиг Xray | лучше общий код для app/extension | проверка и подготовка конфигурации для ядра |

Текущее приложение уже разделено так, что UI и подписка не зависят от движка. `SubscriptionStore` загружает серверы, `HomeView` читает `VPNController.state`, а кнопка питания вызывает `VPNController.connect(server:)`.

## 2. Entitlements и App Group

В Apple Developer Portal создайте App Group, например `group.pro.wengallbi.pn`, и включите Network Extension (Packet Tunnel) для обоих Bundle ID:

- `pro.wengallbi.pn`
- `pro.wengallbi.pn.PacketTunnel`

Пример `PacketTunnel.entitlements` (и аналогично для приложения, если Xcode требует entitlement для `NETunnelProviderManager`):

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>com.apple.developer.networking.networkextension</key>
    <array>
        <string>packet-tunnel-provider</string>
    </array>
    <key>com.apple.security.application-groups</key>
    <array>
        <string>group.pro.wengallbi.pn</string>
    </array>
</dict>
</plist>
```

В Xcode включите соответствующие capabilities в **Signing & Capabilities** у обоих target'ов. Для сборки на симуляторе entitlement NetworkExtension обычно не обязателен, но запуск и отладка реального туннеля всё равно требуют устройства и провижининга.

## 3. Target PacketTunnel

1. Xcode → **File → New → Target → Network Extension → Packet Tunnel Provider**.
   - Product Name: `PacketTunnel`;
   - Bundle ID: `pro.wengallbi.pn.PacketTunnel`;
   - язык Swift.
2. В `Info.plist` расширения Xcode добавит `NSExtension`. Он должен выглядеть примерно так:

```xml
<key>NSExtension</key>
<dict>
    <key>NSExtensionPointIdentifier</key>
    <string>com.apple.networkextension.packet-tunnel</string>
    <key>NSExtensionPrincipalClass</key>
    <string>$(PRODUCT_MODULE_NAME).PacketTunnelProvider</string>
</dict>
```

3. В target расширения добавьте XCFramework с ядром (Xray/libXray или совместимое) и, при необходимости, файлы-обёртки. Не добавляйте ядро в основной target: оно нужно только расширению, а основной target должен оставаться лёгким.
4. Добавьте `PacketTunnel` в `project.yml` (если пользуетесь XcodeGen) либо создайте target в Xcode. Для XcodeGen понадобится target типа `app-extension`, `INFOPLIST_FILE`, `CODE_SIGN_ENTITLEMENTS` и встраивание расширения в приложение. Точный синтаксис зависит от версии XcodeGen; проверьте сгенерированный проект в Xcode.
5. Убедитесь, что `VPNController` в основном приложении может получить движок, а `TunnelEngine` реализован в основном target'е (см. шаг 4).

### Скелет провайдера

```swift
import NetworkExtension

final class PacketTunnelProvider: NEPacketTunnelProvider {
    private var xrayBridge: XrayBridge?

    override func startTunnel(
        options: [String: NSObject]?,
        completionHandler: @escaping (Error?) -> Void
    ) {
        guard let proto = protocolConfiguration as? NETunnelProviderProtocol,
              let server = proto.providerConfiguration?["server"] as? [String: Any],
              let rawLink = server["rawLink"] as? String else {
            completionHandler(PacketTunnelError.invalidConfiguration)
            return
        }

        do {
            // 1. Преобразовать rawLink/поля сервера в конфигурацию Xray.
            let xrayConfig = try XrayConfigBuilder.makeConfig(from: rawLink)
            let configData = try JSONSerialization.data(withJSONObject: xrayConfig, options: [])

            // 2. Настройки TUN. Адреса/маршруты подберите под выбранное ядро.
            let settings = NEPacketTunnelNetworkSettings(tunnelRemoteAddress: "127.0.0.1")
            settings.mtu = 1400
            let ipv4 = NEIPv4Settings(addresses: ["10.7.0.2"], subnetMasks: ["255.255.255.0"])
            ipv4.includedRoutes = [NEIPv4Route.default()]
            settings.ipv4Settings = ipv4
            settings.dnsSettings = NEDNSSettings(servers: ["1.1.1.1", "8.8.8.8"])

            setTunnelNetworkSettings(settings) { [weak self] error in
                guard let self else {
                    completionHandler(PacketTunnelError.cancelled)
                    return
                }
                if let error {
                    completionHandler(error)
                    return
                }

                // 3. Запустить ядро. packetFlow — это мост между TUN и Xray.
                //    Конкретный способ запуска зависит от интеграции libXray:
                //    у одних сборок есть готовый TUN-адаптер, другим нужен
                //    собственный стек (gVisor/lwIP) и собственный обработчик packetFlow.
                do {
                    self.xrayBridge = try XrayBridge(
                        config: configData,
                        packetFlow: self.packetFlow
                    )
                    try self.xrayBridge?.start()
                    completionHandler(nil)
                } catch {
                    completionHandler(error)
                }
            }
        } catch {
            completionHandler(error)
        }
    }

    override func stopTunnel(
        with reason: NEProviderStopReason,
        completionHandler: @escaping () -> Void
    ) {
        xrayBridge?.stop()
        xrayBridge = nil
        completionHandler()
    }
}
```

`XrayBridge` и `XrayConfigBuilder` — условные имена. Их нужно написать под выбранную вами библиотеку (libXray, собственные Go-биндинги и т. п.). Важно: ядро должно быть запущено **внутри расширения** и получать трафик из `packetFlow`; без этого VPN не работает.

## 4. Реализация TunnelEngine в основном приложении

```swift
import Foundation
import NetworkExtension

@MainActor
final class NetworkExtensionTunnelEngine: TunnelEngine {
    var isConfigured: Bool { true }
    var unconfiguredReason: String { "" }

    private var manager: NETunnelProviderManager?

    func connect(to server: VPNServer) async throws {
        let manager = try await loadOrCreateManager()

        let provider = NETunnelProviderProtocol()
        provider.providerBundleIdentifier = "pro.wengallbi.pn.PacketTunnel"
        provider.serverAddress = server.host
        provider.providerConfiguration = [
            "server": [
                "name": server.name,
                "host": server.host,
                "port": server.port,
                "proto": server.proto.rawValue,
                "rawLink": server.rawLink
            ]
        ]

        manager.protocolConfiguration = provider
        manager.localizedDescription = "Wengallbi PN"
        manager.isEnabled = true

        try await manager.saveToPreferences()
        try await manager.loadFromPreferences()
        try manager.connection.startVPNTunnel()
        self.manager = manager
    }

    func disconnect() async {
        manager?.connection.stopVPNTunnel()
    }

    private func loadOrCreateManager() async throws -> NETunnelProviderManager {
        let managers = try await NETunnelProviderManager.loadAllFromPreferences()
        return managers.first ?? NETunnelProviderManager()
    }
}
```

Замечания:

- `saveToPreferences()` и `loadFromPreferences()` асинхронные — сверяйтесь с актуальными сигнатурами NetworkExtension для вашей версии Xcode (в старых SDK используются completion-handler варианты).
- `VPNController` сейчас после успешного `engine.connect(to:)` переводит состояние в `.connected`. Для реального движка этого мало: туннель может упасть уже после запуска. Расширьте `TunnelEngine` потоком статусов — например, добавьте `var onStateChange: ((TunnelState) -> Void)?` или `AsyncStream<TunnelState>`, — подпишитесь на `NEVPNStatusDidChange` и сопоставляйте:

```swift
extension NEVPNStatus {
    var tunnelState: TunnelState {
        switch self {
        case .invalid: return .disconnected
        case .disconnected: return .disconnected
        case .connecting: return .connecting
        case .connected: return .connected(since: Date())
        case .reasserting: return .connecting
        case .disconnecting: return .disconnecting
        @unknown default: return .disconnected
        }
    }
}
```

  После этого `VPNController.connect` должен дожидаться настоящего статуса `.connected` (или таймаута), а не ставить `.connected` сразу после возврата из `engine.connect`. UI уже умеет отображать `.connecting`, `.connected` и `.failed`.
- Номер порта/проверка конфигурации в провайдере должны вернуть ошибку в `completionHandler`, иначе система покажет «connecting» и в итоге упадёт по таймауту.

## 5. Подключение движка к приложению

В `WengallbiPNApp.init()` замените:

```swift
_vpn = StateObject(wrappedValue: VPNController())
```

на:

```swift
_vpn = StateObject(wrappedValue: VPNController(engine: NetworkExtensionTunnelEngine()))
```

После этого:

- кнопка питания на главной будет вызывать настоящий `startVPNTunnel`;
- статус «ЗАЩИЩЕНО» появится только когда провайдер реально подключится;
- таймер на главной начнёт идти от момента `.connected`;
- объяснение «VPN-туннель не настроен» больше не будет показываться.

`NetworkExtensionTunnelEngine` импортирует NetworkExtension только в основном target'е; текущие исходники без него по-прежнему собираются и работают в симуляторе.

## 6. Конвертация сервера в конфигурацию Xray

Сейчас `VPNServer` хранит имя, хост, порт, протокол, локацию, пинг и исходную ссылку `rawLink`. Для Xray понадобится полноценный конвертер:

- разобрать `rawLink` в поля (`uuid`/`password`/`method`, `sni`, `flow`, `network`, `security`, `ws`/`grpc`/`xhttp`-параметры, Reality-ключи и т. д.);
- собрать outbound Xray и итоговый JSON (inbound `tun`/`socks` + outbound + routing/dns);
- при желании переиспользовать логику `SubscriptionParser.cs` из Windows-версии клиента — она уже умеет собирать `streamSettings` и outbounds для VLESS/VMess/Trojan/Shadowsocks/Hysteria2.

Проверьте, что конфигурация не содержит неудобных для iOS полей и что ядро в расширении понимает выбранный inbound. Пароль/ключи передавайте в расширение через `providerConfiguration` (или App Group), но не логируйте их.

## 7. Счётчики скорости

Плитки «Загрузка» и «Отдача» сейчас показывают `—`. Чтобы их оживить:

- считайте байты в провайдере (или берите статистику у Xray);
- сохраняйте счётчики в общий App Group-контейнер (например, `UserDefaults(suiteName:)` или файл) и обновляйте их раз в секунду;
- в основном приложении читайте значения и передавайте в `HomeView`; сейчас `HomeView` жёстко задаёт `—`.

Без этого плитки остаются честными `—`, даже после подключения туннеля.

## 8. Чек-лист интеграции

- [ ] Создан target `PacketTunnel` с типом Packet Tunnel Provider.
- [ ] В entitlements обоих target'ов есть `packet-tunnel-provider` и App Group.
- [ ] Xray/libXray подключён к расширению и запускается из `startTunnel`.
- [ ] `NetworkExtensionTunnelEngine` реализует `TunnelEngine` и вызывает `startVPNTunnel`.
- [ ] `VPNController` получает статусы из `NEVPNStatusDidChange` и не ставит `.connected` преждевременно.
- [ ] `WengallbiPNApp` создаёт `VPNController` с новым движком.
- [ ] Проверено на физическом устройстве с рабочим сервером.
- [ ] Проверено поведение при отзыве разрешения VPN, ошибке ядра и остановке туннеля системой.
- [ ] Проверены лицензии ядра (MPL-2.0 для Xray-core) и требования App Store.

## 9. Куда что класть

| Файл/папка | Назначение |
|---|---|
| `WengallbiPN/VPN/TunnelEngine.swift` | протокол `TunnelEngine`, `TunnelState`, `UnconfiguredTunnelEngine` |
| `WengallbiPN/VPN/VPNController.swift` | контроллер состояния; сюда передаётся реальный движок |
| `WengallbiPN/VPN/NetworkExtensionTunnelEngine.swift` | **новый файл** — реализация движка через NetworkExtension |
| `WengallbiPN/App/WengallbiPNApp.swift` | создание `VPNController`; заменить движок |
| `PacketTunnel/` | **новый target**: `PacketTunnelProvider.swift`, `Info.plist`, entitlements, обёртка Xray |
| `Vendor/` или `Packages/` | XCFramework/библиотека ядра (не коммитьте большие бинарники без необходимости и проверяйте лицензии) |
| `project.yml` | описание нового target'а и зависимостей, если пользуетесь XcodeGen |

Если основной target был создан через готовый `WengallbiPN.xcodeproj` (Xcode 16, синхронизируемая папка `WengallbiPN/`), новые Swift-файлы внутри `WengallbiPN/VPN/` подхватятся автоматически, но **новый target PacketTunnel всё равно нужно добавить в проект вручную**.

## 10. Связь с новыми возможностями клиента

Новые функции не требуют изменений в плане интеграции туннеля, но вот что важно учитывать:

- **Speedtest** (`Services/SpeedtestEngine.swift`, `SpeedtestController.swift`, `Views/SpeedtestView.swift`) использует обычный `URLSession`. После запуска PacketTunnel системный трафик URLSession пойдёт через туннель автоматически — отдельный код для этого не нужен. Статус «ЧЕРЕЗ VPN»/«НАПРЯМУЮ» на экране Speedtest читается из `VPNController.state.isConnected`; пока движок не сконфигурирован, всегда отображается «НАПРЯМУЮ».
- **Подписка и кабинет** (`Services/SubscriptionStore.swift`, `ActivationClient.swift`) не зависят от туннеля: они загружают серверы, заголовки `Subscription-Userinfo`, `Profile-Web-Page-Url` и данные кабинета `https://app.wengallbi.pro/api/cabinet/<token>` до подключения. При появлении движка конфигурацию сервера можно передавать в PacketTunnel через `providerConfiguration` (поле `rawLink` уже сохраняется у каждого сервера).
- **Темы и фоны** (`Theme/AppearanceStore.swift`, `Theme/Theme.swift`) — чисто UI-слой; на туннель не влияют. Выбор хранится в `UserDefaults` (`wengallbi.theme`, `wengallbi.background`), поэтому переживает перезапуск приложения.
- **Флаги и названия серверов** (`Models/CountryCatalog.swift`, `VPNServer.swift`) используются только для отображения. Логика: флаг-эмодзи → страна/алиас → город → служебные названия (EU) → код в имени/хосте; заголовки очищаются от эмодзи.
- **Плитки «Загрузка»/«Отдача» на главной** по-прежнему требуют счётчиков трафика туннеля (App Group/расширение протокола); Speedtest их не заменяет.
- **Ссылки** `wengallbi.pro` и `@wengallbipn` находятся внизу «Профиля» и открываются системно; к VPN-слою не относятся.

Ограничения текущей сборки (нет PacketTunnel/Xray, нет реального статуса `.connected`, Speedtest идёт напрямую, сборка Swift не выполнялась) перечислены в [README.md](../README.md) и [FEATURES.md](FEATURES.md).
