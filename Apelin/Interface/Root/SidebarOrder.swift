import Foundation

/// The order the sidebar lists a project's conversations in: the pinned
/// ones first, then the rest under the day the reader last started or wrote
/// in each, newest first (`ChatSummary.lastInteraction`). Nothing an agent
/// does changes it, so the list holds still while conversations work.
enum SidebarOrder {
    struct Sections: Equatable {
        /// The pinned conversations, newest first.
        var pinned: [UUID] = []
        /// Every day a conversation is listed under, pinned or not, newest
        /// first. A day of pinned ones alone has no rows, and stays for a
        /// row unpinned into it to move to (`SidebarController`).
        var days: [Day] = []
    }

    struct Day: Equatable {
        /// Its start, in the calendar the list was made in.
        var start: Date
        /// The conversations under it that are not pinned, newest first.
        var chats: [UUID]
    }

    /// Newest first; two of the same moment by id, so the order never
    /// depends on how the conversations were held.
    static func newestFirst(_ chats: [ChatSummary]) -> [ChatSummary] {
        chats.sorted { lhs, rhs in
            if lhs.lastInteraction != rhs.lastInteraction {
                return lhs.lastInteraction > rhs.lastInteraction
            }
            return lhs.id.uuidString < rhs.id.uuidString
        }
    }

    /// The conversation a project opens on: the reader's latest, pinned or not.
    static func newest(_ chats: [ChatSummary]) -> ChatSummary? {
        newestFirst(chats).first
    }

    /// The admin chat `chat` sits under, or itself when it tops its tree. A
    /// project opens on the top of the tree its latest chat belongs to.
    static func root(of chat: ChatSummary, in chats: [ChatSummary]) -> ChatSummary {
        let byID = Dictionary(chats.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var current = chat
        var seen: Set<UUID> = [current.id]
        while let parentID = current.parentID,
              let parent = byID[parentID],
              seen.insert(parentID).inserted
        {
            current = parent
        }
        return current
    }

    /// The conversation a project opens on: the latest one's tree top, so the
    /// first row of the list is what is picked.
    static func newestRoot(_ chats: [ChatSummary]) -> ChatSummary? {
        newest(chats).map { root(of: $0, in: chats) }
    }

    /// How many conversations `chat` sits under, for the indent the sidebar
    /// draws: a chat an agent opened under an admin chat is one level down, a
    /// chat that one opened is two. Only the rows in `shown` count, so a
    /// search that leaves a parent out shows its child as a top row.
    static func depth(of chat: ChatSummary, in chats: [ChatSummary], shown: Set<UUID>? = nil) -> Int {
        let byID = Dictionary(chats.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var current = chat
        var seen: Set<UUID> = [chat.id]
        var depth = 0
        while let parentID = current.parentID,
              shown?.contains(parentID) ?? true,
              seen.insert(parentID).inserted,
              let parent = byID[parentID]
        {
            depth += 1
            current = parent
        }
        return depth
    }

    /// `chats` as the sidebar lists them, by the days of `calendar`. A chat an
    /// agent opened follows the admin chat that opened it, under the same
    /// heading, so a project with several admins reads as a tree.
    static func sections(of chats: [ChatSummary], calendar: Calendar = .current) -> Sections {
        let ordered = newestFirst(chats)
        let byID = Dictionary(uniqueKeysWithValues: ordered.map { ($0.id, $0) })
        var childrenByParent: [UUID: [ChatSummary]] = [:]
        var roots: [ChatSummary] = []
        for chat in ordered {
            if let parentID = chat.parentID, byID[parentID] != nil {
                childrenByParent[parentID, default: []].append(chat)
            } else {
                roots.append(chat)
            }
        }

        var sections = Sections()
        // A root stands for its whole tree: the newest message in it, its
        // children's included, decides where the group sits. A child written
        // in today therefore lifts the admin chat that opened it.
        var newestInTree: [UUID: Date] = [:]
        func newest(in chat: ChatSummary, seen: inout Set<UUID>) -> Date {
            if let known = newestInTree[chat.id] { return known }
            guard seen.insert(chat.id).inserted else { return chat.lastInteraction }
            var latest = chat.lastInteraction
            for child in childrenByParent[chat.id] ?? [] {
                latest = max(latest, newest(in: child, seen: &seen))
            }
            newestInTree[chat.id] = latest
            return latest
        }
        var rootNewest: [UUID: Date] = [:]
        for root in roots {
            var seen: Set<UUID> = []
            rootNewest[root.id] = newest(in: root, seen: &seen)
        }
        let orderedRoots = roots.sorted { lhs, rhs in
            let left = rootNewest[lhs.id] ?? lhs.lastInteraction
            let right = rootNewest[rhs.id] ?? rhs.lastInteraction
            if left != right { return left > right }
            return lhs.id.uuidString < rhs.id.uuidString
        }
        var emitted: Set<UUID> = []
        func append(_ chat: ChatSummary, day: Date, pinned: Bool) {
            guard emitted.insert(chat.id).inserted else { return }
            if sections.days.last?.start != day {
                sections.days.append(Day(start: day, chats: []))
            }
            if pinned {
                sections.pinned.append(chat.id)
            } else {
                sections.days[sections.days.count - 1].chats.append(chat.id)
            }
            for child in childrenByParent[chat.id] ?? [] {
                append(child, day: day, pinned: pinned)
            }
        }
        for root in orderedRoots {
            let newest = rootNewest[root.id] ?? root.lastInteraction
            append(root, day: calendar.startOfDay(for: newest), pinned: root.isPinned)
        }
        // A cycle or a parent left out of `chats` would otherwise vanish.
        for chat in ordered where !emitted.contains(chat.id) {
            append(chat, day: calendar.startOfDay(for: chat.lastInteraction), pinned: chat.isPinned)
        }
        return sections
    }
}
