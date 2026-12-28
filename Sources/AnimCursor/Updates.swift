import Combine
import Sparkle

/// Sparkle asks the user before it checks for the first time.
/// Builds without an update key, such as local ones, have no updates at all.
@MainActor
final class Updates: ObservableObject {
    private let controller: SPUStandardUpdaterController?

    init() {
        let key = Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") as? String
        controller = key == nil ? nil : SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
    }

    var isAvailable: Bool { controller != nil }

    var checksAutomatically: Bool {
        get { controller?.updater.automaticallyChecksForUpdates ?? false }
        set {
            objectWillChange.send()
            controller?.updater.automaticallyChecksForUpdates = newValue
        }
    }

    func check() { controller?.checkForUpdates(nil) }
}
