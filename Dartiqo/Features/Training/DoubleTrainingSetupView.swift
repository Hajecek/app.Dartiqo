import SwiftUI

/// Nastavení tréninku doublů: výběr jednoho doublu, délka série a cíl úspěšnosti.
struct DoubleTrainingSetupView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var segment: Int
    @State private var darts = 30
    @State private var accuracy = 0.25
    @State private var insights: [Int: DoubleInsight] = [:]
    @State private var loaded = false
    @State private var playing = false
    @State private var showInfo = false

    init(segment: Int? = nil) {
        let preset = segment.flatMap { DoubleTraining.segments.contains($0) ? $0 : nil }
        _segment = State(initialValue: preset ?? 16)
    }

    private var definition: TrainingDefinition? { TrainingCatalog.find(DoubleTraining.definitionID) }
    private var motion: Animation? { reduceMotion ? nil : .smooth(duration: 0.3) }
    private var label: String { DoubleInsight(segment: segment).label }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                TrainingSetupHeader(eyebrow: "Doubly · \(darts) šipek", title: "Trénink doublů")
                hero
                TrainingSettingCard(title: "Vyber double") {
                    RuleTiles(
                        options: DoubleTraining.segments.map { value in
                            (id: value, title: DoubleInsight(segment: value).label, detail: insights[value]?.percentText ?? "—")
                        },
                        selection: segment,
                        columns: 4
                    ) { value in
                        withAnimation(motion) { segment = value }
                    }
                    Text("Pod doublem je tvoje úspěšnost ze zápasů X01 a tréninků.")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.45))
                }
                TrainingSettingCard(title: "Počet šipek") {
                    RuleTiles(
                        options: [30, 45, 60, 90].map { (id: $0, title: "\($0)", detail: "\($0 / 3) kol") },
                        selection: darts,
                        columns: 4
                    ) { darts = $0 }
                }
                TrainingSettingCard(title: "Cíl úspěšnosti") {
                    RuleTiles(
                        options: [0.15, 0.25, 0.35, 0.5].map { (id: $0, title: "\(Int(($0 * 100).rounded())) %", detail: nil) },
                        selection: accuracy,
                        columns: 4
                    ) { accuracy = $0 }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 4)
            .padding(.bottom, 24)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            TrainingStartBar(title: "Hrát \(label)") { playing = true }
                .disabled(definition == nil)
        }
        .toolbar(.hidden, for: .tabBar)
        .background(Color.black.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .environment(\.colorScheme, .dark)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showInfo = true } label: { Image(systemName: "info.circle") }
                    .accessibilityLabel("Pravidla")
            }
        }
        .onAppear(perform: load)
        .sheet(isPresented: $showInfo) {
            if let definition {
                TrainingInfoSheet(definition: definition) { showInfo = false }
            }
        }
        .fullScreenCover(isPresented: $playing) {
            if let definition {
                NavigationStack {
                    TrainingPlayView(definition: definition, config: DoubleTraining.config(segment: segment, darts: darts, accuracy: accuracy))
                }
                .environmentObject(store)
            }
        }
    }

    private func load() {
        guard !loaded else { return }
        loaded = true
        insights = DoubleTraining.insights(matches: store.matches, sessions: store.trainingHistory, profileID: store.profile?.id)
    }

    /// Cíl tréninku: tmavá karta, vybraný double obrovsky a průsvitně v pozadí.
    private var hero: some View {
        let stat = insights[segment]
        let shape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        return ZStack(alignment: .leading) {
            Color(white: 0.085)
            RadialGradient(colors: [Theme.brand.opacity(0.16), .clear], center: .topTrailing, startRadius: 0, endRadius: 280)
            Text(label)
                .font(.system(size: 150, weight: .black).width(.expanded))
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .foregroundStyle(
                    LinearGradient(colors: [Theme.brand.opacity(0.3), Theme.brand.opacity(0.04)], startPoint: .top, endPoint: .bottom)
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 12)
                .offset(y: 8)
                .contentTransition(.numericText())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    Image(systemName: "scope")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.brand)
                    Text("CÍL TRÉNINKU")
                        .font(.system(size: 12, weight: .semibold))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.6))
                }
                Spacer(minLength: 10)
                Text(segment == 25 ? "Bull 50" : "Double \(segment)")
                    .font(.system(size: 30, weight: .heavy).width(.expanded))
                    .kerning(-0.6)
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text(stat.map { "\($0.percentText) · \($0.hits) z \($0.attempts) pokusů" } ?? "Zatím bez pokusů")
                    .font(.system(size: 15))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.55))
                    .padding(.top, 2)
            }
            .padding(20)
        }
        .frame(height: 168)
        .clipShape(shape)
        .overlay(shape.strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
        .animation(motion, value: segment)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    NavigationStack { DoubleTrainingSetupView(segment: 7) }.dartiqoPreview(PreviewSupport.store(activeMatch: false))
}
#endif
