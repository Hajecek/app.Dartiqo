import SwiftUI

/// Volitelná délka hlasování (kvíz, This or That): nejdřív „Bez konce“ (nil), pak hodnoty ankety.
/// Segmenty se roztáhnou na šířku; když se na úzký displej (iPhone SE) nevejdou, jdou posunout do strany.
struct SocialDurationPicker: View {
    @Binding var hours: Int?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var slider

    static let noEnd = "Bez konce"

    /// Volby délky: nil = bez konce.
    static let options: [(hours: Int?, title: String)] =
        [(nil, noEnd)] + SocialPollDraft.durations.map { (Optional($0.hours), $0.title) }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            segments(stretch: true)
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    segments(stretch: false)
                }
                .clipShape(Capsule())
                .onAppear { proxy.scrollTo(Self.title(hours), anchor: .center) }
                .onChange(of: hours) { _, new in
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) {
                        proxy.scrollTo(Self.title(new), anchor: .center)
                    }
                }
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.8), value: hours)
        .sensoryFeedback(.selection, trigger: hours)
    }

    private static func title(_ hours: Int?) -> String {
        options.first { $0.hours == hours }?.title ?? noEnd
    }

    /// `stretch`: segmenty dělí šířku rovným dílem; jinak má každý svou šířku (posuvná varianta).
    private func segments(stretch: Bool) -> some View {
        HStack(spacing: 0) {
            ForEach(Self.options, id: \.title) { option in
                let selected = hours == option.hours
                Button {
                    hours = option.hours
                } label: {
                    Text(option.title)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(selected ? .black : .white.opacity(0.75))
                        .fixedSize()
                        .padding(.horizontal, stretch ? 8 : 12)
                        .frame(maxWidth: stretch ? .infinity : nil)
                        .frame(height: 36)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(SocialPollStyle.fill)
                                    // Každá varianta má vlastní id, ViewThatFits měří obě.
                                    .matchedGeometryEffect(id: stretch ? "fill" : "scroll", in: slider)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .id(option.title)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(3)
        .background(.white.opacity(0.06), in: Capsule())
    }
}

#Preview("Délka") {
    @Previewable @State var hours: Int? = 24
    VStack(spacing: 20) {
        SocialDurationPicker(hours: $hours)
        SocialDurationPicker(hours: $hours).frame(width: 234)
    }
    .padding()
    .background(.black)
    .preferredColorScheme(.dark)
}
