import Foundation

#if os(watchOS)
import WatchKit

enum Haptics {
    static func tap() { WKInterfaceDevice.current().play(.click) }
    static func start() { WKInterfaceDevice.current().play(.start) }
    static func success() { WKInterfaceDevice.current().play(.success) }
    static func stop() { WKInterfaceDevice.current().play(.stop) }
}
#else
import UIKit

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func start() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func stop() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
#endif
