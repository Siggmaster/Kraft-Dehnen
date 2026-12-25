# Kraft + Dehnen (v0.4, SwiftUI / SwiftData)

iOS-App mit Apple-Watch-App. 54 Übungen (Kraft, Yoga, Dehnen, Mobility), Tagesplan, freies Training,
Trainingsplayer, adaptiver Trainer, Fortschrittsdiagramme, **Sprachansagen**, **Apple Health** und **Apple Watch**.

## Aufbau
- `KraftDehnen/`      iPhone-App
- `KraftDehnenWatch/` Watch-App (watchOS 10)
- `Shared/`           gemeinsamer Code (Übungen, Planer, Trainingsablauf, Sprache, Haptik)
- `KraftDehnen.entitlements`, `KraftDehnenWatch.entitlements`  HealthKit
- `Watch-Info.plist`  Watch: Workout im Hintergrund

## In Xcode einrichten
1. `KraftDehnen.xcodeproj` öffnen (Xcode 16 oder neuer).
2. **Bundle-ID ändern:** Projekt (blaues Symbol) → PROJECT „KraftDehnen“ → Build Settings → `APP_BUNDLE_ID` suchen →
   Wert auf eine eigene ID setzen (z. B. `de.schmidt.kraftdehnen`). Die Watch-App leitet ihre ID davon ab
   (`<ID>.watchkitapp`). Das Feld „Bundle Identifier“ in den Targets nicht überschreiben.
3. Für **beide** Targets (KraftDehnen und KraftDehnenWatch) unter Signing & Capabilities das Team wählen.
   Die Capability HealthKit erscheint durch die Entitlements-Dateien automatisch.
4. Schema „KraftDehnen“ wählen, iPhone als Ziel, ▶ drücken. Die Watch-App wird mit installiert
   (Watch-App-Einstellungen auf dem iPhone: „Auf Apple Watch installieren“).

## Funktionen
- **Sprachansagen:** Übung, Satz, Ziel, Pause, Halbzeit, Countdown 3-2-1. Andere Audioquellen
  (z. B. Internetradio) werden nur leiser gestellt und nicht angehalten. Einstellungen über das Zahnrad.
- **Apple Health:** Training wird als Workout gespeichert (Art je nach Schwerpunkt, Start, Dauer).
- **Apple Watch:** Tagesplan kommt automatisch vom iPhone, im Tab „Training“ manuell. Die Watch startet eine echte
  Workout-Sitzung (Herzfrequenz, Kalorien, Haptik, Wiederholungen mit der Krone) und schickt die Ergebnisse
  zurück ans iPhone (Verlauf, Serie, adaptive Ziele).

## Hinweise
- Ohne Xcode erzeugt und nicht kompiliert. Bei Buildfehlern bitte den Fehlertext melden.
- Noch nicht enthalten: Übungsanimationen (SF Symbols als Platzhalter).
