import Foundation
import HarborCore
import Testing

private final class LocatorTestAnchor {}

@Suite("ResourceBundleLocator")
struct ResourceBundleLocatorTests {
    @Test func findsBundleInsideMacOSAppContentsResources() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "harbor-bundle-test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }

        let appURL = root.appending(path: "MockHarbor.app", directoryHint: .isDirectory)
        let contentsURL = appURL.appending(path: "Contents", directoryHint: .isDirectory)
        let resourcesURL = contentsURL.appending(path: "Resources", directoryHint: .isDirectory)
        let targetBundleURL = resourcesURL.appending(path: "TestPkg_TestTarget.bundle", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: targetBundleURL, withIntermediateDirectories: true)
        try Data("marker".utf8).write(to: targetBundleURL.appending(path: "hello.txt"))

        let plist = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0"><dict>
                <key>CFBundleIdentifier</key><string>dev.harbor.mock</string>
                <key>CFBundleName</key><string>MockHarbor</string>
                <key>CFBundlePackageType</key><string>APPL</string>
            </dict></plist>
            """
        try Data(plist.utf8).write(to: contentsURL.appending(path: "Info.plist"))

        let mockAppBundle = try #require(Bundle(url: appURL))
        #expect(mockAppBundle.resourceURL?.standardizedFileURL == resourcesURL.standardizedFileURL)
        #expect(!FileManager.default.fileExists(atPath: appURL.appending(path: "TestPkg_TestTarget.bundle").path))

        let found = ResourceBundleLocator.bundle(
            named: "TestPkg_TestTarget",
            anchor: LocatorTestAnchor.self,
            mainBundle: mockAppBundle,
            environment: [:]
        )
        let resolved = try #require(found)
        #expect(resolved.bundleURL.standardizedFileURL == targetBundleURL.standardizedFileURL)
        #expect(resolved.url(forResource: "hello", withExtension: "txt") != nil)
    }

    @Test func returnsNilWithoutTrappingWhenBundleIsMissing() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "harbor-bundle-missing-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let mockBundle = try #require(Bundle(url: root))
        let found = ResourceBundleLocator.bundle(
            named: "NonExistent_\(UUID().uuidString)",
            anchor: LocatorTestAnchor.self,
            mainBundle: mockBundle,
            environment: [:]
        )
        #expect(found == nil)
    }

    @Test func honorsPackageResourceBundlePathOverride() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "harbor-bundle-override-\(UUID().uuidString)")
        let overrideDir = root.appending(path: "override", directoryHint: .isDirectory)
        let targetBundleURL = overrideDir.appending(path: "OverridePkg_Target.bundle", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: targetBundleURL, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let emptyDir = root.appending(path: "empty", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: emptyDir, withIntermediateDirectories: true)
        let mockBundle = try #require(Bundle(url: emptyDir))

        let found = ResourceBundleLocator.bundle(
            named: "OverridePkg_Target",
            anchor: LocatorTestAnchor.self,
            mainBundle: mockBundle,
            environment: ["PACKAGE_RESOURCE_BUNDLE_PATH": overrideDir.path]
        )
        #expect(found?.bundleURL.standardizedFileURL == targetBundleURL.standardizedFileURL)
    }
}
