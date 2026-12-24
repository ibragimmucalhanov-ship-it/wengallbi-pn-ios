import Foundation

/// Ошибки приложения с понятными русскими сообщениями.
enum WengallbiError: LocalizedError, Equatable, Sendable {
    case invalidActivationInput
    case invalidKeyFormat
    case invalidSubscriptionLink
    case busy
    case activationFailed(String)
    case subscriptionFetchFailed(String)
    case subscriptionLooksLikeHTML
    case subscriptionEmpty
    case noSubscription
    case noServerSelected
    case noServers
    case tunnelNotConfigured(String)
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidActivationInput:
            return "Введите ключ активации WGL-XXXXX-XXXXX-XXXXX-XXXXX или прямую ссылку на подписку."
        case .invalidKeyFormat:
            return "Проверьте ключ: он должен содержать 20 букв и цифр в формате WGL-XXXXX-XXXXX-XXXXX-XXXXX."
        case .invalidSubscriptionLink:
            return "Ссылка на подписку некорректна. Нужна полная ссылка вида https://example.com/subscription."
        case .busy:
            return "Дождитесь завершения текущей операции и попробуйте ещё раз."
        case .activationFailed(let message):
            return message
        case .subscriptionFetchFailed(let details):
            return "Не удалось загрузить подписку. \(details)"
        case .subscriptionLooksLikeHTML:
            return "По ссылке получена веб-страница вместо списка серверов. Проверьте ссылку на подписку."
        case .subscriptionEmpty:
            return "В подписке не найдено ни одного сервера. Поддерживаются ссылки vless://, vmess://, trojan://, ss:// и hysteria2://."
        case .noSubscription:
            return "Подписка не настроена. Введите ключ активации или ссылку на подписку."
        case .noServerSelected:
            return "Сначала выберите сервер."
        case .noServers:
            return "Список серверов пуст. Обновите подписку."
        case .tunnelNotConfigured(let reason):
            return reason
        case .network(let message):
            return message
        }
    }
}

/// Человекочитаемые сообщения для сетевых ошибок URLSession.
enum NetworkErrorText {
    static func message(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet:
                return "Нет подключения к интернету."
            case .timedOut:
                return "Сервер не ответил вовремя. Попробуйте ещё раз."
            case .cannotFindHost, .dnsLookupFailed:
                return "Не удалось найти сервер. Проверьте адрес и подключение."
            case .cannotConnectToHost:
                return "Не удалось подключиться к серверу."
            case .networkConnectionLost:
                return "Соединение с сервером прервалось."
            case .secureConnectionFailed,
                 .serverCertificateUntrusted,
                 .serverCertificateHasBadDate,
                 .serverCertificateNotYetValid,
                 .serverCertificateHasUnknownRoot:
                return "Не удалось установить защищённое соединение (TLS)."
            case .cancelled:
                return "Запрос отменён."
            default:
                return urlError.localizedDescription
            }
        }
        return error.localizedDescription
    }
}
