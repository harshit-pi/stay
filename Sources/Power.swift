import Foundation
import IOKit
import IOKit.ps
import IOKit.pwr_mgt

/// The Mac's lid and sleep controls. None of this needs an admin password.
final class Power {
    private let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
    private var conn: io_connect_t = 0
    private var assertion: IOPMAssertionID = 0
    private var notifyPort: IONotificationPortRef?
    private var notifier: io_object_t = 0
    var onLidChange: (() -> Void)?

    init() {
        IOServiceOpen(root, mach_task_self_, 0, &conn)
        notifyPort = IONotificationPortCreate(kIOMainPortDefault)
        IONotificationPortSetDispatchQueue(notifyPort, .main)
        // Any power message is a cue to re-read the lid.
        let callback: IOServiceInterestCallback = { refcon, _, _, _ in
            Unmanaged<Power>.fromOpaque(refcon!).takeUnretainedValue().onLidChange?()
        }
        IOServiceAddInterestNotification(
            notifyPort, root, kIOGeneralInterest, callback,
            Unmanaged.passUnretained(self).toOpaque(), &notifier)
    }

    /// Selector 12 is kPMSetClamshellSleepState, the call powerd itself makes.
    @discardableResult
    func setLidSleepDisabled(_ disabled: Bool) -> Bool {
        var input: [UInt64] = [disabled ? 1 : 0]
        return IOConnectCallScalarMethod(conn, 12, &input, 1, nil, nil) == KERN_SUCCESS
    }

    /// Stops idle sleep, which would otherwise end a run on battery under a closed lid.
    func holdAwake(_ hold: Bool) {
        if hold, assertion == 0 {
            IOPMAssertionCreateWithName(
                kIOPMAssertPreventUserIdleSystemSleep as CFString,
                IOPMAssertionLevel(kIOPMAssertionLevelOn),
                "Stay: awake with the lid closed" as CFString, &assertion)
        } else if !hold, assertion != 0 {
            IOPMAssertionRelease(assertion)
            assertion = 0
        }
    }

    var lidClosed: Bool {
        let value = IORegistryEntryCreateCFProperty(
            root, "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
        return (value as? Bool) ?? false
    }

    /// Battery percent, or nil when plugged in or there is no battery.
    var batteryPercentOnBattery: Int? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return nil }
        let providing = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?
        guard providing == kIOPMBatteryPowerKey,
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let now = d[kIOPSCurrentCapacityKey] as? Int,
                  let max = d[kIOPSMaxCapacityKey] as? Int, max > 0
            else { continue }
            return now * 100 / max
        }
        return nil
    }

    static func pmset(_ argument: String) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        task.arguments = [argument]
        try? task.run()
    }
}
