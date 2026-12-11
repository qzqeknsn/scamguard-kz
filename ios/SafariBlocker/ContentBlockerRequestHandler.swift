import Foundation
import ScamGuardCore

/// Safari content blocker: serves blockerList.json from the App Group
/// (built-in phishing patterns + domains from the user's blocklist).
final class ContentBlockerRequestHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let item = NSExtensionItem()
        if let provider = NSItemProvider(contentsOf: SharedStore.shared.contentBlockerURL) {
            item.attachments = [provider]
        }
        context.completeRequest(returningItems: [item], completionHandler: nil)
    }
}
