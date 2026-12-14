import SwiftUI

/// Chronological notification feed grouped by Today / Earlier with capsule filter chips,
/// solid monochrome avatar, swipe read/delete, and a top floating undo toast.
struct HomeView: View {
    @EnvironmentObject private var session: AppSession
    @EnvironmentObject private var language: LanguageManager

    @State private var query = ""
    @State private var selecting = false
    @State private var selection = Set<String>()
    @State private var detailID: DetailID?
    @State private var sheet: HomeSheet?

    private enum HomeSheet: String, Identifiable {
        case me, settings
        var id: String { rawValue }
    }

    struct DetailID: Identifiable, Hashable {
        let id: String
    }

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            list
                .id(language.language)
                .navigationTitle(title)
                .navigationSubtitle(subtitle)
                .navigationBarTitleDisplayMode(.large)
                .toolbar { toolbar }
                .searchable(text: $query, prompt: L("Search notifications"))
                .environment(\.editMode, .constant(selecting ? .active : .inactive))
                .overlay(alignment: .top) { toast }
                .overlay { emptyState }
        }
        .sheet(item: $detailID) { detail in
            DetailSheet(deliveryID: detail.id)
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .me: MeSheet()
            case .settings: SettingsSheet()
            }
        }
        .onChange(of: session.groups.map(\.id)) { _, ids in
            if case .beep(let id) = session.filter, !ids.contains(id) { session.filter = .all }
        }
        .sensoryFeedback(.selection, trigger: selecting)
    }

    // MARK: - List

    private var list: some View {
        List(selection: $selection) {
            if !isSearching && !selecting, let issue = session.healthIssues.first {
                WarningBar(text: issue.problem) { sheet = .me }
                    .plainRow(top: 8, bottom: 2)
            }
            if !isSearching && !session.entries.isEmpty {
                FilterChips()
                    .plainRow(top: 10, bottom: 4, horizontal: 0)
            }
            content
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(BeepTheme.ground)
        .refreshable { await session.refreshAll() }
        .animation(.snappy, value: session.entries)
        .animation(.snappy, value: session.filter)
    }

    @ViewBuilder
    private var content: some View {
        if isSearching {
            let results = Inbox.search(session.entries, query: query)
            if !results.isEmpty {
                Text(L("%d results · titles and bodies", results.count))
                    .font(.system(size: 12))
                    .foregroundStyle(BeepTheme.graySubtle)
                    .plainRow(top: 8, bottom: 6)
                rows(results, showsBeep: true, highlight: query)
            }
        } else {
            switch session.filter {
            case .beep(let id):
                if let group = session.group(id: id) {
                    rows(group.entries, showsBeep: false)
                }
            case .unread:
                timeSectionCards(Inbox.timeSections(session.entries.filter(\.isUnread)))
            case .all:
                timeSectionCards(Inbox.timeSections(session.entries))
            }
        }
    }

    private func timeSectionCards(_ sections: [TimeSectionGroup]) -> some View {
        ForEach(sections) { sectionGroup in
            TimeSectionHeader(group: sectionGroup)
                .plainRow(top: 12, bottom: 6)
            rows(sectionGroup.entries, showsBeep: true)
        }
    }

    private func rows(_ entries: [InboxEntry], showsBeep: Bool, highlight: String = "") -> some View {
        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
            EntryRow(
                entry: entry,
                groupName: showsBeep ? session.group(id: entry.groupID)?.name : nil,
                highlight: highlight,
                selecting: selecting
            )
            .contentShape(Rectangle())
            .modifier(RowGestures(enabled: !selecting) {
                detailID = DetailID(id: entry.id)
            } onLongPress: {
                selection = [entry.id]
                selecting = true
            })
            .cardRow(first: index == 0, last: index == entries.count - 1)
            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                Button {
                    session.toggleRead(entry)
                } label: {
                    Label(
                        entry.isUnread ? L("Mark as read") : L("Mark as unread"),
                        systemImage: entry.isUnread ? "checkmark.circle" : "circle.fill"
                    )
                }
                .tint(BeepTheme.ink)
            }
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button(role: .destructive) {
                    session.delete([entry.id])
                } label: {
                    Label(L("Delete"), systemImage: "trash")
                }
            }
            .tag(entry.id)
        }
    }

    // MARK: - Chrome

    private var visibleIDs: [String] {
        if isSearching { return Inbox.search(session.entries, query: query).map(\.id) }
        switch session.filter {
        case .beep(let id): return session.group(id: id)?.entries.map(\.id) ?? []
        case .unread: return session.entries.filter(\.isUnread).map(\.id)
        case .all: return session.entries.map(\.id)
        }
    }

    private var title: String {
        if selecting { return L("%d selected", selection.count) }
        if case .beep(let id) = session.filter, let group = session.group(id: id) { return group.name }
        return L("Notifications")
    }

    private var subtitle: String {
        if selecting { return L("Long-press any notification or use ⋯ to select") }
        if case .beep(let id) = session.filter, let group = session.group(id: id) { return GroupMeta.text(group) }
        if session.entries.isEmpty { return L("No unread") }
        let unread = session.unreadCount
        return unread > 0 ? L("%d unread", unread) : L("All read")
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        if selecting {
            ToolbarItem(placement: .topBarLeading) {
                Button(L("Cancel")) { endSelecting() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(L("Select All")) { selection = Set(visibleIDs) }
            }
            ToolbarItem(placement: .bottomBar) {
                Button {
                    session.markRead(selection)
                    endSelecting()
                } label: {
                    Label(L("Mark as read"), systemImage: "checkmark.circle")
                        .labelStyle(.titleAndIcon)
                }
                .disabled(selection.isEmpty)
            }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button(role: .destructive) {
                    session.delete(selection)
                    endSelecting()
                } label: {
                    Label(L("Delete"), systemImage: "trash")
                        .labelStyle(.titleAndIcon)
                }
                .tint(BeepTheme.danger)
                .disabled(selection.isEmpty)
            }
        } else {
            ToolbarItem(placement: .topBarLeading) {
                Button { sheet = .me } label: {
                    AvatarView(initial: avatarInitial, size: 36)
                        .overlay(alignment: .topTrailing) {
                            if let issue = session.healthIssues.first {
                                StatusDot(color: issue.level.color, size: 11)
                                    .overlay(Circle().stroke(BeepTheme.ground, lineWidth: 2))
                                    .offset(x: 1, y: -1)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L("Me"))
            }
            .sharedBackgroundVisibility(.hidden)
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        selection = []
                        selecting = true
                    } label: {
                        Label(L("Select"), systemImage: "checkmark.circle")
                    }
                    .disabled(session.entries.isEmpty)
                    Button {
                        session.markAllRead()
                    } label: {
                        Label(L("Mark all as read"), systemImage: "checkmark.message")
                    }
                    .disabled(session.unreadCount == 0)
                    Divider()
                    Button {
                        sheet = .settings
                    } label: {
                        Label(L("Settings"), systemImage: "gearshape")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
                .accessibilityLabel(L("More"))
            }
            DefaultToolbarItem(kind: .search, placement: .bottomBar)
        }
    }

    private var avatarInitial: String {
        let source = session.channel?.email ?? session.channel?.accountSlug ?? "B"
        return source.first.map { String($0).uppercased() } ?? "B"
    }

    private func endSelecting() {
        selecting = false
        selection = []
    }

    @ViewBuilder
    private var toast: some View {
        if let toast = session.toast {
            ToastView(toast: toast) { session.undoDelete($0) }
                .padding(.top, 6)
                .transition(.move(edge: .top).combined(with: .opacity))
                .task(id: toast.id) {
                    try? await Task.sleep(for: .seconds(4))
                    if session.toast?.id == toast.id {
                        withAnimation(.snappy) { session.toast = nil }
                    }
                }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if isSearching {
            if Inbox.search(session.entries, query: query).isEmpty {
                ContentUnavailableView.search(text: query)
            }
        } else if session.entries.isEmpty {
            EmptyInboxCard()
        } else if session.filter == .unread, session.unreadCount == 0 {
            ContentUnavailableView(L("All caught up"), systemImage: "checkmark.circle")
        }
    }
}

// MARK: - Pieces

enum GroupMeta {
    /// "4 items · 2 unread" / "1 item".
    static func text(count: Int, unread: Int) -> String {
        let total = count == 1 ? L("1 item") : L("%d items", count)
        return unread > 0 ? total + " · " + L("%d unread", unread) : total
    }

    static func text(_ group: BeepGroup) -> String {
        text(count: group.entries.count, unread: group.unreadCount)
    }

    static func text(_ group: TimeSectionGroup) -> String {
        text(count: group.entries.count, unread: group.unreadCount)
    }
}

private struct TimeSectionHeader: View {
    let group: TimeSectionGroup

    private var title: String {
        switch group.section {
        case .today: return L("Today")
        case .earlier: return L("Earlier")
        }
    }

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(BeepTheme.gray)
                .lineLimit(1)
            Spacer()
            Text(GroupMeta.text(group))
                .font(.system(size: 12))
                .foregroundStyle(BeepTheme.graySubtle)
        }
        .padding(.horizontal, 6)
        .selectionDisabled()
    }
}

