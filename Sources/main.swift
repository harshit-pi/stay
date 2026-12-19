import AppKit
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let power = Power()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let defaults = UserDefaults.standard
    private let batteryFloor = 15

    private var isOn = false
    private var offAt: Date?
    private var offReason: String?
    private var tick: Timer?

    // What happened the last time the lid closed while on.
    private var lidWasClosed = false
    private var lidClosedAt: Date?
    private var sleptAt: Date?
    private var lastLidResult: String?

    private var stopBelowFloor: Bool {
        get { defaults.object(forKey: "stopBelowFloor") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "stopBelowFloor") }
    }
    private var hours: Int {
        get { defaults.integer(forKey: "turnOffAfterHours") }
        set { defaults.set(newValue, forKey: "turnOffAfterHours") }
    }

    func applicationDidFinishLaunching(_ note: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu

        // Always starts off, which also clears a switch left on by a crash.
        power.setLidSleepDisabled(false)
        power.onLidChange = { [weak self] in self?.lidChanged() }

        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { [weak self] _ in
            // While on, only a failed switch lets a closed lid sleep the Mac.
            guard let self, self.isOn, self.power.lidClosed else { return }
            self.sleptAt = Date()
            self.lastLidResult = "Last lid close: the Mac slept"
        }
        NotificationCenter.default.addObserver(
            forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.check() }

        for sig in [SIGTERM, SIGINT] {
            signal(sig, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: sig, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            signalSources.append(source)
        }

        render()
        if defaults.bool(forKey: "startOn") { setOn(true) }
    }
    private var signalSources: [DispatchSourceSignal] = []

    func applicationWillTerminate(_ note: Notification) {
        power.holdAwake(false)
        power.setLidSleepDisabled(false)
    }

    // MARK: On and off

    private func setOn(_ on: Bool, reason: String? = nil) {
        isOn = on
        offReason = on ? nil : reason
        offAt = on && hours > 0 ? Date().addingTimeInterval(Double(hours) * 3600) : nil
        power.setLidSleepDisabled(on)
        power.holdAwake(on)
        tick?.invalidate()
        tick = on ? Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.check() } : nil
        tick?.tolerance = 2
        render()
        if on {
            check()
        } else if reason != nil, power.lidClosed {
            // Stopped by a limit under a closed lid: sleep now.
            Power.pmset("sleepnow")
        }
    }

    /// Runs every 10 s while on: keeps the switch set and applies the limits.
    private func check() {
        guard isOn else { return }
        if let offAt, Date() >= offAt {
            return setOn(false, reason: "Turned off after \(hours) \(hours == 1 ? "hour" : "hours")")
        }
        if stopBelowFloor, let percent = power.batteryPercentOnBattery, percent <= batteryFloor {
            return setOn(false, reason: "Turned off at \(percent)% battery")
        }
        if ProcessInfo.processInfo.thermalState == .critical, power.lidClosed {
            return setOn(false, reason: "Turned off: the Mac got too hot")
        }
        power.setLidSleepDisabled(true)
        lidChanged()
    }

    private func lidChanged() {
        let closed = power.lidClosed
        guard closed != lidWasClosed else { return }
        lidWasClosed = closed
        guard isOn else { return }
        if closed {
            lidClosedAt = Date()
            Power.pmset("displaysleepnow")
        } else if let closedAt = lidClosedAt {
            let length = DateComponentsFormatter()
            length.unitsStyle = .short
            length.allowedUnits = [.hour, .minute, .second]
            length.maximumUnitCount = 2
            let time = length.string(from: Date().timeIntervalSince(closedAt)) ?? ""
            let slept = sleptAt.map { $0 >= closedAt.addingTimeInterval(-10) } ?? false
            lastLidResult = slept ? "Last lid close: the Mac slept" : "Last lid close: awake for \(time)"
            lidClosedAt = nil
        }
    }

    // MARK: Menu

    private func render() {
        let name = isOn ? "cup.and.saucer.fill" : "cup.and.saucer"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: isOn ? "Stay is on" : "Stay is off")
        image?.isTemplate = true
        item.button?.image = image
        item.button?.appearsDisabled = !isOn
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let toggle = NSMenuItem(title: "Keep Awake with Lid Closed", action: #selector(toggle), keyEquivalent: "")
        toggle.target = self
        toggle.state = isOn ? .on : .off
        menu.addItem(toggle)

        var notes: [String] = []
        if isOn, let offAt {
            notes.append("Until \(offAt.formatted(date: .omitted, time: .shortened))")
        }
        if let offReason { notes.append(offReason) }
        if let lastLidResult { notes.append(lastLidResult) }
        for note in notes {
            let line = NSMenuItem(title: note, action: nil, keyEquivalent: "")
            line.isEnabled = false
            menu.addItem(line)
        }

        menu.addItem(.separator())

        let after = NSMenuItem(title: "Turn Off After", action: nil, keyEquivalent: "")
        let choices = NSMenu()
        for h in [0, 1, 2, 4, 8] {
            let title = h == 0 ? "Never" : "\(h) \(h == 1 ? "Hour" : "Hours")"
            let choice = NSMenuItem(title: title, action: #selector(pickHours(_:)), keyEquivalent: "")
            choice.target = self
            choice.tag = h
            choice.state = hours == h ? .on : .off
            choices.addItem(choice)
        }
        after.submenu = choices
        menu.addItem(after)

        let floor = NSMenuItem(title: "Turn Off Below \(batteryFloor)% Battery", action: #selector(toggleFloor), keyEquivalent: "")
        floor.target = self
        floor.state = stopBelowFloor ? .on : .off
        menu.addItem(floor)

        let login = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Stay", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func toggle() { setOn(!isOn) }

    @objc private func pickHours(_ sender: NSMenuItem) {
        hours = sender.tag
        if isOn { setOn(true) }
    }

    @objc private func toggleFloor() {
        stopBelowFloor.toggle()
        check()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        if service.status == .enabled { try? service.unregister() } else { try? service.register() }
    }
}

let id = Bundle.main.bundleIdentifier ?? ""
if !id.isEmpty, NSRunningApplication.runningApplications(withBundleIdentifier: id).count > 1 { exit(0) }

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
