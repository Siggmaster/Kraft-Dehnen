import SwiftUI
import WatchConnectivity

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @AppStorage("voiceEnabled") private var voiceEnabled = true
    @AppStorage("voiceCountdown") private var voiceCountdown = true
    @AppStorage("healthEnabled") private var healthEnabled = true

    @ObservedObject private var connectivity = PhoneConnectivity.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Sprachansagen", isOn: $voiceEnabled)
                    Toggle("Countdown 3 – 2 – 1 ansagen", isOn: $voiceCountdown)
                        .disabled(!voiceEnabled)
                    Button("Ansage testen") {
                        SpeechCoach.shared.speak("Kniebeugen. Satz 1 von 3. 15 Wiederholungen.", interrupt: true)
                    }
                    .disabled(!voiceEnabled)
                } header: {
                    Text("Sprache")
                } footer: {
                    Text("Läuft im Hintergrund Musik oder Internetradio, wird sie während der Ansage nur leiser gestellt und nicht angehalten.")
                }

                Section {
                    Toggle("Trainings in Apple Health speichern", isOn: $healthEnabled)
                    if HealthRecorder.shared.isAvailable {
                        Button("Zugriff auf Apple Health anfordern") {
                            Task { _ = await HealthRecorder.shared.requestAuthorization() }
                        }
                    } else {
                        Text("Apple Health ist auf diesem Gerät nicht verfügbar.")
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("Apple Health")
                } footer: {
                    Text("Gespeichert werden Art, Start und Dauer des Trainings. Herzfrequenz und Kalorien kommen nur von der Apple Watch.")
                }

                Section {
                    LabeledContent("Watch gekoppelt", value: connectivity.watchPaired ? "Ja" : "Nein")
                    LabeledContent("Watch-App installiert", value: connectivity.watchInstalled ? "Ja" : "Nein")
                } header: {
                    Text("Apple Watch")
                } footer: {
                    Text("Der Tagesplan wird automatisch an die Watch gesendet. Im Tab „Training“ können Sie den gewählten Plan manuell senden.")
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}
