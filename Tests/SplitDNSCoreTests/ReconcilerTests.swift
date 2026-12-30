import Foundation
import XCTest
@testable import SplitDNSCore

final class ReconcilerTests: XCTestCase {
    private let configuration = try! Configuration(
        storeKey: "State:/Network/Service/ExampleVPN/DNS",
        expectedServers: ["192.0.2.10", "192.0.2.11"],
        expectedDomains: ["corp.example.test"]
    )

    private var entry: [String: Any] {
        [
            "ServerAddresses": ["192.0.2.10", "192.0.2.11"],
            "SupplementalMatchDomains": ["corp.example.test", "", "other.example.test", ""],
            "SearchDomains": ["preserve.example.test"]
        ]
    }

    func testRemovesOnlyEmptyDomainsAndPreservesOtherKeys() {
        guard case .updated(let result) = Reconciler.reconcile(entry, configuration: configuration) else {
            return XCTFail("Expected update")
        }
        XCTAssertEqual(result["SupplementalMatchDomains"] as? [String], ["corp.example.test", "other.example.test"])
        XCTAssertEqual(result["ServerAddresses"] as? [String], ["192.0.2.10", "192.0.2.11"])
        XCTAssertEqual(result["SearchDomains"] as? [String], ["preserve.example.test"])
        XCTAssertEqual(entry["SupplementalMatchDomains"] as? [String], ["corp.example.test", "", "other.example.test", ""])
    }

    func testNoWriteWhenAlreadyClean() {
        var clean = entry
        clean["SupplementalMatchDomains"] = ["corp.example.test"]
        guard case .unchanged = Reconciler.reconcile(clean, configuration: configuration) else {
            return XCTFail("Expected unchanged")
        }
    }

    func testMissingEntryIsNotCreated() {
        guard case .missing = Reconciler.reconcile(nil, configuration: configuration) else {
            return XCTFail("Expected missing")
        }
    }

    func testUnexpectedServersAndDomainsAreNotModified() {
        var wrongServers = entry
        wrongServers["ServerAddresses"] = ["203.0.113.1"]
        var wrongDomains = entry
        wrongDomains["SupplementalMatchDomains"] = ["", "other.example.test"]
        var wrongType = entry
        wrongType["SupplementalMatchDomains"] = ["corp.example.test", 2]
        for value in [wrongServers, wrongDomains, wrongType] {
            guard case .unexpected = Reconciler.reconcile(value, configuration: configuration) else {
                return XCTFail("Expected unexpected")
            }
        }
    }

    func testConfigurationRejectsUnsafeScope() {
        XCTAssertThrowsError(try Configuration(
            storeKey: "State:/Network/Global/DNS",
            expectedServers: ["192.0.2.10"],
            expectedDomains: ["corp.example.test"]
        ))
    }

    func testExpectedDomainMatchesExactlyIncludingWhitespace() throws {
        let spacedConfiguration = try Configuration(
            storeKey: "State:/Network/Service/ExampleVPN/DNS",
            expectedServers: ["192.0.2.10", "192.0.2.11"],
            expectedDomains: [" corp.example.test"]
        )
        var spacedEntry = entry
        spacedEntry["SupplementalMatchDomains"] = [" corp.example.test", ""]
        guard case .updated = Reconciler.reconcile(spacedEntry, configuration: spacedConfiguration) else {
            return XCTFail("Expected update for exact domain")
        }
        guard case .unexpected = Reconciler.reconcile(entry, configuration: spacedConfiguration) else {
            return XCTFail("Expected mismatch without whitespace")
        }
    }
}
