import AnimCursorCore

/// The characters that ship with the app. Raw values are saved in preferences.
/// The order matches `Character` in the shader.
public enum Toy: String, CaseIterable, Sendable {
    case mochi, snow, anya, biscuit, moji, puff, twinkle

    public var name: String { rawValue.capitalized }

    public var shape: Shape {
        switch self {
        case .mochi, .snow, .anya, .moji: .cat
        case .biscuit: .dog
        case .puff: .cloud
        case .twinkle: .star
        }
    }
}

public enum Look: String, CaseIterable, Sendable {
    case softToy, cartoon
}
