import Foundation
import Testing
@testable import BetterWisprCore

private struct Wave8Workspace {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    var meetings: MeetingStore { MeetingStore(directory: root.appendingPathComponent("Meetings")) }
    var settings: LocalStore { LocalStore(directory: root) }
    var server: MCPServer { MCPServer(meetings: meetings, settings: settings) }

    init() throws {
        var state = SavedState()
        state.settings.mcpServer = true
        try settings.save(state)
    }

    func call(_ tool: String, _ arguments: [String: Any]) throws -> (text: String, isError: Bool) {
        let request: [String: Any] = ["jsonrpc": "2.0", "id": 1, "method": "tools/call", "params": ["name": tool, "arguments": arguments]]
        let reply = try #require(server.reply(to: String(decoding: try JSONSerialization.data(withJSONObject: request), as: UTF8.self)))
        let object = try #require(JSONSerialization.jsonObject(with: Data(reply.utf8)) as? [String: Any])
        let result = try #require(object["result"] as? [String: Any])
        let content = try #require(result["content"] as? [[String: Any]])
        return (try #require(content.first?["text"] as? String), try #require(result["isError"] as? Bool))
    }
}

private func at(_ text: String) throws -> Date { try #require(ISO8601DateFormatter().date(from: text)) }

/// JavaScript's toISOString() adds milliseconds; the full-date fallback used to read them as the whole local day.
@Test func wave8MCPDateFiltersReadFractionalSecondsAsMoments() throws {
    let workspace = try Wave8Workspace()
    defer { try? FileManager.default.removeItem(at: workspace.root) }
    try workspace.meetings.save(Meeting(title: "Early sync", createdAt: try at("2026-10-14T08:00:00Z"), modelName: "test", language: "en"))
    try workspace.meetings.save(Meeting(title: "Late review", createdAt: try at("2026-10-14T10:00:00Z"), modelName: "test", language: "en"))

    let after = try workspace.call("list_meetings", ["from": "2026-10-14T09:00:00.000Z"])
    #expect(!after.isError)
    #expect(after.text.contains("Late review") && !after.text.contains("Early sync"))

    let before = try workspace.call("list_meetings", ["to": "2026-10-14T09:00:00.000Z"])
    #expect(!before.isError)
    #expect(before.text.contains("Early sync") && !before.text.contains("Late review"))
}

@Test func wave8MCPDateFiltersRejectDateTimesWithoutAZone() throws {
    let workspace = try Wave8Workspace()
    defer { try? FileManager.default.removeItem(at: workspace.root) }
    for text in ["2026-10-14T09:00:00", "2026-10-14 09:00"] {
        let reply = try workspace.call("search_meetings", ["query": "budget", "from": text])
        #expect(reply.isError && reply.text.hasPrefix("from must be a date"), "\(text)")
    }
    #expect(try !workspace.call("list_meetings", ["from": "2026-10-14"]).isError)
}

@Test func wave8MCPOffsetRejectsBooleans() throws {
    let workspace = try Wave8Workspace()
    defer { try? FileManager.default.removeItem(at: workspace.root) }
    for value in [true, false] {
        let reply = try workspace.call("list_meetings", ["offset": value])
        #expect(reply.isError && reply.text.hasPrefix("offset must be a whole number"), "\(value)")
    }
    #expect(try !workspace.call("list_meetings", ["offset": 0]).isError)
}

/// A corrupt or hand-edited meeting file with an enormous duration used to trap when converted to Int, ending the server.
@Test func wave8MCPListSurvivesAnOutOfRangeDuration() throws {
    let workspace = try Wave8Workspace()
    defer { try? FileManager.default.removeItem(at: workspace.root) }
    let meeting = Meeting(title: "Corrupt length", createdAt: try at("2026-10-14T08:00:00Z"), duration: 1e300, modelName: "test", language: "en")
    try workspace.meetings.save(meeting)

    let list = try workspace.call("list_meetings", [:])
    #expect(!list.isError && list.text.contains("Corrupt length") && list.text.contains("duration: 0:00:00"))
    #expect(try workspace.call("get_meeting", ["id": meeting.id.uuidString]).text.contains("title: Corrupt length"))
}
