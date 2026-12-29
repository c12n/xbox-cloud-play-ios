import SwiftUI
import Combine
import WebKit
import UIKit
import AVFoundation

@MainActor
final class WebController: ObservableObject {
    /// One long-lived web view for the whole app. Recreating it would kill
    /// a running stream when SwiftUI rebuilds the Play tab.
    static let shared = WebController()
    let webView: WKWebView
    @Published var isLoading = false
    @Published var canGoBack = false
    @Published var canGoForward = false
    @Published var host = ""
    @Published var loadError: String?
    /// Session state lives here, not in PlayView @State, so a rebuilt
    /// PlayView (rotation, sidebar, Stage Manager resize) keeps the session.
    @Published var started = false
    @Published var showControls = true
    var sessionStart: Date?
    var sessionMode: PlayMode = .cloud
    private var lastAccounted = Date()

    init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // persistent Microsoft sign-in
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        config.preferences.javaScriptCanOpenWindowsAutomatically = true
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        // xbox.com checks for a supported browser; WKWebView's default UA
        // has no Safari token, so append one instead of faking a browser.
        config.applicationNameForUserAgent = "Version/\(ProcessInfo.processInfo.operatingSystemVersion.majorVersion).0 Mobile/15E148 Safari/604.1"
        webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = false // edge swipe would unload the stream
        webView.allowsLinkPreview = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.bounces = false
        webView.scrollView.showsVerticalScrollIndicator = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.scrollView.minimumZoomScale = 1
        webView.scrollView.maximumZoomScale = 1
    }

    /// Better xCloud userscript by redphx (MIT, bundled unmodified v6.7.13).
    /// Adds 1080p/HQ stream options, touch controls for all games, stream
    /// stats, screenshots, volume boost and more inside the Xbox player.
    /// Guarded to the play pages so Microsoft sign-in pages stay untouched.
    private static let cachedScript: String? = betterXCloudScript()
    private static func betterXCloudScript() -> String? {
        guard let url = Bundle.main.url(forResource: "better-xcloud.user", withExtension: "js"),
              let source = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        return """
        (() => {
          const h = location.hostname, p = location.pathname.toLowerCase();
          if (h !== 'www.xbox.com') return;
          const authReturn = p.includes('/auth/msa') && location.search.toLowerCase().includes('loggedin');
          const play = (p.includes('/play') || p.includes('/remoteplay')) && !p.includes('/xbox-game-pass/play-day-one');
          if (!authReturn && !play) return;
          window.BX_FLAGS = { CheckForUpdate: false, SafariWorkaround: true };
        \(source)
        })();
        """
    }

    func load(_ url: URL) {
        loadError = nil
        // Reconcile Settings toggles on every load so they apply without
        // relaunching the app.
        let ucc = webView.configuration.userContentController
        ucc.removeAllUserScripts()
        if UserDefaults.standard.object(forKey: "betterXCloud") as? Bool ?? true,
           let script = Self.cachedScript {
            ucc.addUserScript(WKUserScript(source: script, injectionTime: .atDocumentStart,
                                           forMainFrameOnly: true))
        }
        webView.customUserAgent = UserDefaults.standard.bool(forKey: "desktopUA")
            ? "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15"
            : nil
        // Gamepad detection on iOS checks the active input target at page
        // load, so become first responder before loading.
        webView.becomeFirstResponder()
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
        try? AVAudioSession.sharedInstance().setActive(true)
        webView.load(URLRequest(url: url))
    }
    func reload() { webView.reload() }

    /// Actually end the stream: blank the page so Microsoft's session
    /// closes instead of idling off screen, and release audio.
    func endSession() {
        accountSessionTime()
        sessionStart = nil
        started = false
        showControls = true
        webView.load(URLRequest(url: URL(string: "about:blank")!))
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    /// Add elapsed cloud time since the last accounting point. Remote
    /// Play does not count against cloud hours.
    func accountSessionTime() {
        guard let start = sessionStart, sessionMode == .cloud else { return }
        let now = Date()
        let from = max(start, lastAccounted)
        let seconds = Int(now.timeIntervalSince(from))
        if seconds > 0 { AppModel.shared?.addPlaySeconds(seconds) }
        lastAccounted = now
    }

    func beginSession(mode: PlayMode) {
        sessionMode = mode
        sessionStart = Date()
        lastAccounted = Date()
        started = true
        showControls = true
    }
    func back() { webView.goBack() }
    func forward() { webView.goForward() }
    func stop() { webView.stopLoading() }

    func clearSignIn() async {
        endSession()
        let store = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: types)
        await store.removeData(ofTypes: types, for: records)
    }
}

