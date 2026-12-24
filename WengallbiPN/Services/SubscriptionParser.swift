import Foundation

/// Разбор ответа подписки.
///
/// Поддерживаются:
/// - plain-список ссылок `vless://`, `vmess://`, `trojan://`, `ss://`, `hysteria2://`, `hy2://`;
/// - base64 от такого списка (standard и URL-safe алфавиты, без padding),
///   в том числе двойной base64 (реальные ответы key.wengallbi.pro);
/// - JSON-обёртка вида `{"response": "<base64 или список>"}`.
///
/// Достаточно имени, хоста, порта и протокола; исходная ссылка сохраняется
/// целиком в `VPNServer.rawLink` для будущего VPN-движка.
enum SubscriptionParser {
    static func parse(_ raw: String) -> [VPNServer] {
        parse(raw, depth: 0)
    }

    /// Похоже ли содержимое на HTML-страницу, а не на конфигурацию.
    static func looksLikeHTML(_ raw: String) -> Bool {
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{FEFF}", with: "")
            .lowercased()
        let markers = ["<!doctype", "<html", "<head", "<body", "<div", "<script"]
        return markers.contains { cleaned.hasPrefix($0) }
    }

    // MARK: - Вход

    private static func parse(_ raw: String, depth: Int) -> [VPNServer] {
        guard depth <= 3 else { return [] }
        let text = cleanText(raw)
        guard !text.isEmpty else { return [] }

        if text.hasPrefix("{") || text.hasPrefix("[") {
            return parseJSONEnvelope(text, depth: depth)
        }

        // Подписка может прийти в base64, а кэш/прокси — ещё раз в base64.
        // Разворачиваем до трёх слоёв, пока декодирование даёт осмысленный текст.
        for _ in 0..<3 {
            guard let decoded = decodeBase64(text) else { break }
            let next = cleanText(decoded)
            guard !next.isEmpty else { break }
            text = next
            if text.hasPrefix("{") || text.hasPrefix("[") {
                return parseJSONEnvelope(text, depth: depth)
            }
        }

        return parseLines(text)
    }

