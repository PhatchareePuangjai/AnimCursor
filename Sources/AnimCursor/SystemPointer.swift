import AppKit

/// Hides the system pointer everywhere, not only while this app is frontmost.
///
/// macOS has no public API for that. The private window server property
/// `SetsCursorInBackground` lifts the restriction on `CGDisplayHideCursor`.
/// Symbols are looked up at run time, so if Apple removes them `isSupported`
/// is false and the character walks beside the pointer. The window server shows
/// the pointer again when this process ends, however it ends.
@MainActor
final class SystemPointer {
    private typealias MainConnection = @convention(c) () -> Int32
    private typealias SetProperty = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32
    private typealias IsVisible = @convention(c) () -> Int32

    let isSupported: Bool
    private let isVisible: IsVisible?
    private var hides = 0

    init() {
        let everywhere = UnsafeMutableRawPointer(bitPattern: -2) // RTLD_DEFAULT
        func find<T>(_ name: String, as type: T.Type) -> T? {
            dlsym(everywhere, name).map { unsafeBitCast($0, to: type) }
        }
        isVisible = find("CGCursorIsVisible", as: IsVisible.self)
        if let connection = find("CGSMainConnectionID", as: MainConnection.self),
           let set = find("CGSSetConnectionProperty", as: SetProperty.self), isVisible != nil {
            isSupported = set(connection(), connection(), "SetsCursorInBackground" as CFString, kCFBooleanTrue) == 0
        } else {
            isSupported = false
        }
    }

    /// Safe to call every frame. Hides again if something else revealed the pointer.
    func hide() {
        guard isSupported, isVisible?() != 0 else { return }
        if CGDisplayHideCursor(CGMainDisplayID()) == .success { hides += 1 }
    }

    /// Hides are counted by the window server, so each one needs its own show.
    func show() {
        while hides > 0 {
            CGDisplayShowCursor(CGMainDisplayID())
            hides -= 1
        }
    }
}