private struct EmptyInboxCard: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "bell")
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(BeepTheme.ink)
                .frame(width: 44, height: 44)
                .background(BeepTheme.ink.opacity(0.07), in: Circle())
                .padding(.bottom, 4)

            Text(L("No notifications yet"))
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(BeepTheme.ink)

            Text(L("This iPhone is now a notification channel. Send a test notification to verify push delivery."))
                .font(.system(size: 13))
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

private struct FilterChips: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                chip(L("All"), filter: .all)
                chip(L("Unread %d", session.unreadCount), filter: .unread)
                ForEach(session.groups) { group in
                    chip(group.name, filter: .beep(group.id))
                }
            }
            .padding(.horizontal, 16)
        }
        .selectionDisabled()
    }

    private func chip(_ label: String, filter: InboxFilter) -> some View {
        let on = session.filter == filter
        return Button {
            session.filter = filter
        } label: {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .foregroundStyle(on ? BeepTheme.inkForeground : BeepTheme.gray)
                .background(on ? BeepTheme.ink : BeepTheme.card, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct WarningBar: View {
    let text: String
    let onFix: () -> Void

    var body: some View {
        Button(action: onFix) {
            HStack(spacing: 8) {
                StatusDot(color: BeepTheme.warning)
                Text(text).font(.system(size: 13)).lineLimit(1)
                Spacer(minLength: 8)
                Text(L("Fix")).font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(BeepTheme.ink)
            .padding(.horizontal, 14)
            .frame(height: 40)
            .background(BeepTheme.card, in: RoundedRectangle(cornerRadius: BeepTheme.noticeRadius))
        }
        .buttonStyle(.plain)
        .selectionDisabled()
    }
}

// MARK: - Row modifiers

/// Tap opens detail, long-press enters multi-select. Detached while selecting so the
/// List can toggle selection itself.
private struct RowGestures: ViewModifier {
    let enabled: Bool
    let onTap: () -> Void
    let onLongPress: () -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content
                .onTapGesture(perform: onTap)
                .onLongPressGesture(minimumDuration: 0.4, perform: onLongPress)
        } else {
            content
        }
    }
}

private extension View {
    /// A list row without card background or separator (header, chips, notices).
    func plainRow(top: CGFloat, bottom: CGFloat, horizontal: CGFloat = 14) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: horizontal, bottom: bottom, trailing: horizontal))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
    }

    /// A list row drawn as part of a 16pt-radius Inset Grouped card inset 14pt from the edges.
    func cardRow(first: Bool, last: Bool, vertical: CGFloat = 8) -> some View {
        listRowInsets(EdgeInsets(top: vertical, leading: 26, bottom: vertical, trailing: 26))
            .listRowSeparator(.hidden)
            .listRowBackground(CardRowBackground(first: first, last: last))
    }
}

private struct CardRowBackground: View {
    let first: Bool
    let last: Bool

    var body: some View {
        let r = BeepTheme.cardRadius
        UnevenRoundedRectangle(
            topLeadingRadius: first ? r : 0,
            bottomLeadingRadius: last ? r : 0,
            bottomTrailingRadius: last ? r : 0,
            topTrailingRadius: first ? r : 0
        )
        .fill(BeepTheme.card)
        .overlay(alignment: .top) {
            if !first {
                Rectangle()
                    .fill(BeepTheme.line)
                    .frame(height: 1)
                    .padding(.leading, 28)
            }
        }
        .padding(.horizontal, 14)
        .padding(.bottom, last ? 6 : 0)
    }
}
