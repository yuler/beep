import SwiftUI

/// Ink-filled or soft-tinted capsule button used on login, empty state, and sheets.
struct CapsuleButtonStyle: ButtonStyle {
    enum Kind { case solid, ghost }
    var kind: Kind = .solid
    var small = false
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: small ? 13 : 15, weight: .medium))
            .frame(maxWidth: .infinity)
            .frame(height: small ? 38 : 46)
            .foregroundStyle(foreground)
            .background(background, in: Capsule())
            .opacity(configuration.isPressed ? 0.72 : 1)
            .contentShape(Capsule())
    }

    private var foreground: Color {
        switch kind {
        case .solid: return BeepTheme.inkForeground
        case .ghost: return tint ?? BeepTheme.ink
        }
    }

    private var background: Color {
        switch kind {
        case .solid: return BeepTheme.ink
        case .ghost: return (tint ?? BeepTheme.ink).opacity(tint == nil ? 0.06 : 0.12)
        }
    }
}

struct StatusDot: View {
    var color: Color
    var size: CGFloat = 6

    var body: some View {
        Circle().fill(color).frame(width: size, height: size)
    }
}

extension HealthLevel {
    var color: Color {
        switch self {
        case .ok: return BeepTheme.success
        case .warn: return BeepTheme.warning
        case .bad: return BeepTheme.danger
        case .neutral: return BeepTheme.graySubtle
        }
    }
}

/// Solid high-contrast monochrome avatar: black bg / white text in light mode, inverted in dark mode.
struct AvatarView: View {
    let initial: String
    var size: CGFloat = 32

    var body: some View {
        Text(initial)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(BeepTheme.inkForeground)
            .frame(width: size, height: size)
            .background(BeepTheme.ink, in: Circle())
    }
}

/// Compact icon segmented control used inline in Settings (System / Light / Dark).
struct IconSegmented<Value: Hashable>: View {
    let options: [(value: Value, systemImage: String, label: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options.indices, id: \.self) { index in
                let option = options[index]
                let active = selection == option.value
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        selection = option.value
                    }
                } label: {
                    Image(systemName: option.systemImage)
                        .font(.system(size: 15, weight: .medium))
                        .frame(width: 42, height: 32)
                        .foregroundStyle(active ? BeepTheme.ink : BeepTheme.gray)
                        .background {
                            if active {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(BeepTheme.segmentedThumb)
                                    .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.label)
                .accessibilityAddTraits(active ? .isSelected : [])
            }
        }
        .padding(3)
        .background(BeepTheme.segmentedBackground, in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Borderless Inset Grouped card container with soft inset dividers between rows.
struct CardGroup<Content: View>: View {
    var background: Color = BeepTheme.sheetCard
    var dividerInset: CGFloat = 16
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                    if index > 0 {
                        Rectangle()
                            .fill(BeepTheme.line)
                            .frame(height: 1)
                            .padding(.leading, dividerInset)
                    }
                    subview
                }
            }
        }
        .background(background, in: RoundedRectangle(cornerRadius: BeepTheme.cardRadius))
    }
}

/// One row inside a `CardGroup`.
struct GroupRow<Trailing: View>: View {
    let title: String
    var icon: String? = nil
    var titleColor: Color = BeepTheme.ink
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 10) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 17))
                    .foregroundStyle(BeepTheme.gray)
                    .frame(width: 22)
            }
            Text(title)
                .font(.system(size: 16))
                .foregroundStyle(titleColor)
            Spacer(minLength: 8)
            trailing
                .font(.system(size: 15))
                .foregroundStyle(BeepTheme.gray)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(BeepTheme.graySubtle)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)
            .padding(.top, 16)
            .padding(.bottom, 6)
    }
}

struct ToastView: View {
    let toast: Toast
    let onUndo: (Set<String>) -> Void

    var body: some View {
        HStack(spacing: 12) {
            Text(toast.message)
                .font(.system(size: 14))
                .lineLimit(1)
            Spacer(minLength: 8)
            if let ids = toast.undoIDs {
                Button(L("Undo")) { onUndo(ids) }
                    .font(.system(size: 14, weight: .semibold))
                    .buttonStyle(.plain)
            }
        }
        .foregroundStyle(BeepTheme.ink)
        .padding(.horizontal, 16)
        .frame(height: 42)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 24)
    }
}

/// Highlights case-insensitive matches of `query` in `text`.
func highlighted(_ text: String, query: String) -> AttributedString {
    var result = AttributedString(text)
    let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !q.isEmpty else { return result }
    var searchStart = text.startIndex
    while let range = text.range(of: q, options: .caseInsensitive, range: searchStart..<text.endIndex) {
        if let lower = AttributedString.Index(range.lowerBound, within: result),
           let upper = AttributedString.Index(range.upperBound, within: result) {
            result[lower..<upper].backgroundColor = BeepTheme.ink.opacity(0.16)
        }
        searchStart = range.upperBound
    }
    return result
}
