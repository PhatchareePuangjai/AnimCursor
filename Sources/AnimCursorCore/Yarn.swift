import CoreGraphics
import simd

/// A ball that rolls, bounces off the edges of the screen and leaves its thread behind.
public struct Yarn: Sendable {
    public static let radius = 24.0

    public internal(set) var x: Double
    public internal(set) var y: Double
    /// Height above the desk.
    public private(set) var z = 120.0
    public private(set) var orientation = simd_quatd(angle: 0, axis: [1, 0, 0])
    public private(set) var thread: [CGPoint]
    public private(set) var age = 0.0
    var velocity: CGVector
    private var rise = 0.0

    public init(x: Double, y: Double, velocity: CGVector) {
        self.x = x
        self.y = y
        self.velocity = velocity
        thread = [CGPoint(x: x, y: y)]
    }

    public var center: CGPoint { CGPoint(x: x, y: y - Self.radius - z) }

    mutating func hit(angle: Double, power: Double) {
        velocity.dx += cos(angle) * power
        velocity.dy += sin(angle) * power * 0.7
        rise = max(rise, power * 0.35)
    }

    /// The pointer knocks the ball along.
    mutating func bump(by hand: CGVector) {
        let speed = hypot(hand.dx, hand.dy)
        guard speed > 90 else { return }
        let scale = min(1, 900 / speed)
        velocity = CGVector(dx: hand.dx * scale, dy: hand.dy * scale)
        rise = max(rise, 120)
    }

    mutating func step(bounds: CGRect, dt: Double) {
        age += dt
        rise -= 1500 * dt
        z += rise * dt
        if z < 0 {
            z = 0
            rise = rise < -90 ? -rise * 0.45 : 0
        }
        let friction = exp(-dt * (z > 0 ? 0.3 : 1.15))
        velocity.dx *= friction
        velocity.dy *= friction
        if hypot(velocity.dx, velocity.dy) < 6 { velocity = .zero }

        let from = CGPoint(x: x, y: y)
        x += velocity.dx * dt
        y += velocity.dy * dt
        let room = bounds.insetBy(dx: Self.radius, dy: 0)
        if x < room.minX || x > room.maxX { velocity.dx *= -0.8 }
        if y < bounds.minY + 60 || y > bounds.maxY - 6 { velocity.dy *= -0.8 }
        x = min(max(x, room.minX), room.maxX)
        y = min(max(y, bounds.minY + 60), bounds.maxY - 6)

        let dx = x - from.x, dy = y - from.y, distance = hypot(dx, dy)
        if distance > 0 {
            // Screen y points down, so rolling down the screen turns toward the viewer.
            let roll = simd_quatd(angle: distance / Self.radius, axis: [dy / distance, dx / distance, 0])
            orientation = simd_normalize(roll * orientation)
        }
        if let last = thread.last, hypot(x - last.x, y - last.y) > 9 {
            thread.append(CGPoint(x: x, y: y))
            if thread.count > 90 { thread.removeFirst() }
        }
    }
}