struct WebViewRepresentable: UIViewRepresentable {
    @ObservedObject var controller: WebController

    func makeUIView(context: Context) -> WKWebView {
        controller.webView.navigationDelegate = context.coordinator
        controller.webView.uiDelegate = context.coordinator
        return controller.webView
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(controller: controller) }

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate {
        let controller: WebController
        init(controller: WebController) { self.controller = controller }

        @MainActor private func sync(_ webView: WKWebView) {
            controller.canGoBack = webView.canGoBack
            controller.canGoForward = webView.canGoForward
            controller.host = webView.url?.host ?? ""
        }

        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            Task { @MainActor in controller.isLoading = true; controller.loadError = nil; sync(webView) }
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            Task { @MainActor in controller.isLoading = false; sync(webView) }
        }
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                controller.isLoading = false
                if (error as NSError).code != NSURLErrorCancelled {
                    controller.loadError = error.localizedDescription
                }
                sync(webView)
            }
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            Task { @MainActor in
                controller.isLoading = false
                if (error as NSError).code != NSURLErrorCancelled {
                    controller.loadError = error.localizedDescription
                }
                sync(webView)
            }
        }
        // Microsoft sign-in sometimes opens a new window; keep it in this view
        // so cookies and the session stay in one place.
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if navigationAction.targetFrame == nil, let url = navigationAction.request.url {
                let host = url.host?.lowercased() ?? ""
                let microsoftHosts = ["xbox.com", "microsoft.com", "microsoftonline.com",
                                      "live.com", "windows.net", "xboxlive.com"]
                if microsoftHosts.contains(where: { host == $0 || host.hasSuffix("." + $0) }) {
                    webView.load(URLRequest(url: url))
                } else {
                    UIApplication.shared.open(url)
                }
            }
            return nil
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            // Renderer crashed (memory pressure is common with streams):
            // reload instead of leaving a blank white screen.
            webView.reload()
        }
        func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
            presentAlert(title: nil, message: message,
                         buttons: [("OK", .default, { completionHandler() })],
                         onFailure: { completionHandler() })
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            presentAlert(title: nil, message: message,
                         buttons: [("Cancel", .cancel, { completionHandler(false) }),
                                   ("OK", .default, { completionHandler(true) })],
                         onFailure: { completionHandler(false) })
        }
        func webView(_ webView: WKWebView, runJavaScriptTextInputPanelWithPrompt prompt: String,
                     defaultText: String?, initiatedByFrame frame: WKFrameInfo,
                     completionHandler: @escaping (String?) -> Void) {
            let alert = UIAlertController(title: nil, message: prompt, preferredStyle: .alert)
            alert.addTextField { $0.text = defaultText }
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(nil) })
            alert.addAction(UIAlertAction(title: "OK", style: .default) { _ in
                completionHandler(alert.textFields?.first?.text)
            })
            guard let top = topViewController(), !top.isBeingDismissed else {
                completionHandler(nil); return
            }
            top.present(alert, animated: true)
            if alert.presentingViewController == nil { completionHandler(nil) }
        }
        private func presentAlert(title: String?, message: String,
                                  buttons: [(String, UIAlertAction.Style, () -> Void)],
                                  onFailure: @escaping () -> Void) {
            guard let top = topViewController(), !top.isBeingDismissed else { onFailure(); return }
            let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
            for (label, style, action) in buttons {
                alert.addAction(UIAlertAction(title: label, style: style) { _ in action() })
            }
            top.present(alert, animated: true)
            // WebKit throws if the completion handler is never called.
            if alert.presentingViewController == nil { onFailure() }
        }
        private func topViewController() -> UIViewController? {
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
            var top = scene?.windows.first(where: { $0.isKeyWindow })?.rootViewController
            while let presented = top?.presentedViewController { top = presented }
            return top
        }
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = navigationAction.request.url,
               let scheme = url.scheme?.lowercased(),
               !["http", "https", "about", "blob", "data"].contains(scheme) {
                // Only hand off to other apps on a real tap in the main
                // frame, and never for our own scheme.
                let openable = ["tel", "mailto", "sms", "facetime", "xbox", "ms-xbox"]
                if navigationAction.navigationType == .linkActivated,
                   navigationAction.targetFrame?.isMainFrame == true,
                   openable.contains(scheme) {
                    UIApplication.shared.open(url)
                }
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}

