import SwiftUI

private struct AvailableUpdateKey: EnvironmentKey {
    static let defaultValue: UpdateChecker.Update? = nil
}

extension EnvironmentValues {
    var availableUpdate: UpdateChecker.Update? {
        get { self[AvailableUpdateKey.self] }
        set { self[AvailableUpdateKey.self] = newValue }
    }
}
