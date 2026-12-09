import SwiftUI

/// Ink-filled or outlined capsule button used on the login panel and sheets.
struct CapsuleButtonStyle: ButtonStyle {
    enum Kind { case solid, ghost }
    var kind: Kind = .solid
    var small = false
    var tint: Color? = nil

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: small ? 13 : 15, weight: .medium))
            .frame(maxWidth: .infinity)
            .frame(height: small ? 36 : 44)
            .foregroundStyle(kind == .solid ? BeepTheme.inkForeground : (tint ?? BeepTheme.ink))
            .background(kind == .solid ? BeepTheme.ink : Color.clear, in: Capsule())
            .overlay(Capsule().stroke(kind == .solid ? BeepTheme.ink : (tint?.opacity(0.4) ?? BeepTheme.line)))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Capsule())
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
        }
    }
}

struct AvatarView: View {
    let initial: String
    var size: CGFloat = 32

    var body: some View {
        Text(initial)
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(BeepTheme.ink)
            .frame(width: size, height: size)
            .background(
                Circle().fill(
                    LinearGradient(
                        colors: [BeepTheme.ink.opacity(0.22), BeepTheme.ink.opacity(0.06)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            )
    }
}

/// Monochrome segmented control (2px radius) from DESIGN.md.
struct Segmented<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options.indices, id: \.self) { index in
                let (value, label) = options[index]
                Button {
                    selection = value
                } label: {
                    Text(label)
                        .font(.system(size: 13))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .foregroundStyle(selection == value ? BeepTheme.inkForeground : BeepTheme.gray)
                        .background(selection == value ? BeepTheme.ink : Color.clear)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: BeepTheme.controlRadius))
        .overlay(RoundedRectangle(cornerRadius: BeepTheme.controlRadius).stroke(BeepTheme.line))
    }
}

/// Bordered container with hairline dividers between rows.
struct CardGroup<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            Group(subviews: content) { subviews in
                ForEach(Array(subviews.enumerated()), id: \.offset) { index, subview in
                    if index > 0 { Rectangle().fill(BeepTheme.line).frame(height: 1) }
                    subview
                }
            }
        }
        .background(BeepTheme.ground)
        .clipShape(RoundedRectangle(cornerRadius: BeepTheme.containerRadius))
        .overlay(RoundedRectangle(cornerRadius: BeepTheme.containerRadius).stroke(BeepTheme.line))
    }
}

/// One row inside a `CardGroup`.
struct GroupRow<Trailing: View>: View {
    let title: String
    var titleColor: Color = BeepTheme.ink
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: 14)).foregroundStyle(titleColor)
            Spacer(minLength: 8)
            trailing.font(.system(size: 13)).foregroundStyle(BeepTheme.gray)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .contentShape(Rectangle())
    }
}

struct SectionLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12))
            .tracking(0.6)
            .foregroundStyle(BeepTheme.graySubtle)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 12)
            .padding(.bottom, 2)
    }
}

struct ToastView: View {
    let toast: Toast
    let onUndo: (Set<String>) -> Void

    var body: some View {
        HStack {
            Text(toast.message).font(.system(size: 13))
            Spacer(minLength: 12)
            if let ids = toast.undoIDs {
                Button(L("Undo")) { onUndo(ids) }
                    .font(.system(size: 13, weight: .semibold))
                    .buttonStyle(.plain)
            }
        }
        .foregroundStyle(BeepTheme.ink)
        .padding(.horizontal, 16)
        .frame(height: 40)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 34)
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
