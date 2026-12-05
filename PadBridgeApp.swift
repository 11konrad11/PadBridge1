import SwiftUI
import GameController
import Network

@main
struct PadBridgeApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

private struct ControllerPacket: Codable {
    var buttons: [String] = []
    var lx: Float = 0, ly: Float = 0
    var rx: Float = 0, ry: Float = 0
    var lt: Float = 0, rt: Float = 0
}

@MainActor
final class BridgeModel: ObservableObject {
    @Published var pcIP = "192.168.1.100"
    @Published var status = "Wpisz IP komputera i połącz."
    @Published var controllerName = "Nie wykryto pada"
    @Published var isConnected = false

    private var connection: NWConnection?
    private var activeController: GCController?
    private let queue = DispatchQueue(label: "PadBridge.udp")
    private var packet = ControllerPacket()

    func start() {
        GCController.shouldMonitorBackgroundEvents = true
        NotificationCenter.default.addObserver(self, selector: #selector(controllerConnected(_:)), name: .GCControllerDidConnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(controllerDisconnected(_:)), name: .GCControllerDidDisconnect, object: nil)
        if let controller = GCController.controllers().first { configure(controller) }
        GCController.startWirelessControllerDiscovery {}
        status = "Szukam DualShocka 4…"
    }

    func connect() {
        let address = pcIP.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !address.isEmpty, let port = NWEndpoint.Port(rawValue: 26760) else {
            status = "Nieprawidłowy adres IP komputera."
            return
        }
        let host = NWEndpoint.Host(address)
        connection?.cancel()
        let conn = NWConnection(host: host, port: port, using: .udp)
        connection = conn
        conn.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                guard let self else { return }
                switch state {
                case .ready:
                    self.isConnected = true
                    self.status = "Połączono z PC. Zostaw aplikację otwartą."
                    self.sendCurrentState()
                case .failed(let error):
                    self.isConnected = false
                    self.status = "Błąd połączenia: \(error.localizedDescription)"
                case .cancelled:
                    self.isConnected = false
                default: break
                }
            }
        }
        conn.start(queue: queue)
    }

    @objc private func controllerConnected(_ note: Notification) {
        guard let controller = note.object as? GCController else { return }
        Task { @MainActor in configure(controller) }
    }

    @objc private func controllerDisconnected(_ note: Notification) {
        Task { @MainActor in
            activeController = nil
            controllerName = "Nie wykryto pada"
            packet = ControllerPacket()
            sendCurrentState()
            status = "Pad rozłączony."
        }
    }

    private func configure(_ controller: GCController) {
        activeController = controller
        controllerName = controller.vendorName ?? "Kontroler Bluetooth"
        guard let gamepad = controller.extendedGamepad else {
            status = "Wykryto kontroler, ale bez profilu extended gamepad."
            return
        }
        gamepad.valueChangedHandler = { [weak self] _, _ in
            guard let self else { return }
            Task { @MainActor in self.readState(gamepad) }
        }
        readState(gamepad)
        status = "Wykryto pada. Połącz z komputerem."
    }

    private func readState(_ g: GCExtendedGamepad) {
        var b: [String] = []
        if g.buttonA.isPressed { b.append("cross") }
        if g.buttonB.isPressed { b.append("circle") }
        if g.buttonX.isPressed { b.append("square") }
        if g.buttonY.isPressed { b.append("triangle") }
        if g.leftShoulder.isPressed { b.append("l1") }
        if g.rightShoulder.isPressed { b.append("r1") }
        if g.buttonMenu.isPressed { b.append("options") }
        if g.buttonOptions?.isPressed == true { b.append("share") }
        if g.leftThumbstickButton?.isPressed == true { b.append("l3") }
        if g.rightThumbstickButton?.isPressed == true { b.append("r3") }
        if g.dpad.up.isPressed { b.append("dpad_up") }
        if g.dpad.down.isPressed { b.append("dpad_down") }
        if g.dpad.left.isPressed { b.append("dpad_left") }
        if g.dpad.right.isPressed { b.append("dpad_right") }
        if let ds4 = activeController?.physicalInputProfile as? GCDualShockGamepad,
           ds4.touchpadButton?.isPressed == true { b.append("touchpad") }

        packet = ControllerPacket(
            buttons: b,
            lx: g.leftThumbstick.xAxis.value,
            ly: g.leftThumbstick.yAxis.value,
            rx: g.rightThumbstick.xAxis.value,
            ry: g.rightThumbstick.yAxis.value,
            lt: g.leftTrigger.value,
            rt: g.rightTrigger.value
        )
        sendCurrentState()
    }

    private func sendCurrentState() {
        guard let connection, isConnected,
              let data = try? JSONEncoder().encode(packet) else { return }
        connection.send(content: data, completion: .contentProcessed { _ in })
    }
}

struct ContentView: View {
    @StateObject private var model = BridgeModel()

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "gamecontroller.fill").font(.system(size: 54))
            Text("PadBridge").font(.largeTitle.bold())
            Text(model.controllerName).font(.headline)
            VStack(alignment: .leading, spacing: 6) {
                Text("Lokalny adres IPv4 komputera")
                    .font(.subheadline)
                TextField("np. 192.168.1.25", text: $model.pcIP)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.numbersAndPunctuation)
                    .textFieldStyle(.roundedBorder)
            }
            Button("Połącz z komputerem") { model.connect() }
                .buttonStyle(.borderedProminent)
                .disabled(model.isConnected)
            Text(model.status)
                .multilineTextAlignment(.center)
                .font(.callout)
            Text("Pad musi być sparowany w Ustawienia → Bluetooth. Trzymaj PadBridge na pierwszym planie podczas gry.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .onAppear { model.start() }
    }
}
