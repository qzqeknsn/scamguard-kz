import SwiftUI
import UIKit
import ScamGuardCore

struct LearnView: View {
    @Environment(AppState.self) private var state

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    NavigationLink { QuizView() } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "questionmark.bubble.fill").font(.largeTitle).foregroundStyle(Theme.gold)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(state.t(.quizTitle)).font(.headline).foregroundStyle(.white)
                                Text("\(LearnContent.quiz.count) × ❓").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.7))
                        }
                        .padding()
                        .background(LinearGradient(colors: [Theme.brand, Theme.brandDark], startPoint: .topLeading, endPoint: .bottomTrailing),
                                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    BulletCard(title: state.t(.tipsTitle), symbol: "star.fill", color: Theme.gold, lines: state.t(.tips))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(state.t(.catalogTitle)).font(.headline)
                        ForEach(LearnContent.schemes) { scheme in
                            NavigationLink { SchemeDetail(scheme: scheme) } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: scheme.symbol)
                                        .foregroundStyle(.white)
                                        .frame(width: 36, height: 36)
                                        .background(Theme.brand.gradient, in: RoundedRectangle(cornerRadius: 9))
                                    Text(L10n.typeName(scheme.type, state.lang)).font(.subheadline.weight(.medium))
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .card()

                    BulletCard(title: state.t(.emergencyTitle), symbol: "cross.case.fill", color: .red, lines: state.t(.emergencySteps), numbered: true)
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(state.t(.learnTitle))
        }
    }
}

struct BulletCard: View {
    let title: String
    let symbol: String
    let color: Color
    let lines: String
    var numbered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: symbol).font(.headline).foregroundStyle(color)
            ForEach(Array(lines.components(separatedBy: "\n").enumerated()), id: \.offset) { i, line in
                HStack(alignment: .top, spacing: 10) {
                    if numbered {
                        Text("\(i + 1)").font(.caption.bold()).foregroundStyle(.white)
                            .frame(width: 22, height: 22).background(color, in: Circle())
                    } else {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(color)
                    }
                    Text(line).font(.subheadline).foregroundStyle(.primary).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .card()
    }
}

struct SchemeDetail: View {
    @Environment(AppState.self) private var state
    let scheme: SchemeCard

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: scheme.symbol)
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
                    .frame(width: 88, height: 88)
                    .background(Theme.brand.gradient, in: RoundedRectangle(cornerRadius: 22))
                Text(scheme.howItWorks(state.lang)).font(.body).card()
                BulletCard(title: state.t(.signsLabel), symbol: "exclamationmark.triangle.fill", color: .orange, lines: scheme.signs(state.lang))
                VStack(alignment: .leading, spacing: 8) {
                    Text(state.t(.exampleLabel)).font(.headline)
                    Text(scheme.example)
                        .font(.callout)
                        .padding(12)
                        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
                    let v = state.analyzer.analyze(scheme.example)
                    ForEach(Array(v.reasons(state.lang).enumerated()), id: \.offset) { _, r in
                        Label(r, systemImage: "arrow.turn.down.right").font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .card()
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(L10n.typeName(scheme.type, state.lang))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct QuizView: View {
    @Environment(AppState.self) private var state
    @State private var items = LearnContent.quiz.shuffled()
    @State private var index = 0
    @State private var answer: Bool?
    @State private var score = 0

    var body: some View {
        VStack(spacing: 20) {
            if index < items.count {
                let item = items[index]
                ProgressView(value: Double(index), total: Double(items.count)).tint(Theme.brand)
                Text(state.t(.quizQuestion)).font(.title3.bold())
                Text(item.text)
                    .font(.body)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 18))

                if let answer {
                    let correct = answer == item.isScam
                    VStack(alignment: .leading, spacing: 8) {
                        Label(correct ? state.t(.quizCorrect) : state.t(.quizWrong),
                              systemImage: correct ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(correct ? Color.green : Color.red)
                        Text(item.isScam ? state.t(.quizScam) : state.t(.quizSafe)).font(.subheadline.bold())
                        ForEach(Array(state.analyzer.analyze(item.text).reasons(state.lang).enumerated()), id: \.offset) { _, r in
                            Text("• " + r).font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(.opacity)
                    Spacer()
                    Button(state.t(.next)) { withAnimation { self.answer = nil; index += 1 } }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                } else {
                    Spacer()
                    HStack(spacing: 12) {
                        answerButton(state.t(.quizScam), .red, true, item)
                        answerButton(state.t(.quizSafe), .green, false, item)
                    }
                }
            } else {
                Spacer()
                Image(systemName: score * 10 >= items.count * 8 ? "trophy.fill" : "graduationcap.fill")
                    .font(.system(size: 64)).foregroundStyle(Theme.gold)
                Text(state.t(.quizScore)).font(.title3)
                Text("\(score) / \(items.count)").font(.system(size: 48, weight: .bold, design: .rounded))
                Button(state.t(.restart)) {
                    withAnimation { items = LearnContent.quiz.shuffled(); index = 0; score = 0; answer = nil }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Spacer()
            }
        }
        .padding()
        .navigationTitle(state.t(.quizTitle))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func answerButton(_ title: String, _ color: Color, _ value: Bool, _ item: QuizItem) -> some View {
        Button {
            withAnimation { answer = value }
            if value == item.isScam { score += 1 }
            UINotificationFeedbackGenerator().notificationOccurred(value == item.isScam ? .success : .error)
        } label: {
            Text(title).font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .controlSize(.large)
    }
}
