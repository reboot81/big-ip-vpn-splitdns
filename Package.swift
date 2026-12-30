// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "big-ip-vpn-splitdns",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "big-ip-vpn-splitdns", targets: ["SplitDNSDaemon"])
    ],
    targets: [
        .target(name: "SplitDNSCore"),
        .executableTarget(name: "SplitDNSDaemon", dependencies: ["SplitDNSCore"]),
        .testTarget(name: "SplitDNSCoreTests", dependencies: ["SplitDNSCore"])
    ]
)
