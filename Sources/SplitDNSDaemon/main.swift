import CoreFoundation
import Foundation
import os
import SplitDNSCore
import SystemConfiguration

private let logger = Logger(subsystem: "org.splitdns.bigip", category: "daemon")

private final class Daemon {
    let configuration: Configuration
    let dryRun: Bool
    private var store: SCDynamicStore?
    private var writeTimes: [Date] = []
    private var suspended = false

    init(configuration: Configuration, dryRun: Bool) {
        self.configuration = configuration
        self.dryRun = dryRun
    }

    func run(once: Bool) throws {
        var context = SCDynamicStoreContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil,
            release: nil,
            copyDescription: nil
        )
        guard let created = SCDynamicStoreCreate(nil, "big-ip-vpn-splitdns" as CFString, storeChanged, &context) else {
            throw DaemonError.storeUnavailable
        }
        store = created
        if once {
            reconcile()
            return
        }
        guard SCDynamicStoreSetNotificationKeys(created, [configuration.storeKey] as CFArray, nil),
              let source = SCDynamicStoreCreateRunLoopSource(nil, created, 0) else {
            throw DaemonError.subscriptionFailed
        }
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .defaultMode)
        reconcile()
        logger.info("Monitoring VPN DNS changes")
        CFRunLoopRun()
    }

    fileprivate func reconcile() {
        guard let store else { return }
        let raw = SCDynamicStoreCopyValue(store, configuration.storeKey as CFString)
        let value = raw as? [String: Any]
        if raw != nil && value == nil {
            logger.error("VPN DNS entry has an unexpected type; left unchanged")
            return
        }

        switch Reconciler.reconcile(value, configuration: configuration) {
        case .missing:
            writeTimes.removeAll()
            suspended = false
            logger.debug("VPN DNS entry absent")
        case .unexpected:
            logger.warning("VPN DNS entry differs from expected configuration; left unchanged")
        case .unchanged:
            logger.debug("VPN DNS entry already reconciled")
        case .updated(let updated):
            guard !suspended else { return }
            if dryRun {
                logger.info("Dry run: empty supplemental domains would be removed")
                return
            }
            let now = Date()
            writeTimes.removeAll { now.timeIntervalSince($0) > 60 }
            guard writeTimes.count < 3 else {
                suspended = true
                logger.error("Repeated conflicting VPN DNS writes; correction suspended until entry disappears")
                return
            }
            guard SCDynamicStoreSetValue(store, configuration.storeKey as CFString, updated as CFPropertyList) else {
                logger.error("Failed to update VPN DNS entry")
                return
            }
            writeTimes.append(now)
            logger.info("Removed empty supplemental match domains")
        }
    }
}

private enum DaemonError: Error, LocalizedError {
    case storeUnavailable
    case subscriptionFailed

    var errorDescription: String? {
        switch self {
        case .storeUnavailable: "Could not open SystemConfiguration dynamic store."
        case .subscriptionFailed: "Could not subscribe to VPN DNS changes."
        }
    }
}

private func storeChanged(_ store: SCDynamicStore, _ changedKeys: CFArray, _ info: UnsafeMutableRawPointer?) {
    guard let info else { return }
    Unmanaged<Daemon>.fromOpaque(info).takeUnretainedValue().reconcile()
}

private func main() throws {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard let configIndex = arguments.firstIndex(of: "--config"),
          arguments.indices.contains(configIndex + 1),
          arguments.count == (arguments.contains("--dry-run") ? 1 : 0)
            + (arguments.contains("--once") ? 1 : 0)
            + (arguments.contains("--check-config") ? 1 : 0) + 2 else {
        throw UsageError.invalidArguments
    }
    let configuration = try Configuration.load(from: URL(fileURLWithPath: arguments[configIndex + 1]))
    if arguments.contains("--check-config") {
        print("Configuration valid")
        return
    }
    try Daemon(configuration: configuration, dryRun: arguments.contains("--dry-run"))
        .run(once: arguments.contains("--once"))
}

private enum UsageError: Error, LocalizedError {
    case invalidArguments

    var errorDescription: String? {
        "Usage: big-ip-vpn-splitdns --config FILE [--dry-run] [--once] [--check-config]"
    }
}

do {
    try main()
} catch {
    logger.error("\(error.localizedDescription, privacy: .public)")
    fputs("\(error.localizedDescription)\n", stderr)
    exit(EXIT_FAILURE)
}
