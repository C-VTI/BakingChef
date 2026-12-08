# CLAUDE.md

Hinweise für KI-Agenten (Claude Code, Claude Agent in Xcode) in diesem Repo.

**Projektbeschreibung, Features, Einrichtung, Rezept-JSON-Format und Ordnerstruktur: siehe [README.md](README.md).**

@README.md

## Kurzüberblick

- SwiftUI-App für iPhone (iOS 17+) und Apple Watch (watchOS 10+), plus Widget-Extension für Live Activity / Dynamic Island
- Targets: `BakingChef` (iOS), `BakingChefWidget` (Extension), `BakingChefWatch` (watchOS), `BakingChefTests` (Unit-Tests)
- Kein Server, keine Abhängigkeiten von Drittpaketen; Benachrichtigungen lokal
- Ziel: Veröffentlichung im App Store (Developer Program aktiv) – Ablauf siehe README „Veröffentlichen“

## Build

- Das Xcode-Projekt wird mit **XcodeGen** aus `project.yml` erzeugt. Neue/umbenannte/gelöschte Dateien oder Target-Änderungen → `project.yml` anpassen bzw. `xcodegen generate` ausführen, nicht `project.pbxproj` von Hand editieren.
- Bauen z. B.: `xcodebuild -project BakingChef.xcodeproj -scheme BakingChef -destination 'generic/platform=iOS Simulator' build`
- Tests (Swift Testing, Target `BakingChefTests` in `Tests/`, kompiliert `Shared/Core` direkt ohne App-Host):
  `xcodebuild -project BakingChef.xcodeproj -scheme BakingChef -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test`
- Änderungen an `Shared/Core` mit Tests absichern; eingebaute Rezepte werden automatisch auf gültiges JSON und `en`/`de` geprüft.

## Konventionen

- Plattformunabhängige Logik (Modell, Zeitplan `BakeSession`, Sync) gehört nach `Shared/Core`, nicht in die App-Targets.
- UI-Texte: Englisch als Quellstring im Code, deutsche Übersetzung in `Shared/Resources/Localizable.xcstrings` ergänzen. Neue Texte immer in beiden Sprachen.
- Rezepttexte sind mehrsprachig (`LocalizedText`: String oder `{ "en": …, "de": … }`); eingebaute Rezepte in `Recipes/` immer mit `en` und `de`.
- Bei neuen oder geänderten Features die Feature-Liste in der README.md nachführen – und die Store-Beschreibung in `AppStore/metadata.md` (en + de, Längenlimits beachten).
- Barrierefreiheit: Textstile statt fester Schriftgrössen (sonst `@ScaledMetric`); Bedienelemente ohne Text und reine Status-Symbole brauchen ein VoiceOver-Label bzw. `.accessibilityHidden(true)`. Im iPhone-UI für Status `Color.warning` / `.overdue` / `.paused` / `.done` (`StatusColors.swift`) statt `.orange` / `.red` / `.blue` / `.green` – die Systemfarben sind im hellen Modus zu kontrastarm.
- Datenschutz: Die App erhebt keine Daten. Kommen Netzwerk, Drittcode oder weitere „Required Reason“-APIs (z. B. Dateidaten, Systemlaufzeit) dazu → `BakingChef/PrivacyInfo.xcprivacy`, `docs/privacy.md` und die Angaben in App Store Connect anpassen.

## Git

- Commit-Messages auf Deutsch, kurz und beschreibend (siehe `git log`).
- Vor dem Committen fragen; bei Zustimmung **committen und pushen** in einem Schritt.
