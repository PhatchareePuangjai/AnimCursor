import Foundation

/// The contents of `pack.json`. See docs/CHARACTERS.md.
public struct Manifest: Codable, Equatable, Sendable {
    public struct Animation: Codable, Hashable, Sendable {
        public var file: String
        /// Number of cells in a sprite sheet. Leave out for a still image, GIF or APNG.
        public var frames: Int?
        /// Cells per row. Leave out when the sheet is a single row.
        public var columns: Int?
        public var fps: Double?
        /// Views of the same animation: 4 or 8, a quarter or an eighth of a turn apart.
        /// The sheet holds all frames facing right, then all frames of the next view, turning toward the viewer.
        public var directions: Int?

        init(file: String) { self.file = file }
    }

    public var format: Int
    public var name: String
    public var author: String?
    public var license: String?
    /// Mirror the artwork when moving left. The artwork itself faces right.
    public var flips: Bool?
    public var animations: [String: Animation]

    /// The manifest for a character made from one image.
    public init(name: String, image: String) {
        format = 1
        self.name = name
        animations = ["idle": Animation(file: image)]
    }
}

public struct PackError: LocalizedError, Equatable {
    public let errorDescription: String?
    public init(_ message: String) { errorDescription = message }
}

/// A character whose manifest has been checked. Images are decoded later, by the app.
public struct Pack: Identifiable, Equatable, Sendable {
    public static let fileExtension = "animcursor"

    public let directory: URL
    public let name: String
    public let author: String?
    public let flips: Bool
    private let idle: Manifest.Animation
    private let animations: [Mood: Manifest.Animation]

    public var id: String { directory.deletingPathExtension().lastPathComponent }

    public init(directory: URL) throws {
        let file = directory.appendingPathComponent("pack.json")
        guard let data = try? Data(contentsOf: file) else {
            throw PackError("\(directory.lastPathComponent) has no pack.json.")
        }
        let manifest: Manifest
        do {
            manifest = try JSONDecoder().decode(Manifest.self, from: data)
        } catch {
            throw PackError("pack.json could not be read: \(Self.explain(error))")
        }
        try self.init(manifest: manifest, directory: directory)
    }

    public init(manifest: Manifest, directory: URL) throws {
        guard manifest.format == 1 else {
            throw PackError("This character uses format \(manifest.format). This version of AnimCursor reads format 1.")
        }
        var animations: [Mood: Manifest.Animation] = [:]
        for (key, animation) in manifest.animations {
            guard let mood = Mood(rawValue: key) else {
                let known = Mood.allCases.map(\.rawValue).joined(separator: ", ")
                throw PackError("\"\(key)\" is not an animation name. Use one of: \(known).")
            }
            try Self.check(animation, key: key)
            animations[mood] = animation
        }
        guard let idle = animations[.idle] else {
            throw PackError("The character needs an \"idle\" animation.")
        }
        self.directory = directory
        self.name = manifest.name
        self.author = manifest.author
        self.flips = manifest.flips ?? false
        self.idle = idle
        self.animations = animations
    }

    public func draws(_ mood: Mood) -> Bool { animations[mood] != nil }

    /// Moods the character does not draw use idle.
    public func animation(for mood: Mood) -> Manifest.Animation {
        animations[mood] ?? idle
    }

    private static func check(_ animation: Manifest.Animation, key: String) throws {
        let file = animation.file
        guard !file.isEmpty, !file.contains("/"), file != "..", file != "." else {
            throw PackError("\(key): \"file\" must be the name of an image inside the character folder.")
        }
        if let frames = animation.frames, !(1...1000).contains(frames) {
            throw PackError("\(key): \"frames\" must be between 1 and 1000.")
        }
        if let columns = animation.columns, !(1...1000).contains(columns) {
            throw PackError("\(key): \"columns\" must be between 1 and 1000.")
        }
        if let directions = animation.directions {
            guard [1, 4, 8].contains(directions) else { throw PackError("\(key): \"directions\" must be 1, 4 or 8.") }
            guard directions == 1 || animation.frames != nil else { throw PackError("\(key): \"directions\" needs a sprite sheet with \"frames\".") }
        }
        if let fps = animation.fps, !(1...120).contains(fps) {
            throw PackError("\(key): \"fps\" must be between 1 and 120.")
        }
    }

    private static func explain(_ error: Error) -> String {
        switch error {
        case DecodingError.keyNotFound(let key, _): "\"\(key.stringValue)\" is missing."
        case DecodingError.typeMismatch(_, let context), DecodingError.valueNotFound(_, let context):
            "\"\(context.codingPath.map(\.stringValue).joined(separator: "."))\" has the wrong type."
        default: "it is not valid JSON."
        }
    }
}
