import SwiftUI
import Charts

struct NetworkView: View {
    @ObservedObject private var network = NetworkManager.shared
    @State private var hours: Double = 2
    @State private var bitrate: Double = 15

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    verdictCard
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatTile(symbol: network.isOnline ? "wifi" : "wifi.slash",
                                 label: "Connection",
                                 value: network.connectionLabel,
                                 detail: connectionDetail)
                        StatTile(symbol: "arrow.down.circle.fill", label: "Download",
                                 value: network.downloadMbps.map { String(format: "%.1f Mbps", $0) } ?? "Not tested",
                                 detail: "Xbox: 10 Mbps minimum, 20 Mbps+ recommended on phones.")
                        StatTile(symbol: "timer", label: "Response time",
                                 value: network.pingMs.map { "\(Int($0.rounded())) ms" } ?? "Not tested",
                                 detail: "HTTPS response from xbox.com, median of 5. Lower is better.")
                        StatTile(symbol: "waveform.path.ecg", label: "Jitter",
                                 value: network.jitterMs.map { "\(Int($0.rounded())) ms" } ?? "Not tested",
                                 detail: "How much response time wobbles. Under 10 ms feels steady.")
                    }
                    Button {
                        Task { await network.runFullTest() }
                    } label: {
                        if network.testing {
                            HStack { ProgressView(); Text(network.testStatus.isEmpty ? "Testing" : network.testStatus) }
                                .frame(maxWidth: .infinity)
                        } else {
                            Label("Run speed test", systemImage: "speedometer")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent).tint(.xboxGreen)
                    .disabled(network.testing || !network.isOnline)
                    if let error = network.lastError {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.callout).foregroundStyle(.orange)
                    }
                    Text("The download test fetches about 10 MB from Cloudflare's speed endpoint. On cellular that counts against your data plan.")
                        .font(.caption).foregroundStyle(.secondary)
                    if network.history.count > 1 { historyCard }
                    dataCalculator
                    tipsCard
                }
                .padding(18)
            }
            .background(AppBackground())
            .navigationTitle("Network")
        }
    }

    private var connectionDetail: String {
        var parts: [String] = []
        if network.isExpensive { parts.append("metered or cellular") }
        if network.isConstrained { parts.append("Low Data Mode on") }
        if parts.isEmpty { parts.append(network.isOnline ? "Unmetered path" : "No path to the internet") }
        return parts.joined(separator: ", ")
    }

    private var verdictCard: some View {
        let verdict = network.verdict
        return HStack(spacing: 14) {
            IconBadge(symbol: verdict.symbol, size: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text(verdict.title).font(.title3.bold())
                Text(verdict.detail).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .glassCard()
        .accessibilityElement(children: .combine)
    }

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionHeader(title: "Speed history", symbol: "chart.line.uptrend.xyaxis")
                Button("Clear", role: .destructive) { network.clearHistory() }
                    .font(.caption)
            }
            Chart {
                ForEach(network.history) { sample in
                    LineMark(x: .value("When", sample.date), y: .value("Mbps", sample.mbps))
                        .foregroundStyle(Color.xboxBright)
                    AreaMark(x: .value("When", sample.date), y: .value("Mbps", sample.mbps))
                        .foregroundStyle(Color.xboxGreen.opacity(0.25))
                }
                RuleMark(y: .value("Recommended", 20))
                    .foregroundStyle(.orange)
                    .annotation(position: .top, alignment: .leading) {
                        Text("20 Mbps recommended").font(.caption2).foregroundStyle(.orange)
                    }
            }
            .frame(height: 170)
            .chartYAxisLabel("Mbps")
        }
        .padding(16)
        .glassCard()
    }

    private var dataCalculator: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Data use estimator", symbol: "chart.bar.fill")
            Text("Cloud streams are video. Estimate before a long cellular session.")
                .font(.caption).foregroundStyle(.secondary)
            HStack {
                Label("Stream rate", systemImage: "gauge.with.dots.needle.50percent")
                Spacer()
                Text("\(Int(bitrate)) Mbps").bold().monospacedDigit()
            }
            Slider(value: $bitrate, in: 5...25, step: 1)
                .accessibilityLabel("Stream rate in megabits per second")
            HStack {
                Label("Session length", systemImage: "clock.fill")
                Spacer()
                Text(hours == 1 ? "1 hour" : String(format: "%.1f hours", hours)).bold().monospacedDigit()
            }
            Slider(value: $hours, in: 0.5...8, step: 0.5)
                .accessibilityLabel("Session length in hours")
            let gigabytes = bitrate * 3600 * hours / 8 / 1000
            Label(String(format: "About %.1f GB for this session", gigabytes),
                  systemImage: "externaldrive.fill")
                .font(.headline)
            Text("Estimate only. Actual bitrate adapts to your connection and the game's stream quality.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(16)
        .glassCard()
    }

    private var tipsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Lag fix checklist", symbol: "wrench.and.screwdriver.fill")
            ForEach(tips, id: \.0) { tip in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: tip.0).foregroundStyle(Color.xboxBright).frame(width: 24)
                    Text(tip.1).font(.callout)
                    Spacer()
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private var tips: [(String, String)] {
        [("wifi", "Use 5 GHz Wi-Fi in the same room as the router when you can."),
         ("arrow.down.circle", "Pause big downloads and cloud backups on your network."),
         ("iphone", "Turn off Low Data Mode and any VPN for the session."),
         ("gamecontroller.fill", "A wired or close-range Bluetooth pad beats a far one."),
         ("battery.75", "Plug in. Low battery and heat both throttle performance."),
         ("safari", "If the stream stutters here, try Open in Safari from the Play tab.")]
    }
}
