import SwiftUI
import UIKit
import ScamGuardCore

enum Theme {
    /// Brand colours (from branding/avatar: sky blue + gold).
    static let brand = Color(red: 0.05, green: 0.56, blue: 0.71)
    static let brandDark = Color(red: 0.03, green: 0.36, blue: 0.52)
    static let gold = Color(red: 0.96, green: 0.73, blue: 0.18)

    static func color(_ level: RiskLevel) -> Color {
        switch level {
        case .scam: .red
        case .suspicious: .orange
        case .safe: .green
        }
    }

    static func symbol(_ level: RiskLevel) -> String {
        switch level {
        case .scam: "xmark.shield.fill"
        case .suspicious: "exclamationmark.shield.fill"
        case .safe: "checkmark.shield.fill"
        }
    }

    static func symbol(_ rule: RuleID) -> String {
        switch rule {
        case .link, .short_link, .lookalike, .suspicious_tld: "link"
        case .urgency: "timer"
        case .secret_request: "key.fill"
        case .prize: "gift.fill"
        case .pay_request, .small_fee, .card_transfer: "creditcard.fill"
        case .bank: "building.columns.fill"
        case .security_service: "lock.shield.fill"
        case .courier: "shippingbox.fill"
        case .state: "building.2.fill"
        case .investment: "chart.line.uptrend.xyaxis"
        case .hijacked: "person.crop.circle.badge.exclamationmark"
        case .blocklisted: "hand.raised.fill"
        }
    }

    static func symbol(_ source: CheckSource) -> String {
        switch source {
        case .manual: "keyboard"
        case .clipboard: "doc.on.clipboard"
        case .screenshot: "camera.viewfinder"
        case .share: "square.and.arrow.up"
        case .shortcut: "bolt.fill"
        case .link: "link"
        }
    }
}

/// Rounded card background used across the app.
struct CardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }
}

extension View {
    func card() -> some View { modifier(CardStyle()) }
}
