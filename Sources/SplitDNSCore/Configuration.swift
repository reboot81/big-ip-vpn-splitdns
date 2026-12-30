import Foundation

public struct Configuration: Decodable {
    public let storeKey: String
    public let expectedServers: [String]
    public let expectedDomains: [String]

    public init(storeKey: String, expectedServers: [String], expectedDomains: [String]) throws {
        self.storeKey = storeKey
        self.expectedServers = expectedServers
        self.expectedDomains = expectedDomains
        try validate()
    }

    public static func load(from url: URL) throws -> Configuration {
        let configuration = try PropertyListDecoder().decode(Configuration.self, from: Data(contentsOf: url))
        try configuration.validate()
        return configuration
    }

    public func validate() throws {
        let pattern = #"^State:/Network/Service/[^/]+/DNS$"#
        guard storeKey.range(of: pattern, options: .regularExpression) != nil,
              !expectedServers.isEmpty,
              !expectedDomains.isEmpty,
              expectedServers.allSatisfy({ !$0.isEmpty }),
              expectedDomains.allSatisfy({ !$0.isEmpty }),
              Set(expectedServers).count == expectedServers.count,
              Set(expectedDomains).count == expectedDomains.count else {
            throw ConfigurationError.invalid
        }
    }
}

public enum ConfigurationError: Error, LocalizedError {
    case invalid

    public var errorDescription: String? {
        "Configuration requires one service DNS key and nonempty, unique server and domain lists."
    }
}
