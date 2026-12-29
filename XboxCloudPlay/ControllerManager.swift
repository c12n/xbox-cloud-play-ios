import Foundation
import GameController
import UIKit
import CoreHaptics

enum ControllerBrand: String {
    case xbox = "Xbox"
    case playStation = "PlayStation"
    case nintendo = "Nintendo"
    case mfi = "MFi / Backbone style"
    case generic = "Bluetooth controller"

    var symbol: String {
        switch self {
        case .xbox: return "xbox.logo"
        case .playStation: return "playstation.logo"
        case .nintendo: return "gamecontroller.fill"
        case .mfi: return "iphone.gen3"
        case .generic: return "gamecontroller"
        }
    }

    var pairingSteps: [String] {
        switch self {
        case .xbox:
            return ["Turn the controller on with the Xbox button.",
                    "Hold the Pair button on top until the Xbox button flashes fast.",
                    "On iPhone or iPad open Settings, then Bluetooth.",
                    "Tap the controller under Other Devices.",
                    "Come back here and press any button to test it."]
        case .playStation:
            return ["Turn the controller off first.",
                    "Hold Share (or Create on DualSense) and the PS button together until the light bar flashes.",
                    "On iPhone or iPad open Settings, then Bluetooth.",
                    "Tap Wireless Controller or DualSense under Other Devices.",
                    "Come back here and press any button to test it."]
        case .nintendo:
            return ["On a Pro Controller, hold the small Sync button on top until the lights run.",
                    "For Joy-Con, hold the Sync button on the rail of each Joy-Con.",
                    "On iPhone or iPad open Settings, then Bluetooth.",
                    "Tap the Pro Controller or Joy-Con under Other Devices.",
                    "Come back here and press any button to test it. Joy-Con pair as one or two pads depending on iOS version."]
        case .mfi:
            return ["Clip your iPhone in, or connect by USB-C or Lightning.",
                    "Backbone, Razer Kishi and GameSir pads are detected automatically.",
                    "Press any button to test it here."]
        case .generic:
            return ["Put the controller in Bluetooth pairing mode (check its manual).",
                    "On iPhone or iPad open Settings, then Bluetooth.",
                    "Tap it under Other Devices, then test it here."]
        }
    }
}

struct PadState: Equatable {
    var buttons: [String: Bool] = [:]
    var leftStick = CGPoint.zero
    var rightStick = CGPoint.zero
    var leftTrigger: Float = 0
    var rightTrigger: Float = 0
}

@MainActor
final class ControllerManager: ObservableObject {
    static let shared = ControllerManager()

    @Published var controllers: [GCController] = []
    @Published var state = PadState()
    @Published var lastButton: String?

    private var observers: [NSObjectProtocol] = []
    private var hapticEngine: CHHapticEngine?

    private init() {
        refresh()
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: .GCControllerDidConnect, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        })
        observers.append(center.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        })
        GCController.startWirelessControllerDiscovery {}
    }

    var primary: GCController? { controllers.first }

    func refresh() {
        controllers = GCController.controllers()
        if testerActive { for controller in controllers { attach(controller) } }
        if controllers.isEmpty { state = PadState(); lastButton = nil }
    }

    /// Tester handlers republish at input rate, so they only run while
    /// the Controller tab is on screen, never during gameplay.
    private var testerActive = false
    func setTesterActive(_ active: Bool) {
        testerActive = active
        for controller in controllers {
            if active { attach(controller) }
            else { controller.extendedGamepad?.valueChangedHandler = nil }
        }
        if !active { state = PadState() }
    }

    static func brand(of controller: GCController) -> ControllerBrand {
        switch controller.productCategory {
        case GCProductCategoryXboxOne: return .xbox
        case GCProductCategoryDualSense, GCProductCategoryDualShock4: return .playStation
        // Nintendo pads report the HID category; the name check below catches them.
        case GCProductCategoryMFi: return .mfi
        default: break
        }
        let name = ((controller.vendorName ?? "") + " " + controller.productCategory).lowercased()
        if name.contains("backbone") || name.contains("kishi") || name.contains("gamesir") { return .mfi }
        if name.contains("xbox") || name.contains("microsoft") { return .xbox }
        if name.contains("dualsense") || name.contains("dualshock") || name.contains("sony") { return .playStation }
        if name.contains("pro controller") || name.contains("joy-con") || name.contains("nintendo") { return .nintendo }
        return .generic
    }

    private func attach(_ controller: GCController) {
        guard let pad = controller.extendedGamepad else { return }
        pad.valueChangedHandler = { [weak self] pad, element in
            Task { @MainActor in self?.update(pad: pad, element: element) }
        }
    }

    private func update(pad: GCExtendedGamepad, element: GCControllerElement) {
        guard pad.controller === primary else { return }
        var next = PadState()
        next.buttons = [
            "A": pad.buttonA.isPressed, "B": pad.buttonB.isPressed,
            "X": pad.buttonX.isPressed, "Y": pad.buttonY.isPressed,
            "LB": pad.leftShoulder.isPressed, "RB": pad.rightShoulder.isPressed,
            "LT": pad.leftTrigger.isPressed, "RT": pad.rightTrigger.isPressed,
            "Menu": pad.buttonMenu.isPressed,
            "View": pad.buttonOptions?.isPressed ?? false,
            "LS": pad.leftThumbstickButton?.isPressed ?? false,
            "RS": pad.rightThumbstickButton?.isPressed ?? false,
            "Up": pad.dpad.up.isPressed, "Down": pad.dpad.down.isPressed,
            "Left": pad.dpad.left.isPressed, "Right": pad.dpad.right.isPressed,
        ]
        next.leftStick = CGPoint(x: CGFloat(pad.leftThumbstick.xAxis.value),
                                 y: CGFloat(pad.leftThumbstick.yAxis.value))
        next.rightStick = CGPoint(x: CGFloat(pad.rightThumbstick.xAxis.value),
                                  y: CGFloat(pad.rightThumbstick.yAxis.value))
        next.leftTrigger = pad.leftTrigger.value
        next.rightTrigger = pad.rightTrigger.value
        if let pressed = next.buttons.first(where: { $0.value && state.buttons[$0.key] != true }) {
            lastButton = pressed.key
        }
        state = next
        _ = element
    }

    func rumbleTest() {
        guard let controller = primary,
              let haptics = controller.haptics,
              let engine = haptics.createEngine(withLocality: .default) else { return }
        hapticEngine = engine // retained, or playback stops on release
        try? engine.start()
        let pattern = try? CHHapticPattern(events: [
            CHHapticEvent(eventType: .hapticContinuous,
                          parameters: [CHHapticEventParameter(parameterID: .hapticIntensity, value: 0.8),
                                       CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)],
                          relativeTime: 0, duration: 0.6)
        ], parameters: [])
        if let pattern, let player = try? engine.makePlayer(with: pattern) {
            try? player.start(atTime: 0)
        }
    }
}

