import SwiftUI

/// Skeleton chips, section header, and notification rows shown on first load when
/// no local SwiftData archive exists yet. Respects Reduce Motion.
struct InboxSkeletonModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulsing = false

    func body(content: Content) -> some View {
        content
            .opacity(pulsing ? 0.45 : 1)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 0.95).repeatForever(autoreverses: true)) {
                    pulsing = true
                }
            }
            .onChange(of: reduceMotion) { _, reduced in
                if reduced { pulsing = false }
            }
    }
}

struct SkeletonChipsRow: View {
    private let widths: [CGFloat] = [54, 78, 96, 72]

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(widths.enumerated()), id: \.offset) { _, width in
                Capsule()
                    .fill(BeepTheme.card)
                    .frame(width: width, height: 34)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .modifier(InboxSkeletonModifier())
        .allowsHitTesting(false)
        .selectionDisabled()
    }
}

struct SkeletonSectionHeader: View {
    var body: some View {
        HStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(BeepTheme.ink.opacity(0.08))
                .frame(width: 52, height: 13)
            Spacer()
            RoundedRectangle(cornerRadius: 4)
                .fill(BeepTheme.ink.opacity(0.06))
                .frame(width: 72, height: 11)
        }
        .padding(.horizontal, 6)
        .modifier(InboxSkeletonModifier())
        .allowsHitTesting(false)
        .selectionDisabled()
    }
}

struct SkeletonEntryRow: View {
    let titleWidth: CGFloat
    let bodyWidth: CGFloat

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(BeepTheme.ink.opacity(0.08))
                .frame(width: 7, height: 7)
                .padding(.top, 6)

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .center, spacing: 8) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(BeepTheme.ink.opacity(0.10))
                        .frame(width: titleWidth, height: 14)
                    Spacer(minLength: 8)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(BeepTheme.ink.opacity(0.06))
                        .frame(width: 34, height: 10)
                }

                RoundedRectangle(cornerRadius: 4)
                    .fill(BeepTheme.ink.opacity(0.06))
                    .frame(width: bodyWidth, height: 12)
            }
        }
        .padding(.vertical, 2)
        .modifier(InboxSkeletonModifier())
        .allowsHitTesting(false)
        .selectionDisabled()
    }
}

struct EmptyInboxCard: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "bell")
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(BeepTheme.ink)
                .frame(width: 50, height: 50)
                .background(BeepTheme.ink.opacity(0.07), in: Circle())
                .padding(.bottom, 4)

            Text(L("No notifications yet"))
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(BeepTheme.ink)

            Text(L("This iPhone is now a notification channel. Send a test notification to verify push delivery."))
                .font(.system(size: 15))
                .foregroundStyle(BeepTheme.gray)
                .multilineTextAlignment(.center)

            Button {
                Task { await session.sendTest() }
            } label: {
                HStack(spacing: 8) {
                    if session.isSendingTest {
                        ProgressView().tint(BeepTheme.inkForeground)
                    }
                    Text(L("Send test notification"))
                }
            }
            .buttonStyle(CapsuleButtonStyle(small: true))
            .disabled(session.isSendingTest)
            .padding(.top, 10)
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(BeepTheme.card, in: RoundedRectangle(cornerRadius: BeepTheme.emptyBoxRadius))
        .padding(.horizontal, 24)
    }
}

struct OfflineInboxCard: View {
    let onRetry: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(BeepTheme.ink)
                .frame(width: 50, height: 50)
                .background(BeepTheme.ink.opacity(0.07), in: Circle())
                .padding(.bottom, 4)

            Text(L("Can't reach the Beep server"))
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(BeepTheme.ink)

            Text(L("Check your connection and try again."))
                .font(.system(size: 15))
                .foregroundStyle(BeepTheme.gray)
                .multilineTextAlignment(.center)

            Button(action: onRetry) {
                Text(L("Retry"))
            }
            .buttonStyle(CapsuleButtonStyle(small: true))
            .padding(.top, 10)
        }
        .padding(.vertical, 28)
        .padding(.horizontal, 20)
        .background(BeepTheme.card, in: RoundedRectangle(cornerRadius: BeepTheme.emptyBoxRadius))
        .padding(.horizontal, 24)
    }
}