struct PlayView: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var web = WebController.shared
    @ObservedObject private var controllers = ControllerManager.shared
    @AppStorage("keepAwake") private var keepAwake = true
    @AppStorage("autoLandscape") private var autoLandscape = true
    @State private var sessionSeconds = 0
    @State private var copied = false
    @State private var snapshot: UIImage?
    @State private var showSnapshot = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if web.started {
                WebViewRepresentable(controller: web)
                    .ignoresSafeArea(edges: .bottom)
            } else {
                startScreen
            }
            if web.started && web.showControls {
                VStack {
                    topBar
                    Spacer()
                    if let title = model.pendingGameTitle { pendingBanner(title) }
                    bottomBar
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .transition(.opacity)
            }
            if web.isLoading && web.started {
                VStack(spacing: 14) {
                    IconBadge(symbol: "cloud.fill", size: 64)
                    ProgressView().controlSize(.large).tint(.xboxBright)
                    Text(web.host.isEmpty ? "Connecting to Xbox" : "Loading \(web.host)")
                        .font(.callout.bold()).foregroundStyle(.white)
                    if controllers.primary != nil {
                        Text("Press any controller button so the player sees your pad.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(24)
                .glassCard(cornerRadius: 24)
            }
            if web.started && !web.showControls {
                VStack {
                    Button { withAnimation { web.showControls = true } } label: {
                        Image(systemName: "eye.fill")
                            .font(.title3)
                            .frame(width: 44, height: 44)
                            .glassCard(cornerRadius: 22)
                    }
                    .accessibilityLabel("Show controls")
                    Spacer()
                }
                .padding(.top, 8)
            }
            if let error = web.loadError, web.started {
                VStack(spacing: 12) {
                    Label("Could not load Xbox", systemImage: "wifi.exclamationmark")
                        .font(.headline)
                    Text(error).font(.callout).foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    HStack {
                        Button("Retry") { web.load(model.playMode.url) }
                            .buttonStyle(.borderedProminent).tint(.xboxGreen)
                        Button("Open in Safari") { UIApplication.shared.open(model.playMode.url) }
                            .buttonStyle(.bordered)
                    }
                }
                .padding(20)
                .glassCard(cornerRadius: 20)
                .padding(.horizontal, 24)
            }
        }
        .statusBarHidden(web.started && !web.showControls)
        .persistentSystemOverlays(web.started && !web.showControls ? .hidden : .automatic)
        .toolbar(web.started ? .hidden : .visible, for: .tabBar)
        .defersSystemGestures(on: web.started ? .all : [])
        .sheet(isPresented: $showSnapshot) {
            if let snapshot {
                VStack(spacing: 16) {
                    Image(uiImage: snapshot).resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    ShareLink(item: Image(uiImage: snapshot),
                              preview: SharePreview("Xbox Cloud Play screenshot", image: Image(uiImage: snapshot))) {
                        Label("Share or save screenshot", systemImage: "square.and.arrow.up")
                    }
                    .buttonStyle(.borderedProminent).tint(.xboxGreen)
                }
                .padding(20)
                .presentationDetents([.medium, .large])
            }
        }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = keepAwake
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            web.accountSessionTime()
        }
        .onChange(of: model.playMode) { _, _ in
            if web.started { web.load(model.playMode.url) }
        }
        .onReceive(timer) { _ in
            if let start = web.sessionStart {
                sessionSeconds = Int(Date().timeIntervalSince(start))
                if sessionSeconds % 60 == 0 { web.accountSessionTime() }
            }
        }
    }

    private var startScreen: some View {
        ScrollView {
            VStack(spacing: 18) {
                IconBadge(symbol: model.playMode.symbol, size: 76)
                Text(model.playMode.title).font(.largeTitle.bold())
                Text(model.playMode.blurb)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Picker("Mode", selection: $model.playMode) {
                    ForEach(PlayMode.allCases) { mode in
                        Label(mode.title, systemImage: mode.symbol).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                if let title = model.pendingGameTitle {
                    Label("You picked \(title). After sign-in, search for it in the cloud catalog.",
                          systemImage: "magnifyingglass")
                        .font(.callout)
                        .padding(12)
                        .glassCard(cornerRadius: 16)
                }
                if let pad = controllers.primary {
                    Label("\(pad.vendorName ?? "Controller") connected", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    Label("No controller connected. Touch games still work, or pair a pad in the Controller tab.",
                          systemImage: "gamecontroller")
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                preLaunchChecklist
                Button {
                    web.beginSession(mode: model.playMode)
                    sessionSeconds = 0
                    web.load(model.playMode.url)
                    if autoLandscape { rotateToLandscape() }
                } label: {
                    Label("Start \(model.playMode.title)", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.xboxGreen)
                Button {
                    UIApplication.shared.open(model.playMode.url)
                } label: {
                    Label("Open in Safari instead", systemImage: "safari")
                }
                Text("Sign-in happens on Microsoft's own pages inside this view. This app does not read or store your password. If a controller works here in the tester but not in the stream, use Open in Safari: Safari has the fullest gamepad support on iOS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(AppBackground())
    }

    private var preLaunchChecklist: some View {
        VStack(alignment: .leading, spacing: 8) {
            if ProcessInfo.processInfo.isLowPowerModeEnabled {
                Label("Low Power Mode is on. It can throttle the stream and Bluetooth.",
                      systemImage: "battery.25").font(.callout).foregroundStyle(.orange)
            }
            if AVAudioSession.sharedInstance().currentRoute.outputs.contains(where: {
                $0.portType == .bluetoothA2DP || $0.portType == .bluetoothHFP || $0.portType == .bluetoothLE
            }) {
                Label("Bluetooth audio adds lag. Wired or device speakers are tighter.",
                      systemImage: "airpods").font(.callout).foregroundStyle(.orange)
            }
            if controllers.primary != nil {
                Label("Controller connected. Press any button once the player loads so it is detected.",
                      systemImage: "gamecontroller.fill").font(.callout).foregroundStyle(.green)
            }
            Label(UserDefaults.standard.object(forKey: "betterXCloud") as? Bool ?? true
                    ? "Better xCloud enhancements on: 1080p and HQ options, touch controls for all games, stream stats in the player menu."
                    : "Better xCloud enhancements off. Turn them on in Settings for 1080p, touch-for-all-games and stream stats.",
                  systemImage: "wand.and.stars").font(.callout).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .glassCard(cornerRadius: 16)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Label(model.playMode.title, systemImage: model.playMode.symbol)
                .font(.subheadline.bold())
            if !web.host.isEmpty {
                Text(web.host).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer()
            Label(sessionLabel, systemImage: "timer")
                .font(.caption.monospacedDigit())
            Button { withAnimation { web.showControls = false } } label: {
                Image(systemName: "eye.slash")
            }
            .accessibilityLabel("Hide controls")
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .glassCard(cornerRadius: 18)
    }

    private var bottomBar: some View {
        HStack(spacing: 18) {
            Button { web.back() } label: { Image(systemName: "chevron.left") }
                .disabled(!web.canGoBack).accessibilityLabel("Back")
            Button { web.forward() } label: { Image(systemName: "chevron.right") }
                .disabled(!web.canGoForward).accessibilityLabel("Forward")
            Button { web.load(model.playMode.url) } label: { Image(systemName: "house") }
                .accessibilityLabel("Cloud home")
            Button { web.reload() } label: { Image(systemName: "arrow.clockwise") }
                .accessibilityLabel("Reload")
            Button { rotateToLandscape() } label: { Image(systemName: "rectangle.landscape.rotate") }
                .accessibilityLabel("Rotate to landscape")
            Spacer()
            if let pad = controllers.primary {
                Label(pad.vendorName ?? "Pad", systemImage: "gamecontroller.fill")
                    .font(.caption).lineLimit(1)
            }
            Button {
                web.webView.takeSnapshot(with: nil) { image, _ in
                    if let image { snapshot = image; showSnapshot = true }
                }
            } label: { Image(systemName: "camera") }
                .accessibilityLabel("Take screenshot")
            Button {
                if let url = web.webView.url { UIApplication.shared.open(url) }
            } label: { Image(systemName: "safari") }
                .accessibilityLabel("Open this page in Safari")
            Button(role: .destructive) {
                web.endSession()
                sessionSeconds = 0
            } label: { Image(systemName: "stop.circle.fill") }
                .accessibilityLabel("End session view")
        }
        .font(.title3)
        .padding(.horizontal, 16).padding(.vertical, 12)
        .glassCard(cornerRadius: 20)
    }

    private func pendingBanner(_ title: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
            Text("Search the catalog for \(title)")
                .font(.callout).lineLimit(2)
            Spacer()
            Button(copied ? "Copied" : "Copy title") {
                UIPasteboard.general.string = title
                copied = true
            }
            .buttonStyle(.bordered)
            Button { model.pendingGameTitle = nil; copied = false } label: {
                Image(systemName: "xmark.circle.fill")
            }
            .accessibilityLabel("Dismiss")
        }
        .padding(12)
        .glassCard(cornerRadius: 16)
    }

    private var sessionLabel: String {
        let h = sessionSeconds / 3600, m = (sessionSeconds % 3600) / 60, s = sessionSeconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%02d:%02d", m, s)
    }

    private func rotateToLandscape() {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene else { return }
        scene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscape)) { _ in }
    }
}
