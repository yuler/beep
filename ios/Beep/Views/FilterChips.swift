import SwiftUI

struct FilterChips: View {
    @EnvironmentObject private var session: AppSession

    @State private var showingSources = false

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(L("All"), filter: .all)
                chip(L("Unread %d", session.unreadCount), filter: .unread)
                if case .beep(let id) = session.filter, let group = session.group(id: id) {
                    if !id.hasPrefix("_") { MuteMenu(source: id) }
                    BeepPicker(group: group)
                }
                ForEach(session.groups.prefix(5)) { group in
                    chip(group.name, filter: .beep(group.id))
                }
                if session.groups.count > 5 {
                    Button(L("More sources")) { showingSources = true }
                }
            }
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showingSources) { SourcesSheet() }
        .selectionDisabled()
    }

    private func chip(_ label: String, filter: InboxFilter) -> some View {
        let on = session.filter == filter
        return Button {
            session.filter = filter
        } label: {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .lineLimit(1)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .foregroundStyle(on ? BeepTheme.inkForeground : BeepTheme.gray)
                .background(on ? BeepTheme.ink : BeepTheme.card, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct SourcesSheet: View {
    @EnvironmentObject private var session: AppSession
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    var body: some View {
        NavigationStack {
            List(session.groups.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }) { group in
                Button {
                    session.filter = .beep(group.id)
                    dismiss()
                } label: {
                    VStack(alignment: .leading) {
                        Text(group.name)
                        Text(GroupMeta.text(group)).font(.caption)
                    }
                }
            }
            .navigationTitle(L("Sources"))
            .searchable(text: $query)
            .toolbar { Button(L("Done")) { dismiss() } }
        }
    }
}

private struct BeepPicker: View {
    @EnvironmentObject private var session: AppSession
    let group: BeepGroup

    private var beeps: [InboxEntry] {
        var seen = Set<String>()
        return group.entries.filter {
            guard let id = $0.item.beepId else { return false }
            return seen.insert(id).inserted
        }
    }

    var body: some View {
        let options = beeps
        if options.count > 1 {
            Menu {
                Button(L("All beeps")) { session.inbox.beepID = nil }
                ForEach(options) { entry in
                    Button(entry.displayTitle) { session.inbox.beepID = entry.item.beepId }
                }
            } label: {
                let selected = options.first { $0.item.beepId == session.inbox.beepID }
                Label(selected?.displayTitle ?? L("All beeps"), systemImage: "line.3.horizontal.decrease")
            }
        }
    }
}
