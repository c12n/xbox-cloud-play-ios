import Foundation
import Network

struct SpeedSample: Codable, Identifiable {
    var id = UUID()
    var date: Date
    var mbps: Double
    var pingMs: Double
}

@MainActor
final class NetworkManager: ObservableObject {
    static let shared = NetworkManager()

    @Published var isOnline = false
    @Published var connectionLabel = "Checking"
    @Published var isExpensive = false
    @Published var isConstrained = false
    @Published var pingMs: Double?
    @Published var jitterMs: Double?
    @Published var downloadMbps: Double?
    @Published var testing = false
    @Published var testStatus = ""
    @Published var lastError: String?
    @Published var history: [SpeedSample] {
        didSet {
            if let data = try? JSONEncoder().encode(history) {
                UserDefaults.standard.set(data, forKey: "speedHistory")
            }
        }
    }

    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "network.monitor")

    private init() {
        if let data = UserDefaults.standard.data(forKey: "speedHistory"),
           let saved = try? JSONDecoder().decode([SpeedSample].self, from: data) {
            history = saved
        } else {
            history = []
        }
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in self?.apply(path) }
        }
        monitor.start(queue: queue)
    }

    private func apply(_ path: NWPath) {
        isOnline = path.status == .satisfied
        isExpensive = path.isExpensive
        isConstrained = path.isConstrained
        if path.usesInterfaceType(.wifi) { connectionLabel = "Wi-Fi" }
        else if path.usesInterfaceType(.cellular) { connectionLabel = "Cellular" }
        else if path.usesInterfaceType(.wiredEthernet) { connectionLabel = "Ethernet" }
        else if path.usesInterfaceType(.loopback) { connectionLabel = "Loopback" }
        else { connectionLabel = isOnline ? "Connected" : "Offline" }
    }

    /// Verdict against Microsoft guidance: 10 Mbps minimum, 20 Mbps+ recommended on phones and tablets.
    var verdict: (title: String, detail: String, symbol: String) {
        guard isOnline else { return ("Offline", "No connection. Cloud gaming needs internet.", "wifi.slash") }
        guard let mbps = downloadMbps else {
            return ("Not tested yet", "Run the speed test. Xbox lists 10 Mbps minimum and recommends 20 Mbps or more on phones and tablets.", "speedometer")
        }
        if mbps >= 50 { return ("Excellent", "Plenty of headroom for the highest cloud quality.", "checkmark.seal.fill") }
        if mbps >= 20 { return ("Ready to play", "At or above the 20 Mbps level Xbox recommends for phones and tablets.", "checkmark.circle.fill") }
        if mbps >= 10 { return ("Playable, tight", "Above the 10 Mbps minimum, below the 20 Mbps recommendation. Expect quality dips.", "exclamationmark.triangle.fill") }
        return ("Too slow", "Below the 10 Mbps minimum. Move closer to the router or switch networks.", "xmark.octagon.fill")
    }

    func runFullTest() async {
        guard !testing else { return }
        testing = true
        lastError = nil
        defer { testing = false }
        testStatus = "Measuring response time to Xbox"
        await measurePing()
        testStatus = "Measuring download speed (about 10 MB)"
        await measureDownload()
        testStatus = ""
        if let mbps = downloadMbps, let ping = pingMs {
            history.append(SpeedSample(date: Date(), mbps: mbps, pingMs: ping))
            history = Array(history.suffix(30))
        }
    }

    /// HTTPS response time to xbox.com. This is not raw ICMP ping; it is
    /// labelled that way in the UI.
    func measurePing() async {
        var times: [Double] = []
        let url = URL(string: "https://www.xbox.com/")!
        for _ in 0..<5 {
            var request = URLRequest(url: url)
            request.httpMethod = "HEAD"
            request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
            request.timeoutInterval = 10
            let start = Date()
            if let (_, response) = try? await URLSession.shared.data(for: request),
               (response as? HTTPURLResponse) != nil {
                times.append(Date().timeIntervalSince(start) * 1000)
            }
        }
        guard !times.isEmpty else { pingMs = nil; jitterMs = nil; return }
        let sorted = times.sorted()
        pingMs = sorted[sorted.count / 2]
        if times.count > 1 {
            let diffs = zip(times.dropFirst(), times).map { abs($0 - $1) }
            jitterMs = diffs.reduce(0, +) / Double(diffs.count)
        } else {
            jitterMs = nil
        }
    }

    func measureDownload() async {
        // Cloudflare's public speed endpoint, fixed 10 MB payload.
        let bytes = 10_000_000
        let url = URL(string: "https://speed.cloudflare.com/__down?bytes=\(bytes)")!
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.timeoutInterval = 60
        let start = Date()
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200, data.count >= bytes * 9 / 10 else {
                downloadMbps = nil
                lastError = "Speed test failed: server returned \(status) with \(data.count) bytes."
                return
            }
            let seconds = max(Date().timeIntervalSince(start), 0.01)
            downloadMbps = Double(data.count) * 8 / seconds / 1_000_000
        } catch {
            downloadMbps = nil
            lastError = "Speed test failed: \(error.localizedDescription)"
        }
    }

    func clearHistory() { history = [] }
}
