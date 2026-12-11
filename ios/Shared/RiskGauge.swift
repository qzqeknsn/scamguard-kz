import SwiftUI
import ScamGuardCore

/// Circular gauge with the scam probability in %.
struct RiskGauge: View {
    let probability: Double
    let level: RiskLevel
    var size: CGFloat = 92
    @State private var shown = 0.0

    var body: some View {
        ZStack {
            Circle().stroke(Theme.color(level).opacity(0.15), lineWidth: size * 0.11)
            Circle()
                .trim(from: 0, to: shown)
                .stroke(Theme.color(level), style: StrokeStyle(lineWidth: size * 0.11, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(Int((probability * 100).rounded()))%")
                    .font(.system(size: size * 0.26, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                Image(systemName: Theme.symbol(level))
                    .font(.system(size: size * 0.16))
                    .foregroundStyle(Theme.color(level))
            }
        }
        .frame(width: size, height: size)
        .onAppear { withAnimation(.easeOut(duration: 0.8)) { shown = probability } }
        .onChange(of: probability) { _, new in withAnimation(.easeOut(duration: 0.6)) { shown = new } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Int((probability * 100).rounded()))%")
    }
}
