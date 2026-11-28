import Foundation

/// Locates SwiftPM resource bundles (`<Package>_<Target>.bundle`) reliably across
/// macOS `.app` bundles, frameworks, `swift run`, `swift test`, and Xcode test runners.
///
/// SwiftPM's synthesized `Bundle.module` accessor only checks `Bundle.main.bundleURL`
/// (the `.app` root rather than `Contents/Resources`) and a hardcoded build-machine
/// `.build` path when built with SwiftPM's native accessor, calling `fatalError` when
/// neither exists. That crashes shipped macOS `.app` bundles on any machine other than
/// the build host. Checking standard bundle locations directly avoids the crash and lets
/// callers handle missing resources gracefully.
public enum ResourceBundleLocator {
    /// Returns the `<bundleName>.bundle` located in the first matching search root, or `nil`.
    public static func bundle(
        named bundleName: String,
        anchor: AnyClass,
        mainBundle: Bundle = .main,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        additionalSearchDirectories: [URL] = []
    ) -> Bundle? {
        let fileName = bundleName.hasSuffix(".bundle") ? bundleName : "\(bundleName).bundle"
        let anchorBundle = Bundle(for: anchor)

        var candidateURLs: [URL] = []
        if let override = environment["PACKAGE_RESOURCE_BUNDLE_PATH"] ?? environment["PACKAGE_RESOURCE_BUNDLE_URL"],
           !override.isEmpty {
            let overrideURL = URL(fileURLWithPath: override, isDirectory: true)
            if overrideURL.pathExtension == "bundle" {
                candidateURLs.append(overrideURL)
            } else {
                candidateURLs.append(overrideURL.appending(path: fileName, directoryHint: .isDirectory))
            }
        }

        var searchDirectories: [URL] = []
        // Standard macOS `.app` bundle layout: `Harbor.app/Contents/Resources/<name>.bundle`.
        if let resourceURL = mainBundle.resourceURL {
            searchDirectories.append(resourceURL)
        }
        searchDirectories.append(mainBundle.bundleURL.appending(path: "Contents/Resources", directoryHint: .isDirectory))
        // Flat bundles and unbundled `swift run` executables.
        searchDirectories.append(mainBundle.bundleURL)
        if let executableDirectory = mainBundle.executableURL?.deletingLastPathComponent() {
            searchDirectories.append(executableDirectory)
        }
        // Frameworks, `.xctest` bundles, and SwiftPM `.build/<triple>/<config>/` directories
        // (including `Products/<Config>/PackageFrameworks/*.framework` under Swift Build).
        if let anchorResourceURL = anchorBundle.resourceURL {
            searchDirectories.append(anchorResourceURL)
        }
        searchDirectories.append(anchorBundle.bundleURL)
        let anchorParent = anchorBundle.bundleURL.deletingLastPathComponent()
        searchDirectories.append(anchorParent)
        searchDirectories.append(anchorParent.deletingLastPathComponent())
        searchDirectories.append(contentsOf: additionalSearchDirectories)

        for directory in searchDirectories {
            candidateURLs.append(directory.appending(path: fileName, directoryHint: .isDirectory))
        }

        var seen = Set<String>()
        for url in candidateURLs {
            let standardized = url.standardizedFileURL
            guard seen.insert(standardized.path).inserted else { continue }
            if let bundle = Bundle(url: standardized) {
                return bundle
            }
        }
        return nil
    }
}
