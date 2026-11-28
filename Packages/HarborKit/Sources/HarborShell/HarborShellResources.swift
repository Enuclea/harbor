import Foundation
import HarborCore

/// Safe lookup for `HarborKit_HarborShell.bundle` across macOS `.app` bundles
/// (`Contents/Resources`), `swift test`, and Xcode without using SwiftPM's trapping `Bundle.module`.
enum HarborShellResources {
    private final class BundleToken {}

    static let bundleName = "HarborKit_HarborShell"

    static func bundle(
        mainBundle: Bundle = .main,
        additionalSearchDirectories: [URL] = []
    ) -> Bundle? {
        ResourceBundleLocator.bundle(
            named: bundleName,
            anchor: BundleToken.self,
            mainBundle: mainBundle,
            additionalSearchDirectories: additionalSearchDirectories
        )
    }

    static func integrationDirectory(
        mainBundle: Bundle = .main,
        additionalSearchDirectories: [URL] = []
    ) -> URL? {
        bundle(mainBundle: mainBundle, additionalSearchDirectories: additionalSearchDirectories)?
            .url(forResource: "integration", withExtension: nil)
    }
}
