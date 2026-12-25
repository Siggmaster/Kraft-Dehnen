# Kraft + Dehnen (v0.1)

Native iOS-App (SwiftUI, SwiftData, Swift Charts) für Eigengewichtstraining, Yoga, Dehnen und Mobility.

## Inhalt v0.1
- 4 Tabs: Heute, Training, Übungen, Fortschritt
- 54 Übungen (Kraft, Yoga, Dehnen, Mobility) mit Ausführung, häufigen Fehlern und Varianten
- Tagestraining und frei wählbares Training (Schwerpunkt + 15/30/45 Min.)
- Trainingsplayer: Wiederholungszähler, Countdown bei Zeitübungen, Pausen, Haptik, Bildschirm bleibt an
- Einfacher adaptiver Trainer: Ziel steigt bzw. sinkt nach dem Training
- Fortschritt: Verlauf des besten Satzes pro Übung (Swift Charts), Trainingsserie, Wochenminuten
- Daten bleiben gespeichert (SwiftData)

## Noch nicht enthalten
Übungsanimationen/-grafiken (aktuell SF Symbols als Platzhalter), Apple Health, Sprachansagen, Apple Watch.

## Starten
1. `KraftDehnen.xcodeproj` in Xcode öffnen
2. Target „KraftDehnen“ > Signing & Capabilities: Team auswählen, ggf. Bundle Identifier ändern (aktuell `com.example.KraftDehnen`)
3. Ziel (Simulator oder iPhone) wählen und ▶ drücken

Voraussetzung: Xcode 16 oder neuer, iOS 18.0 oder neuer.
