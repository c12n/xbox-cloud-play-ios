<p align="center">
  <img src="icon-1024.png" width="120" alt="Xbox Cloud Play app icon">
</p>

<h1 align="center">Xbox Cloud Play</h1>

<p align="center">Play <b>Xbox Cloud Gaming</b> and <b>Remote Play</b> on iPhone and iPad in a native SwiftUI Liquid Glass app | touch games catalog, full controller tester, and network stats built in.</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%2017%2B-107C10" alt="Platform: iOS and iPadOS 17+">
  <a href="https://github.com/c12n/xbox-cloud-play-ios/releases/latest"><img src="https://img.shields.io/github/v/release/c12n/xbox-cloud-play-ios?label=Latest%20release&color=107C10" alt="Latest release"></a>
  <a href="https://github.com/c12n/xbox-cloud-play-ios/releases"><img src="https://img.shields.io/github/downloads/c12n/xbox-cloud-play-ios/total?label=Downloads&color=107C10" alt="Downloads"></a>
  <img src="https://img.shields.io/github/license/c12n/xbox-cloud-play-ios?color=107C10" alt="License: MIT">
</p>

<p align="center">
  📥 <a href="https://github.com/c12n/xbox-cloud-play-ios/releases/latest"><b>Download v1.0.0</b></a> · 🐛 <a href="https://github.com/c12n/xbox-cloud-play-ios/issues"><b>Report an issue</b></a>
</p>

`v1.0.0` · First release. Unofficial companion that wraps Microsoft's official cloud player at xbox.com/play and Remote Play at xbox.com/remoteplay in a native app, because Microsoft offers no native cloud streaming app on iOS. Sign-in is Microsoft's own page inside the app; this app never sees your password.

---

## 🌟 Features

| **Cloud Gaming + Remote Play**<br>Stream from Microsoft's servers with Game Pass, or from your own Xbox at home. Persistent Microsoft sign-in, landscape play, keep-awake, session timer, and one-tap Open in Safari. | **No-controller games**<br>Curated catalog of games with Xbox touch controls, with search, genre filter, sort and favorites, plus controller-first favorites. |
| :--- | :--- |
| **Every controller**<br>Xbox, PlayStation DualShock 4 and DualSense, Nintendo Pro and Joy-Con, and MFi or Backbone-style pads are detected with brand, battery, a live button, stick, trigger and drift tester, rumble test, pairing guides and an Xbox button map. | **Network stats**<br>Connection type, download speed test, response time and jitter to Xbox, a stream-readiness verdict against Microsoft's 10 Mbps minimum and 20 Mbps recommendation, speed history chart, data-use estimator and a lag fix checklist. |
| **Better xCloud built in**<br>Bundled Better xCloud userscript by redphx (MIT, toggle in Settings): 1080p and HQ stream options, touch controls for all games, stream stats, screenshots, volume boost. True fullscreen, preloader, no pinch zoom, native JS dialogs. | **Ready check home**<br>Network, controller, battery and heat at a glance, cloud-hours estimate against your tier cap, Jump back in recents, touch picks and favorites. LB and RB switch tabs with a controller. | **Liquid Glass**<br>SwiftUI with Liquid Glass styling on iOS 26 and up, graceful material fallback on iOS 17 and up, iPad sidebar layout, dark and light appearance, SF Symbols throughout. |

---

## 🚀 Installation

### iOS and iPadOS

**Sideload**

1. Download `XboxCloudPlay-1.0.0.ipa` from the [latest release](https://github.com/c12n/xbox-cloud-play-ios/releases/latest).
2. Install it with Feather, AltStore, SideStore, Sideloadly, or your preferred sideloading tool.
3. Updates are new IPAs from the same releases page; installing one over the old keeps your favorites and settings.

> [!TIP]
> The IPA is unsigned, so your sideloading tool signs it with your own certificate as part of the install.

---

## 📖 How to Use

1. **Pair a controller (optional):** open the Controller tab and follow the guide for Xbox, PlayStation, Nintendo or MFi pads, then test every button and stick. Touch games need no pad.
2. **Check your network:** open the Network tab and run the speed test. Xbox lists 10 Mbps as the minimum and recommends 20 Mbps or more on phones and tablets, ideally on 5 GHz Wi-Fi.
3. **Play:** tap Cloud Gaming, sign in with the Microsoft account that holds your Game Pass plan or owned games, pick a game and play. Remote Play streams from your own console instead and needs Remote features enabled on it.
4. **No controller handy:** open Games, keep the No controller filter on, and pick a touch title.

> [!NOTE]
> **Controller in the stream.** The tester uses Apple's GameController framework, so it proves the pad works with iOS. The stream receives input through Microsoft's web player. If a pad tests fine here but does nothing in a game, use Open in Safari from the Play tab, since Safari has the fullest gamepad support on iOS.

---

## 🙏 Credits

Better xCloud by redphx (MIT) is bundled unmodified; feature inspiration from Better-xCloud-iOS by defa1lt and iGreenLight by andreencar. Full detail in [CREDITS.md](CREDITS.md).

---

## 🔒 Privacy

- Sign-in happens on Microsoft's own pages in the built-in web view. Passwords are never seen or stored by this app.
- Favorites, recents, settings and speed history stay on your device. No analytics and no tracking by this app. Two disclosed exceptions: the speed test downloads about 10 MB from Cloudflare, and the bundled Better xCloud script (on by default, toggle in Settings) contacts GitHub for its own update check, lists and translations.
- The speed test downloads about 10 MB from Cloudflare's public speed endpoint and measures response time to xbox.com.

---

## 🛠️ Building

Open `XboxCloudPlay.xcodeproj` in Xcode, pick your team for signing, and build. Bundle ID is `com.c12n.xboxcloudplay`, deployment target iOS 17, iPhone and iPad.

---

## 📄 License

MIT. Copyright (c) 2026 c12n Apps. See [LICENSE](LICENSE).

Unofficial companion app. Not affiliated with or endorsed by Microsoft. Xbox, Xbox Cloud Gaming and game titles are trademarks of Microsoft and their respective owners. Streaming requires an eligible Microsoft account, plan or owned game, and a supported region. Game availability and touch-control support change over time; the live catalog at xbox.com/play is the final word.
