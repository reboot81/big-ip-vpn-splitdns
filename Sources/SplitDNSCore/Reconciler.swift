import Foundation

public enum Reconciliation {
    case missing
    case unexpected
    case unchanged
    case updated([String: Any])
}

public enum Reconciler {
    public static func reconcile(_ value: [String: Any]?, configuration: Configuration) -> Reconciliation {
        guard let value else { return .missing }
        guard let servers = value["ServerAddresses"] as? [String],
              servers == configuration.expectedServers,
              let domains = value["SupplementalMatchDomains"] as? [String],
              configuration.expectedDomains.allSatisfy({ domains.contains($0) }) else {
            return .unexpected
        }

        let filtered = domains.filter { !$0.isEmpty }
        guard filtered.count != domains.count else { return .unchanged }

        var updated = value
        updated["SupplementalMatchDomains"] = filtered
        return .updated(updated)
    }
}
