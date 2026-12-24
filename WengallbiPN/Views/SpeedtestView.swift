import SwiftUI
import Foundation

struct SpeedtestView: View {
    @EnvironmentObject private var controller: SpeedtestController
    @EnvironmentObject private var vpn: VPNController
    @EnvironmentObject private var appearance: AppearanceStore

    var body: some View {
        ZStack {
            WBackground()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 14) {
                    header
                    tilesRow
                    gaugeCard
                    controlCard
                    footerNote
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 18)
            }
        }
    }

    // MARK: - Заголовок и статус канала

    private var header: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Speedtest")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.text)
                Text("Собственный замер скорости Wengallbi: задержка, загрузка и отдача")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            channelBadge
        }
        .padding(.top, 2)
    }

    private var channelBadge: some View {
        let viaVPN = vpn.state.isConnected
        return HStack(spacing: 6) {
            Circle()
                .fill(viaVPN ? Theme.accent : Theme.textSecondary)
                .frame(width: 5, height: 5)
            Text(viaVPN ? "ЧЕРЕЗ VPN" : "НАПРЯМУЮ")
                .font(.system(size: 9.5, weight: .bold, design: .rounded))
                .foregroundStyle(viaVPN ? Theme.accentLight : Theme.textSecondary)
                .fixedSize()
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .background(Capsule().fill(viaVPN ? Theme.accentSoft : Theme.card))
        .overlay(
            Capsule()
                .strokeBorder(viaVPN ? Theme.accent.opacity(0.28) : Theme.border, lineWidth: 1)
        )
    }

    // MARK: - Плитки

    private var tilesRow: some View {
        HStack(spacing: 9) {
            SpeedtestStatTile(
                title: "ПИНГ",
                systemImage: "timer",
                value: pingValue,
                unit: "мс",
                footer: pingFooter
            )
            SpeedtestStatTile(
                title: "ЗАГРУЗКА",
                systemImage: "arrow.down",
                value: downloadValue,
                unit: "Мбит/с",
                footer: downloadFooter
            )
            SpeedtestStatTile(
                title: "ОТДАЧА",
                systemImage: "arrow.up",
                value: uploadValue,
                unit: "Мбит/с",
                footer: uploadFooter
            )
        }
    }

    private var pingValue: String {
        guard let ping = controller.pingMs else { return "—" }
        return String(format: "%.0f", ping)
    }

    private var downloadValue: String {
        guard let download = controller.downloadMbps else { return "—" }
        return String(format: "%.2f", download)
    }

    private var uploadValue: String {
        guard let upload = controller.uploadMbps else { return "—" }
        return String(format: "%.2f", upload)
    }

    private var pingFooter: String {
        if controller.isRunning && controller.stage == .ping { return "Измеряем задержку…" }
        return controller.pingMs == nil ? "Ещё не измерено" : "До узла замера"
    }

    private var downloadFooter: String {
        if controller.isRunning && controller.stage == .download { return "Идёт замер…" }
        return controller.downloadMbps == nil ? "Ещё не измерено" : "Скорость приёма"
    }

    private var uploadFooter: String {
        if controller.isRunning && controller.stage == .upload { return "Идёт замер…" }
        return controller.uploadMbps == nil ? "Ещё не измерено" : "Скорость отправки"
    }

    // MARK: - Шкала

    private var gaugeCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Скорость канала")
                .font(.system(size: 16.5, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
            Text("Наш замер в реальном времени")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textSecondary)

            GeometryReader { proxy in
                let size = proxy.size
                ZStack {
                    RadialGradient(
                        colors: [Theme.accent.opacity(0.16), Color.clear],
                        center: UnitPoint(x: 0.5, y: 0.72),
                        startRadius: 0,
                        endRadius: min(size.width, size.height) * 0.55
                    )

                    Canvas { context, canvasSize in
                        let center = CGPoint(x: canvasSize.width / 2, y: canvasSize.height * 0.78)
                        let radius = min(canvasSize.width * 0.35, canvasSize.height * 0.62)
                        guard radius > 10 else { return }

                        var track = Path()
                        track.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(180),
                            endAngle: .degrees(360),
                            clockwise: false
                        )
                        context.stroke(
                            track,
                            with: .color(Theme.borderStrong),
                            style: StrokeStyle(lineWidth: 4, lineCap: .round)
                        )

                        let fraction = gaugeFraction
                        if fraction > 0.002 {
                            var progress = Path()
                            progress.addArc(
                                center: center,
                                radius: radius,
                                startAngle: .degrees(180),
                                endAngle: .degrees(180 + 180 * fraction),
                                clockwise: false
                            )
                            context.stroke(
                                progress,
                                with: .color(Theme.accent),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                        }

                        let ticks = 60
                        for index in 0..<ticks {
                            let position = Double(index) / Double(ticks - 1)
                            let angle = (180.0 + 180.0 * position) * Double.pi / 180.0
                            let inner = radius - 10
                            let outer = radius + 4
                            var tick = Path()
                            tick.move(to: CGPoint(
                                x: center.x + inner * CGFloat(cos(angle)),
                                y: center.y + inner * CGFloat(sin(angle))
                            ))
                            tick.addLine(to: CGPoint(
                                x: center.x + outer * CGFloat(cos(angle)),
                                y: center.y + outer * CGFloat(sin(angle))
                            ))
                            let lit = position <= fraction
                            context.stroke(
                                tick,
                                with: .color(lit ? Theme.accentLight : Theme.border),
                                lineWidth: (index % 5 == 0) ? 2.0 : 1.0
                            )
                        }
                    }

                    VStack(spacing: 2) {
                        Text(gaugeValueText)
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Theme.text)
                        Text("Мбит/с")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                        Text(gaugeStageLabel)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .offset(y: -8)
                }
            }
            .frame(height: 210)

            Text("Шкала 0–\(gaugeScaleText) Мбит/с")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .wCard(radius: 22, padding: 16)
    }

    private var gaugePeak: Double {
        max(controller.currentMbps, controller.downloadMbps ?? 0, controller.uploadMbps ?? 0)
    }

    private var gaugeScale: Double {
        let scales: [Double] = [50, 100, 250, 500, 1000, 2500, 5000, 10000]
        for scale in scales where gaugePeak <= scale * 0.8 {
            return scale
        }
        return 10000
    }

    private var gaugeDisplayedSpeed: Double {
        if controller.isRunning { return controller.currentMbps }
        return controller.downloadMbps ?? controller.uploadMbps ?? 0
    }

    private var gaugeFraction: Double {
        max(0, min(1, gaugeDisplayedSpeed / gaugeScale))
    }

    private var gaugeValueText: String {
        if controller.isRunning || controller.hasResult {
            return String(format: "%.2f", gaugeDisplayedSpeed)
        }
        return "—"
    }

    private var gaugeScaleText: String {
        String(format: "%.0f", gaugeScale)
    }

    private var gaugeStageLabel: String {
        if controller.stage == .failed { return "Замер не выполнен" }
        if controller.isRunning {
            switch controller.stage {
            case .ping: return "Проверка задержки"
            case .download: return "Загрузка"
            case .upload: return "Отдача"
            default: return "Идёт замер…"
            }
        }
        if controller.stage == .done { return "Загрузка · результат" }
        if controller.stopped { return "Замер остановлен" }
        if controller.hasResult { return "Последний результат" }
        return "Готов к запуску"
    }

    // MARK: - Управление

    private var controlCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Проверка скорости")
                .font(.system(size: 16.5, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.text)
            Text("Собственный движок Wengallbi")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textSecondary)

            WPrimaryButton(title: actionTitle, systemImage: actionIcon) {
                controller.toggle()
            }

            if showProgress {
                VStack(alignment: .leading, spacing: 5) {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Theme.border)
                            Capsule()
                                .fill(Theme.accent)
                                .frame(width: proxy.size.width * progressFraction)
                        }
                    }
                    .frame(height: 6)

                    HStack {
                        Text(controller.stageTitle)
                            .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(controller.stage == .failed ? Theme.danger : Theme.text)
                        Spacer()
                        Text("\(Int(controller.percent.rounded()))%")
                            .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            } else {
                Text(controller.stageTitle)
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.text)
            }

            if let errorMessage = controller.errorMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.danger)
                    Text(errorMessage)
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Theme.danger.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Theme.danger.opacity(0.25), lineWidth: 1)
                )
            } else {
                Text(controller.message)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 0) {
                SpeedtestStepRow(
                    title: "Пинг",
                    value: stepPingText,
                    isDone: stepDone(controller.pingMs, stage: .ping),
                    isActive: controller.isRunning && controller.stage == .ping
                )
                SpeedtestStepRow(
                    title: "Загрузка",
                    value: stepDownloadText,
                    isDone: stepDone(controller.downloadMbps, stage: .download),
                    isActive: controller.isRunning && controller.stage == .download
                )
                SpeedtestStepRow(
                    title: "Отдача",
                    value: stepUploadText,
                    isDone: stepDone(controller.uploadMbps, stage: .upload),
                    isActive: controller.isRunning && controller.stage == .upload
                )
            }

            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)

            VStack(alignment: .leading, spacing: 5) {
                Text("МЕТОД")
                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                    .tracking(1.1)
                    .foregroundStyle(Theme.textTertiary)
                Text("Пинг: 4 запроса · Загрузка: 4 потока, 6 секунд · Отдача: 3 потока, 5 секунд")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Свой алгоритм Wengallbi Speedtest · узел замера настраивается в «Профиле»")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(vpnNote)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(vpn.state.isConnected ? Theme.accentLight : Theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .wCard(radius: 22, padding: 16)
    }

    private var actionTitle: String {
        if controller.isRunning { return "Остановить" }
        return controller.hasResult ? "Повторить тест" : "Запустить тест"
    }

    private var actionIcon: String {
        controller.isRunning ? "stop.fill" : "play.fill"
    }

    private var showProgress: Bool {
        controller.isRunning || controller.stage == .done || controller.percent > 0.5
    }

    private var progressFraction: CGFloat {
        CGFloat(max(0, min(1, controller.percent / 100)))
    }

    private var vpnNote: String {
        if vpn.state.isConnected {
            return "Тест идёт через VPN-туннель Wengallbi PN."
        }
        return "VPN не подключён: измеряется прямое подключение."
    }

    private func stepDone<T>(_ value: T?, stage: SpeedtestStage) -> Bool {
        guard value != nil else { return false }
        return !(controller.isRunning && controller.stage == stage)
    }

    private var stepPingText: String {
        guard let ping = controller.pingMs else { return "—" }
        return "\(Int(ping.rounded())) мс"
    }

    private var stepDownloadText: String {
        guard let download = controller.downloadMbps else { return "—" }
        return String(format: "%.2f Мбит/с", download)
    }

    private var stepUploadText: String {
        guard let upload = controller.uploadMbps else { return "—" }
        return String(format: "%.2f Мбит/с", upload)
    }

    private var footerNote: some View {
        Text("Замер выполняется через URLSession. Текущий статус: \(channelText).")
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 6)
    }

    private var channelText: String {
        vpn.state.isConnected ? "через VPN" : "напрямую"
    }
}

