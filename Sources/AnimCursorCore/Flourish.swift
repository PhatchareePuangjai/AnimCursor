import CoreGraphics

/// Motion the app adds when a character has no drawing of its own for a mood.
/// This is what makes a single PNG feel alive.
public struct Flourish: Equatable, Sendable {
    /// Upward offset as a fraction of the character's size.
    public var lift = 0.0
    /// Counterclockwise, in radians.
    public var rotation = 0.0
    public var scaleX = 1.0
    public var scaleY = 1.0

    public static let none = Flourish()

    public init(lift: Double = 0, rotation: Double = 0, scaleX: Double = 1, scaleY: Double = 1) {
        self.lift = lift
        self.rotation = rotation
        self.scaleX = scaleX
        self.scaleY = scaleY
    }

    /// `time` is seconds since the mood began. Every mood starts at rest so changes do not jump.
    public init(mood: Mood, time: Double) {
        self.init()
        func squash(_ amount: Double) {
            scaleX = 1 + amount
            scaleY = 1 - amount
        }
        switch mood {
        case .idle:
            lift = 0.02 * sin(time * 2.4)
            squash(0.02 * sin(time * 2.4))
        case .walk:
            lift = 0.09 * abs(sin(time * 9))
            squash(-0.05 * abs(sin(time * 9)))
        case .press:
            squash(0.2 * sin(min(time / 0.4, 1) * .pi))
        case .wave:
            lift = 0.10 * abs(sin(time * 6.5))
            rotation = 0.16 * sin(time * 6.5)
        case .drag:
            rotation = 0.2 * sin(time * 8)
        case .scroll:
            lift = 0.14 * abs(sin(time * 10))
        case .sleep:
            rotation = -0.25 * min(time, 1)
            squash(0.04 * sin(time * 1.6))
        case .dizzy:
            rotation = time * 7
        }
    }
}
