import Foundation
import CallKit
import SafariServices
import UIKit

/// Talks to the Call Directory and Safari extensions: status + reload after blocklist changes.
enum ExtensionSync {
    static var base: String { Bundle.main.bundleIdentifier ?? "kz.scamguard.app" }
    static var callDirectoryID: String { base + ".CallDirectory" }
    static var safariID: String { base + ".SafariBlocker" }

    static func reloadAll() async {
        try? await CXCallDirectoryManager.sharedInstance.reloadExtension(withIdentifier: callDirectoryID)
        try? await SFContentBlockerManager.reloadContentBlocker(withIdentifier: safariID)
    }

    /// nil = unknown (status API failed).
    static func callDirectoryEnabled() async -> Bool? {
        #if targetEnvironment(simulator)
        return ProcessInfo.processInfo.environment["SG_DEMO"] != nil ? true : nil
        #endif
        guard let s = try? await CXCallDirectoryManager.sharedInstance.enabledStatusForExtension(withIdentifier: callDirectoryID)
        else { return nil }
        return s == .enabled
    }

    static func safariEnabled() async -> Bool? {
        // The simulator's SafariServices traps on this call (XPC misuse), so never ask there.
        #if targetEnvironment(simulator)
        return ProcessInfo.processInfo.environment["SG_DEMO"] != nil ? true : nil
        #endif
        guard let s = try? await SFContentBlockerManager.stateOfContentBlocker(withIdentifier: safariID) else { return nil }
        return s.isEnabled
    }

    @MainActor static func openAppSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    }

    @MainActor static func openCallSettings() {
        Task { try? await CXCallDirectoryManager.sharedInstance.openSettings() }
    }

    @MainActor static func openShortcuts() {
        if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
    }
}