// MARK: - Плитка Speedtest

private struct SpeedtestStatTile: View {
    @EnvironmentObject private var appearance: AppearanceStore

    let title: String
    let systemImage: String
    let value: String
    let unit: String
    let footer: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 9, weight: .bold))
                Text(title)
                    .font(.system(size: 8.2, weight: .bold, design: .rounded))
                    .tracking(0.9)
                    .lineLimit(1)
            }
            .foregroundStyle(Theme.textTertiary)

            Spacer(minLength: 0)

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value)
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.text)
                    .minimumScaleFactor(0.65)
                    .lineLimit(1)
                Text(unit)
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
            }

            Text(footer)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 3)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Theme.border, lineWidth: 1)
        )
    }
}

// MARK: - Строка этапа

private struct SpeedtestStepRow: View {
    @EnvironmentObject private var appearance: AppearanceStore

    let title: String
    let value: String
    let isDone: Bool
    let isActive: Bool

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                if isDone {
                    Circle()
                        .fill(Theme.accent)
                        .frame(width: 18, height: 18)
                    Image(systemName: "checkmark")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(Color.white)
                } else {
                    Circle()
                        .strokeBorder(
                            isActive ? Theme.accentLight : Theme.borderStrong,
                            lineWidth: 1.4
                        )
                        .frame(width: 18, height: 18)
                    if isActive {
                        Circle()
                            .fill(Theme.accentLight)
                            .frame(width: 8, height: 8)
                    }
                }
            }

            Text(title)
                .font(.system(size: 11.5, weight: rowWeight, design: .rounded))
                .foregroundStyle((isDone || isActive) ? Theme.text : Theme.textTertiary)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle((isDone || isActive) ? Theme.text : Theme.textTertiary)
                .lineLimit(1)
        }
        .padding(.vertical, 7)
    }

    private var rowWeight: Font.Weight {
        (isDone || isActive) ? .semibold : .regular
    }
}
