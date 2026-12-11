import IdentityLookup
import ScamGuardCore

/// SMS / MMS filter for messages from UNKNOWN senders (iOS only calls filter
/// extensions for senders that are not in Contacts and you never replied to).
///
/// Runs fully offline: no ILMessageFilterExtensionNetworkURL is configured, so
/// message text never leaves the phone. By Apple's rules this extension can read
/// the App Group (settings, blocklist) but cannot write anything.
final class MessageFilterExtension: ILMessageFilterExtension {}

extension MessageFilterExtension: ILMessageFilterQueryHandling {

    func handle(_ queryRequest: ILMessageFilterQueryRequest,
                context: ILMessageFilterExtensionContext,
                completion: @escaping (ILMessageFilterQueryResponse) -> Void) {
        let response = ILMessageFilterQueryResponse()
        response.action = classify(body: queryRequest.messageBody ?? "", sender: queryRequest.sender)
        completion(response)
    }

    private func classify(body: String, sender: String?) -> ILMessageFilterAction {
        guard !body.isEmpty else { return .none }
        let settings = SharedStore.shared.settings
        let verdict = Analyzer.configured().analyze(body, sender: sender)

        switch verdict.level {
        case .scam:
            return .junk
        case .suspicious where settings.filterSuspicious:
            return .junk
        default:
            // Legitimate: help iOS sort it into Transactions / Promotions.
            let rules = Set(verdict.hits.map(\.rule))
            let lower = body.lowercased()
            if rules.contains(.bank) || rules.contains(.courier) || lower.contains("₸") || lower.contains(" тг")
                || lower.contains("kzt") || lower.contains("код") || lower.contains("code") {
                return .transaction
            }
            if lower.contains("скидк") || lower.contains("акци") || lower.contains("жеңілдік") || lower.contains("sale") {
                return .promotion
            }
            return .none
        }
    }
}
