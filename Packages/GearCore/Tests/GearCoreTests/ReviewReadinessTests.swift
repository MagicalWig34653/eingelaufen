import Foundation
import Testing

/// M9.6: the statements in `docs/REVIEW.md` checked against the sources of app and widget extension.
/// Reads the repository this file lives in; no build and no simulator needed.
@Suite struct ReviewReadinessTests {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // GearCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // GearCore
        .deletingLastPathComponent()  // Packages
        .deletingLastPathComponent()

    private static func text(_ path: String) throws -> String {
        try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    private static func swiftSources(_ directories: [String]) throws -> [(path: String, code: String)] {
        try directories.flatMap { directory in
            let files = try #require(FileManager.default.enumerator(atPath: root.appendingPathComponent(directory).path))
            return try files.compactMap { $0 as? String }.filter { $0.hasSuffix(".swift") }.map {
                (path: "\(directory)/\($0)", code: try text("\(directory)/\($0)"))
            }
        }
    }

    /// Code that ships in each bundle (debug-only files included: they need no network either).
    private static let bundles = [
        "App/Resources/PrivacyInfo.xcprivacy": ["App", "Shared", "Packages/GearCore/Sources"],
        "Widgets/PrivacyInfo.xcprivacy": ["Widgets", "Shared", "Packages/GearCore/Sources"],
    ]

    private static func hits(_ pattern: String, in directories: [String]) throws -> [String] {
        let regex = try NSRegularExpression(pattern: pattern)
        return try swiftSources(directories).flatMap { file in
            file.code.components(separatedBy: "\n").enumerated().compactMap { index, line in
                // Comment lines name APIs the app avoids; only code counts.
                line.trimmingCharacters(in: .whitespaces).hasPrefix("//")
                    || regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) == nil
                    ? nil : "\(file.path):\(index + 1)"
            }
        }
    }

    @Test("M9.6 no network API in the sources of app, widgets and core")
    func noNetworkAPI() throws {
        let network = #"URLSession|URLRequest|NSURLConnection|^\s*import (Network|CFNetwork|WebKit|SafariServices|CloudKit|MultipeerConnectivity|MapKit|StoreKit)\b|\bNW(Connection|Listener|PathMonitor|Browser)\b|CFSocket|CFStream|getaddrinfo|WKWebView|SFSafariViewController|AsyncImage|NSUbiquitous|https?://"#
        #expect(try Self.hits(network, in: ["App", "Widgets", "Shared", "Packages/GearCore/Sources"]) == [])
    }

    @Test("M9.6 only HealthKit entitlements, no third-party package")
    func noNetworkEntitlementOrPackage() throws {
        let data = try Data(contentsOf: Self.root.appendingPathComponent("App/Eingelaufen.entitlements"))
        let entitlements = try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        #expect(entitlements.keys.sorted() == ["com.apple.developer.healthkit", "com.apple.developer.healthkit.background-delivery"])
        let project = try Self.text("project.yml")
        #expect(!project.contains("url:"), "remote Swift package")
        for key in ["NSAppTransportSecurity", "NSLocalNetworkUsageDescription", "NSBonjourServices", "UIBackgroundModes",
                    "aps-environment", "icloud", "application-groups"] {
            #expect(!project.contains(key), "\(key) in project.yml")
        }
    }

    @Test("M9.6 privacy manifests declare exactly the required-reason APIs in use, nothing collected, no tracking")
    func privacyManifestsMatchCode() throws {
        let categories = [
            "NSPrivacyAccessedAPICategoryUserDefaults": #"UserDefaults|@AppStorage|@SceneStorage"#,
            "NSPrivacyAccessedAPICategoryFileTimestamp": #"creationDate(Key)?\b|modificationDate\b|contentModificationDateKey|attributesOfItem|getattrlist|\b[fl]?stat\("#,
            "NSPrivacyAccessedAPICategorySystemBootTime": #"systemUptime|mach_absolute_time"#,
            "NSPrivacyAccessedAPICategoryDiskSpace": #"volume(Available|Total)Capacity|systemFreeSize|systemSize\b|statv?fs"#,
            "NSPrivacyAccessedAPICategoryActiveKeyboards": #"activeInputModes"#,
        ]
        for (manifest, directories) in Self.bundles {
            let data = try Data(contentsOf: Self.root.appendingPathComponent(manifest))
            let plist = try #require(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
            #expect(plist["NSPrivacyTracking"] as? Bool == false, "\(manifest)")
            #expect((plist["NSPrivacyTrackingDomains"] as? [Any])?.isEmpty == true, "\(manifest)")
            #expect((plist["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true, "\(manifest)")
            let declared = (plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? [])
                .compactMap { $0["NSPrivacyAccessedAPIType"] as? String }
            let used = try categories.filter { try !Self.hits($0.value, in: directories).isEmpty }.map(\.key)
            #expect(declared.sorted() == used.sorted(), "\(manifest)")
        }
    }

    @Test("M9.6 review notes quote the HealthKit purpose strings of the build; HealthKit is read only")
    func reviewNotesMatchHealthKit() throws {
        let project = try Self.text("project.yml")
        let review = try Self.text("docs/REVIEW.md")
        for key in ["NSHealthShareUsageDescription", "NSHealthUpdateUsageDescription"] {
            let line = try #require(project.components(separatedBy: "\n").first { $0.contains("INFOPLIST_KEY_\(key):") })
            let purpose = line.split(separator: "\"")[1]  // the app target comes first
            #expect(review.contains(purpose), "\(key) differs from docs/REVIEW.md")
        }
        let requests = try Self.swiftSources(["App"]).flatMap { $0.code.components(separatedBy: "\n") }
            .filter { $0.contains("toShare:") }
        #expect(!requests.isEmpty && requests.allSatisfy { $0.contains("toShare: []") })
    }
}
