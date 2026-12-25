import SwiftUI

@main
struct KraftDehnenWatchApp: App {
    init() {
        // Auf der Watch sind Sprachansagen standardmäßig aus (hörbar nur z. B. über Bluetooth-Kopfhörer).
        UserDefaults.standard.register(defaults: ["voiceEnabled": false])
        WatchConnectivityManager.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            WatchHomeView()
        }
    }
}