    private static func parseJSONEnvelope(_ text: String, depth: Int) -> [VPNServer] {
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data, options: []) else {
            return []
        }
        if let dictionary = object as? [String: Any] {
            // Некоторые панели отдают {"response": "<base64>"}.
            if let response = dictionary["response"] as? String {
                return parse(response, depth: depth + 1)
            }
            if let array = dictionary["response"] as? [String] {
                return parseLines(array.joined(separator: "\n"))
            }
        }
        if let array = object as? [String] {
            return parseLines(array.joined(separator: "\n"))
        }
        return []
    }

    // MARK: - Строки

    private static func parseLines(_ text: String) -> [VPNServer] {
        var servers: [VPNServer] = []
        var seenIDs = Set<String>()
        for rawLine in text.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty, !line.hasPrefix("#") else { continue }
            guard let server = parseLine(line) else { continue }
            if seenIDs.insert(server.id).inserted {
                servers.append(server)
            }
        }
        return servers
    }

    private static func parseLine(_ line: String) -> VPNServer? {
        guard let separator = line.range(of: "://") else { return nil }
        let scheme = line[..<separator.lowerBound].lowercased()
        let body = String(line[separator.upperBound...])
        switch scheme {
        case "vless":
            return parseAuthorityLink(body: body, proto: .vless, line: line)
        case "trojan":
            return parseAuthorityLink(body: body, proto: .trojan, line: line)
        case "hysteria2", "hy2":
            return parseAuthorityLink(body: body, proto: .hysteria2, line: line)
        case "vmess":
            return parseVmess(body: body, line: line)
        case "ss":
            return parseShadowsocks(body: body, line: line)
        default:
            return nil
        }
    }

    /// VLESS / Trojan / Hysteria2: `userinfo@host:port[/path]?query#fragment`.
    private static func parseAuthorityLink(body: String, proto: ServerProtocol, line: String) -> VPNServer? {
        let (_, hostPort, _, fragment) = splitBody(body)
        guard let (host, port) = parseHostPort(hostPort), !host.isEmpty else { return nil }
        return makeServer(proto: proto, host: host, port: port, name: fragment, line: line)
    }

    /// VMess: base64 от JSON с полями add/port/id/ps.
    private static func parseVmess(body: String, line: String) -> VPNServer? {
        var payload = body
        var fragmentName = ""
        if let hash = payload.firstIndex(of: "#") {
            fragmentName = percentDecode(String(payload[payload.index(after: hash)...]))
            payload = String(payload[..<hash])
        }
        if let question = payload.firstIndex(of: "?") {
            payload = String(payload[..<question])
        }
        guard let decoded = decodeBase64(payload),
              let data = decoded.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data, options: []),
              let dictionary = object as? [String: Any] else {
            return nil
        }
        guard let host = stringValue(dictionary["add"])?
            .trimmingCharacters(in: .whitespacesAndNewlines), !host.isEmpty else {
            return nil
        }
        let port = intValue(dictionary["port"]) ?? 443
        var name = stringValue(dictionary["ps"]) ?? ""
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            name = fragmentName
        }
        return makeServer(proto: .vmess, host: host, port: port, name: name, line: line)
    }

    /// Shadowsocks (SIP002 и legacy):
    /// `ss://base64(method:password)@host:port#name`
    /// `ss://base64(method:password@host:port)#name`
    private static func parseShadowsocks(body: String, line: String) -> VPNServer? {
        var work = body
        var fragment = ""
        if let hash = work.firstIndex(of: "#") {
            fragment = percentDecode(String(work[work.index(after: hash)...]))
            work = String(work[..<hash])
        }
        if let question = work.firstIndex(of: "?") {
            work = String(work[..<question])
        }

        let hostPort: String
        if let at = work.lastIndex(of: "@") {
            hostPort = String(work[work.index(after: at)...])
        } else {
            guard let decoded = decodeBase64(work), let at = decoded.lastIndex(of: "@") else {
                return nil
            }
            hostPort = String(decoded[decoded.index(after: at)...])
        }

        guard let (host, port) = parseHostPort(hostPort), !host.isEmpty else { return nil }
        return makeServer(proto: .shadowsocks, host: host, port: port, name: fragment, line: line)
    }

    // MARK: - Общие помощники

    private static func makeServer(proto: ServerProtocol, host: String, port: Int, name: String, line: String) -> VPNServer {
        let cleanHost = host.trimmingCharacters(in: .whitespacesAndNewlines)
        let location = CountryCatalog.resolve(name: name, host: cleanHost)
        let displayName = sanitizeName(name, host: cleanHost)
        return VPNServer(
            id: StableIdentifier.make(for: line),
            name: displayName,
            host: cleanHost,
            port: normalizedPort(port),
            proto: proto,
            rawLink: line,
            location: location,
            pingMs: nil
        )
    }

    private static func splitBody(_ body: String) -> (userInfo: String, hostPort: String, query: String, fragment: String) {
        var work = body
        var fragment = ""
        if let hash = work.firstIndex(of: "#") {
            fragment = percentDecode(String(work[work.index(after: hash)...]))
            work = String(work[..<hash])
        }
        var query = ""
        if let question = work.firstIndex(of: "?") {
            query = String(work[work.index(after: question)...])
            work = String(work[..<question])
        }
        var userInfo = ""
        var hostPort = work
        if let at = work.lastIndex(of: "@") {
            userInfo = percentDecode(String(work[..<at]))
            hostPort = String(work[work.index(after: at)...])
        }
        if let slash = hostPort.firstIndex(of: "/") {
            hostPort = String(hostPort[..<slash])
        }
        return (userInfo, hostPort, query, fragment)
    }

    private static func parseHostPort(_ raw: String) -> (host: String, port: Int)? {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if let slash = value.firstIndex(of: "/") {
            value = String(value[..<slash])
        }

        if value.hasPrefix("[") {
            guard let close = value.firstIndex(of: "]") else { return nil }
            let host = String(value[value.index(after: value.startIndex)..<close])
            guard !host.isEmpty else { return nil }
            var port = 443
            let after = value[value.index(after: close)...]
            if after.hasPrefix(":"), let parsed = Int(after.dropFirst()) {
                port = normalizedPort(parsed)
            }
            return (host, port)
        }

        let colonCount = value.filter { $0 == ":" }.count
        if colonCount == 1, let colon = value.lastIndex(of: ":") {
            let host = String(value[..<colon])
            guard !host.isEmpty else { return nil }
            let portString = String(value[value.index(after: colon)...])
            let port = normalizedPort(Int(portString) ?? 443)
            return (host, port)
        }

        // Имя без порта или IPv6 без скобок.
        return (value, 443)
    }

    private static func normalizedPort(_ port: Int) -> Int {
        (port > 0 && port <= 65535) ? port : 443
    }

    private static func sanitizeName(_ name: String, host: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? host : trimmed
    }

    private static func percentDecode(_ value: String) -> String {
        value.removingPercentEncoding ?? value
    }

    private static func cleanText(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "\u{FEFF}", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func decodeBase64(_ raw: String) -> String? {
        var candidate = raw
            .replacingOccurrences(of: "\r", with: "")
            .replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\t", with: "")
        guard !candidate.isEmpty else { return nil }

        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=-_")
        guard candidate.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }

        candidate = candidate
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        let remainder = candidate.count % 4
        guard remainder != 1 else { return nil }
        if remainder > 0 {
            candidate += String(repeating: "=", count: 4 - remainder)
        }
        guard let data = Data(base64Encoded: candidate) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    private static func stringValue(_ value: Any?) -> String? {
        if let string = value as? String {
            return string
        }
        if let number = value as? NSNumber {
            return number.stringValue
        }
        return nil
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? NSNumber {
            return number.intValue
        }
        if let string = value as? String {
            return Int(string.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }
}
