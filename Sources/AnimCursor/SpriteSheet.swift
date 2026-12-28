import AnimCursorCore
import AppKit
import ImageIO

/// One decoded animation, laid out as a grid of equal cells.
struct SpriteSheet {
    static let largestSide = 16384
    static let largestCell = 512

    let image: CGImage
    /// Frames of one view.
    let frames: Int
    let directions: Int
    let columns: Int
    let rows: Int
    let fps: Double

    var cell: CGSize {
        CGSize(width: Double(image.width) / Double(columns), height: Double(image.height) / Double(rows))
    }

    init(_ animation: Manifest.Animation, in directory: URL) throws {
        let url = directory.appendingPathComponent(animation.file)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil), CGImageSourceGetCount(source) > 0 else {
            throw PackError("\(animation.file) is missing or is not an image.")
        }
        if let frames = animation.frames {
            try self.init(sheet: source, frames: frames, directions: animation.directions ?? 1, columns: animation.columns ?? frames, fps: animation.fps ?? 24, file: animation.file)
        } else {
            try self.init(movie: source, fps: animation.fps, file: animation.file)
        }
    }

    private init(sheet source: CGImageSource, frames: Int, directions: Int, columns: Int, fps: Double, file: String) throws {
        let cells = frames * directions
        let columns = min(columns, cells)
        let rows = (cells + columns - 1) / columns
        let (width, height) = try Self.size(of: source, file: file)
        guard width <= Self.largestSide, height <= Self.largestSide else {
            throw PackError("\(file) is \(width) × \(height) pixels. The limit is \(Self.largestSide) on each side.")
        }
        guard width % columns == 0, height % rows == 0 else {
            throw PackError("\(file) is \(width) × \(height) pixels, which does not divide into \(columns) columns and \(rows) rows.")
        }
        guard let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              let decoded = Self.draw(width: width, height: height, { $0.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height)) })
        else { throw PackError("\(file) could not be decoded.") }
        self.image = decoded
        self.frames = frames
        self.directions = directions
        self.columns = columns
        self.rows = rows
        self.fps = fps
    }

    /// A still image, GIF or APNG. Frames are packed into a sheet.
    private init(movie source: CGImageSource, fps: Double?, file: String) throws {
        let count = CGImageSourceGetCount(source)
        guard count <= 300 else { throw PackError("\(file) has \(count) frames. The limit is 300.") }
        let (width, height) = try Self.size(of: source, file: file)
        let shrink = min(1, Double(Self.largestCell) / Double(max(width, height)))
        let w = max(1, Int(Double(width) * shrink)), h = max(1, Int(Double(height) * shrink))
        let columns = min(count, Self.largestSide / w), rows = (count + columns - 1) / columns
        let options = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: max(w, h),
        ] as CFDictionary
        let sheet = Self.draw(width: w * columns, height: h * rows) { context in
            context.interpolationQuality = .high
            for i in 0..<count {
                guard let frame = CGImageSourceCreateThumbnailAtIndex(source, i, options) else { continue }
                context.draw(frame, in: CGRect(x: i % columns * w, y: (rows - 1 - i / columns) * h, width: w, height: h))
            }
        }
        guard let sheet else { throw PackError("\(file) could not be decoded.") }
        self.image = sheet
        self.frames = count
        self.directions = 1
        self.columns = columns
        self.rows = rows
        self.fps = fps ?? Self.averageRate(source, count: count)
    }

    /// The cell to show. `yaw` picks the view: 0 faces right, a quarter turn faces the viewer.
    func cell(at time: Double, looping: Bool, yaw: Double = 0) -> Int {
        let index = Int(max(0, time) * fps)
        let view = Int((yaw / (2 * .pi) * Double(directions)).rounded()) % directions
        return (view + directions) % directions * frames + (looping ? index % frames : min(index, frames - 1))
    }

    /// In Core Animation's unit space, where y points up.
    func contentsRect(_ cell: Int) -> CGRect {
        let w = 1 / Double(columns), h = 1 / Double(rows)
        return CGRect(x: Double(cell % columns) * w, y: 1 - Double(cell / columns + 1) * h, width: w, height: h)
    }

    func cropped(_ index: Int) -> CGImage? {
        image.cropping(to: CGRect(origin: CGPoint(x: Double(index % columns) * cell.width, y: Double(index / columns) * cell.height), size: cell))
    }

    private static func size(of source: CGImageSource, file: String) throws -> (Int, Int) {
        guard let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = info[kCGImagePropertyPixelWidth] as? Int, let height = info[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0
        else { throw PackError("\(file) could not be decoded.") }
        let turned = (info[kCGImagePropertyOrientation] as? Int ?? 1) >= 5
        return turned ? (height, width) : (width, height)
    }

    /// Decodes up front. Otherwise the first frame of each mood would stutter.
    private static func draw(width: Int, height: Int, _ body: (CGContext) -> Void) -> CGImage? {
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        ) else { return nil }
        body(context)
        return context.makeImage()
    }

    private static func averageRate(_ source: CGImageSource, count: Int) -> Double {
        guard count > 1 else { return 1 }
        let total = (0..<count).reduce(0.0) { sum, i in
            let info = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [CFString: Any]
            let gif = info?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let png = info?[kCGImagePropertyPNGDictionary] as? [CFString: Any]
            let delay = gif?[kCGImagePropertyGIFUnclampedDelayTime] ?? png?[kCGImagePropertyAPNGUnclampedDelayTime]
            return sum + max((delay as? Double) ?? 0.1, 0.01)
        }
        return Double(count) / total
    }
}

/// A character the user added, with every animation decoded.
struct SpriteCharacter {
    let pack: Pack
    private let sheets: [Mood: SpriteSheet]

    init(pack: Pack) throws {
        self.pack = pack
        var byFile: [Manifest.Animation: SpriteSheet] = [:]
        var sheets: [Mood: SpriteSheet] = [:]
        for mood in Mood.allCases {
            let animation = pack.animation(for: mood)
            let sheet = try byFile[animation] ?? SpriteSheet(animation, in: pack.directory)
            byFile[animation] = sheet
            sheets[mood] = sheet
        }
        self.sheets = sheets
    }

    func sheet(for mood: Mood) -> SpriteSheet { sheets[mood]! }

    func flourish(for mood: Mood, time: Double) -> Flourish {
        pack.draws(mood) && sheet(for: mood).frames > 1 ? .none : Flourish(mood: mood, time: time)
    }
}
