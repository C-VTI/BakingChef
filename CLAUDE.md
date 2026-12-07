# CLAUDE.md

Hinweise für KI-Agenten (Claude Code, Claude Agent in Xcode) in diesem Repo.

**Projektbeschreibung, Features, Einrichtung, Rezept-JSON-Format und Ordnerstruktur: siehe [README.md](README.md).**

@README.md

## Kurzüberblick

- SwiftUI-App für iPhone (iOS 17+) und Apple Watch (watchOS 10+), plus Widget-Extension für Live Activity / Dynamic Island
- Targets: `BakingChef` (iOS), `BakingChefWidget` (Extension), `BakingChefWatch` (watchOS)
- Kein Server, keine Abhängigkeiten von Drittpaketen; Benachrichtigungen lokal

## Build

- Das Xcode-Projekt wird mit **XcodeGen** aus `project.yml` erzeugt. Neue/umbenannte/gelöschte Dateien oder Target-Änderungen → `project.yml` anpassen bzw. `xcodegen generate` ausführen, nicht `project.pbxproj` von Hand editieren.
- Bauen z. B.: `xcodebuild -project BakingChef.xcodeproj -scheme BakingChef -destination 'generic/platform=iOS Simulator' build`
- Es gibt (noch) keine Test-Targets.

## Konventionen

- Plattformunabhängige Logik (Modell, Zeitplan `BakeSession`, Sync) gehört nach `Shared/Core`, nicht in die App-Targets.
- UI-Texte: Englisch als Quellstring im Code, deutsche Übersetzung in `Shared/Resources/Localizable.xcstrings` ergänzen. Neue Texte immer in beiden Sprachen.
- Rezepttexte sind mehrsprachig (`LocalizedText`: String oder `{ "en": …, "de": … }`); eingebaute Rezepte in `Recipes/` immer mit `en` und `de`.
- Bei neuen oder geänderten Features die Feature-Liste in der README.md nachführen.

## Git

- Commit-Messages auf Deutsch, kurz und beschreibend (siehe `git log`).
- Vor dem Committen fragen; bei Zustimmung **committen und pushen** in einem Schritt.
