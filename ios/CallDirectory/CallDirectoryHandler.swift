import CallKit
import ScamGuardCore

/// Blocks or labels phone numbers from the ScamGuard blocklist.
/// The app calls CXCallDirectoryManager.reloadExtension after every blocklist change.
final class CallDirectoryHandler: CXCallDirectoryProvider, CXCallDirectoryExtensionContextDelegate {

    override func beginRequest(with context: CXCallDirectoryExtensionContext) {
        context.delegate = self
        let store = SharedStore.shared
        let settings = store.settings
        let label = L10n.t(.callLabel, settings.language)

        // CallKit requires numbers in strictly ascending order, without duplicates.
        let numbers = Set(store.blocklist.filter { $0.kind == .phone }.compactMap { Int64($0.value) }).sorted()

        if context.isIncremental {
            context.removeAllBlockingEntries()
            context.removeAllIdentificationEntries()
        }
        for number in numbers {
            if settings.blockCalls {
                context.addBlockingEntry(withNextSequentialPhoneNumber: number)
            } else {
                context.addIdentificationEntry(withNextSequentialPhoneNumber: number, label: label)
            }
        }
        context.completeRequest()
    }

    func requestFailed(for extensionContext: CXCallDirectoryExtensionContext, withError error: Error) {
        // Nothing to clean up: the next reload rebuilds the whole list.
    }
}
