import Foundation
import Testing
@testable import AnimCursorCore

@Suite struct PackTests {
    private func pack(_ json: String) throws -> Pack {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).animcursor")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try Data(json.utf8).write(to: directory.appendingPathComponent("pack.json"))
        return try Pack(directory: directory)
    }

    @Test func smallestPackUsesIdleForEveryMood() throws {
        let star = try pack(#"{"format": 1, "name": "Star", "animations": {"idle": {"file": "star.png"}}}"#)
        for mood in Mood.allCases { #expect(star.animation(for: mood).file == "star.png") }
        #expect(!star.flips)
    }

    @Test(arguments: [
        (#"{"format": 2, "name": "x", "animations": {"idle": {"file": "a.png"}}}"#, "format 2"),
        (#"{"format": 1, "name": "x", "animations": {"walk": {"file": "a.png"}}}"#, "idle"),
        (#"{"format": 1, "name": "x", "animations": {"idle": {"file": "a.png"}, "run": {"file": "a.png"}}}"#, "run"),
        (#"{"format": 1, "name": "x", "animations": {"idle": {"file": "../../secret.png"}}}"#, "inside the character folder"),
        (#"{"format": 1, "name": "x", "animations": {"idle": {"file": "a.png", "frames": 0}}}"#, "frames"),
        (#"{"format": 1, "name": "x", "animations": {"idle": {"file": "a.png", "frames": 2, "directions": 3}}}"#, "directions"),
        (#"{"format": 1, "name": "x", "animations": {"idle": {"file": "a.gif", "directions": 8}}}"#, "sprite sheet"),
        (#"{"format": 1, "animations": {"idle": {"file": "a.png"}}}"#, "name"),
        ("not json", "not valid JSON"),
    ])
    func rejectsBadPacksWithAUsefulMessage(json: String, mentions: String) {
        do {
            _ = try pack(json)
            Issue.record("accepted \(json)")
        } catch {
            #expect(error.localizedDescription.contains(mentions))
        }
    }

    @Test func examplePacksAreValid() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let folders = try FileManager.default.contentsOfDirectory(at: root.appendingPathComponent("Examples"), includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == Pack.fileExtension }
        #expect(!folders.isEmpty)
        for folder in folders {
            let pack = try Pack(directory: folder)
            for mood in Mood.allCases {
                #expect(FileManager.default.fileExists(atPath: folder.appendingPathComponent(pack.animation(for: mood).file).path))
            }
        }
    }
}
