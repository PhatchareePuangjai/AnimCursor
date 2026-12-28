import AnimCursorCore
import AnimCursorToys
import AppKit
import UniformTypeIdentifiers

/// The built-in toys plus the characters the user added.
@MainActor
final class CharacterLibrary: ObservableObject {
    enum Entry: Identifiable, Equatable {
        case toy(Toy)
        case pack(Pack)

        var id: String {
            switch self {
            case .toy(let toy): toy.rawValue
            case .pack(let pack): "sprites/" + pack.id
            }
        }

        var name: String {
            switch self {
            case .toy(let toy): toy.name
            case .pack(let pack): pack.name
            }
        }
    }

    static let importable: [UTType] = [.png, .gif, UTType(filenameExtension: Pack.fileExtension, conformingTo: .package) ?? .package]

    @Published private(set) var entries: [Entry] = []

    private let folder = URL.applicationSupportDirectory.appendingPathComponent("AnimCursor/Characters", isDirectory: true)

    init() { reload() }

    func reload() {
        entries = Toy.allCases.map(Entry.toy) + packs().map(Entry.pack)
    }

    /// Nil when the character no longer exists.
    func actor(id: String) throws -> Actor? {
        switch entries.first(where: { $0.id == id }) {
        case .toy(let toy): .toy(toy)
        case .pack(let pack): .sprite(try SpriteCharacter(pack: pack))
        case nil: nil
        }
    }

    func remove(_ pack: Pack) throws {
        try FileManager.default.trashItem(at: pack.directory, resultingItemURL: nil)
        reload()
    }

    /// Copies a character folder, or wraps a single image in a new one. Returns the new entry's id.
    /// Adding a character again replaces the old copy.
    func add(_ url: URL) throws -> String {
        let files = FileManager.default
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        let staging = try files.url(for: .itemReplacementDirectory, in: .userDomainMask, appropriateFor: folder, create: true)
        defer { try? files.removeItem(at: staging) }

        let name = url.deletingPathExtension().lastPathComponent
        let draft = staging.appendingPathComponent("\(name).\(Pack.fileExtension)", isDirectory: true)
        if url.pathExtension.lowercased() == Pack.fileExtension {
            try files.copyItem(at: url, to: draft)
        } else {
            guard let type = UTType(filenameExtension: url.pathExtension), type.conforms(to: .png) || type.conforms(to: .gif) else {
                throw PackError("AnimCursor can add PNG images, GIFs and .animcursor folders.")
            }
            try files.createDirectory(at: draft, withIntermediateDirectories: true)
            let image = "idle.\(url.pathExtension.lowercased())"
            try files.copyItem(at: url, to: draft.appendingPathComponent(image))
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(Manifest(name: name, image: image)).write(to: draft.appendingPathComponent("pack.json"))
        }
        // Decode everything now, so a broken character is refused instead of saved.
        _ = try SpriteCharacter(pack: Pack(directory: draft))

        let destination = folder.appendingPathComponent(draft.lastPathComponent, isDirectory: true)
        if files.fileExists(atPath: destination.path) { try files.trashItem(at: destination, resultingItemURL: nil) }
        try files.moveItem(at: draft, to: destination)
        reload()
        return Entry.pack(try Pack(directory: destination)).id
    }

    private func packs() -> [Pack] {
        let folders = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        return folders
            .filter { $0.pathExtension == Pack.fileExtension }
            .compactMap { folder in
                do { return try Pack(directory: folder) } catch {
                    NSLog("Skipped %@: %@", folder.lastPathComponent, error.localizedDescription)
                    return nil
                }
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
