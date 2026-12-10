import SwiftUI

/// Modální okno pro nevratné akce (smazání příspěvku, zahození rozepsaného):
/// ztmavené pozadí a karta uprostřed s ikonou, textem a dvěma tlačítky.
struct SocialConfirmModal: View {
    var icon: String
    var title: String
    var message: String
    var confirm: String
    var cancel: String = "Zrušit"
    var onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        ZStack {
            Color.black.opacity(shown ? 0.6 : 0)
                .ignoresSafeArea()
                .onTapGesture { close() }
                .accessibilityHidden(true)

            VStack(spacing: 18) {
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.red)
                    .frame(width: 64, height: 64)
                    .background(.red.opacity(0.15), in: Circle())
                    .overlay(Circle().strokeBorder(.red.opacity(0.3)))
                VStack(spacing: 8) {
                    Text(title)
                        .font(.system(size: 21, weight: .bold))
                        .foregroundStyle(.white)
                    Text(message)
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.6))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.center)
                VStack(spacing: 10) {
                    Button {
                        close(then: onConfirm)
                    } label: {
                        Text(confirm)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(.red, in: Capsule())
                    }
                    Button {
                        close()
                    } label: {
                        Text(cancel)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(.white.opacity(0.1), in: Capsule())
                    }
                }
                .buttonStyle(SocialTileStyle())
                .padding(.top, 4)
            }
            .padding(24)
            .background {
                RoundedRectangle(cornerRadius: 32, style: .continuous)
                    .fill(Color(white: 0.1))
                    .overlay {
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .strokeBorder(.white.opacity(0.1))
                    }
                    .shadow(color: .black.opacity(0.5), radius: 30, y: 10)
            }
            .padding(.horizontal, 32)
            .scaleEffect(shown || reduceMotion ? 1 : 0.88)
            .opacity(shown ? 1 : 0)
            .accessibilityAddTraits(.isModal)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) { shown = true }
        }
        .sensoryFeedback(.warning, trigger: shown) { _, now in now }
    }

    private func close(then action: (() -> Void)? = nil) {
        withAnimation(.easeOut(duration: 0.18)) { shown = false }
        Task {
            try? await Task.sleep(for: .milliseconds(180))
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { dismiss() }
            action?()
        }
    }
}

extension View {
    /// Ukáže SocialConfirmModal přes celou obrazovku bez systémové animace listu.
    func socialConfirm(
        isPresented: Binding<Bool>,
        icon: String,
        title: String,
        message: String,
        confirm: String,
        cancel: String = "Zrušit",
        onConfirm: @escaping () -> Void
    ) -> some View {
        fullScreenCover(isPresented: Binding(
            get: { isPresented.wrappedValue },
            set: { value in
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) { isPresented.wrappedValue = value }
            }
        )) {
            SocialConfirmModal(icon: icon, title: title, message: message, confirm: confirm, cancel: cancel, onConfirm: onConfirm)
                .presentationBackground(.clear)
        }
        .transaction(value: isPresented.wrappedValue) { $0.disablesAnimations = true }
    }
}
