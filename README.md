# BakingChef 🍞

Back-Zeitplan als abhakbare Taskliste mit Erinnerungen – für iPhone und Apple Watch.

- **Rezepte** als JSON (eingebaut: *Sauerteig Brot*, *Pizzateig*, *Anstellgut auffrischen* – jeweils Englisch + Deutsch), eigene per „Importieren“
- **Rezept-Editor** in der App: neues Rezept mit „+“, bestehendes über „Bearbeiten“ (Name, Beschreibung, Schritte sortieren/löschen, Dauer, Wartezeit, Zutaten, Erinnerung). Oben im Editor wählt man die Sprache (Englisch / Deutsch); Texte werden pro Sprache bearbeitet, fehlende Übersetzungen sind orange markiert (der graue Platzhalter zeigt den Text, den die App sonst anzeigt). Mengen, Zeiten und Reihenfolge gelten für alle Sprachen. Beim Sichern werden Texte, die in allen Sprachen gleich sind, zu einem einfachen String zusammengefasst. Ein bearbeitetes eingebautes Rezept lässt sich auf das Original zurücksetzen
- **Export** als JSON-Datei (einzelnes Rezept in der Detailansicht, alle in der Rezeptliste) über das Teilen-Menü: „In Dateien sichern“, AirDrop, … – wieder importierbar
- **Menge** mit Multiplikator (0.5er-Schritte)
- **Teiglinge** (z. B. Pizza à 200 g): Bei Rezepten mit `portion` wählt man die Anzahl Stück statt des Multiplikators; alle Mengen skalieren mit. Zur Kontrolle wird das Teiggewicht (Zutaten in g/ml/kg/l, 1 ml = 1 g) und die daraus berechnete Stückzahl angezeigt. Im Editor unter „In Stücke aufteilen“
- **Start jetzt** → Zeitplan wird vorwärts berechnet (Bearbeitungsdauer + Wartezeit pro Schritt)
- **Mehrere Backvorgänge parallel** (z. B. Brot und Pizzateig): Die Startseite bleibt die Rezeptliste, darüber zeigt „Läuft“ alle laufenden Backvorgänge mit nächstem Schritt und Countdown (der fällige zuoberst); Antippen öffnet den Backvorgang. Dasselbe Rezept zweimal heisst „… (2)“ – oder man gibt eine **Bezeichnung** ein (z. B. „Dinkel“ / „Roggen“ → „Sauerteig Brot · Dinkel“): beim Start in der Rezeptansicht oder später in der Backansicht über ✏️ „Umbenennen“. Pause, Zeit anpassen und Beenden gelten pro Backvorgang
- **Wartezeit startet mit „Erledigt“**: der nächste Schritt ist fällig um „erledigt + Wartezeit“. Spätere Schritte und „Fertig ca.“ sind eine Prognose, die sich automatisch nachführt, wenn ein Schritt länger dauert
- **Abhaken** eines Schritts hakt alle davor mit ab (Überspringen); Tippen auf einen erledigten Schritt springt dorthin zurück und öffnet ihn samt allen folgenden wieder
- **Benachrichtigungen** (lokal, kein Server) für den nächsten Schritt jedes Backvorgangs (Rezeptname als Untertitel): 5 min vorher, bei Fälligkeit (mit Knopf „Erledigt ✓“); „Fertig“, sobald alles abgehakt ist. Optional pro Schritt eine eigene Erinnerung (z. B. Ofen vorheizen) – gemäss Prognose, wird bei jeder Änderung neu geplant. Die Erlaubnis wird erst beim ersten „Start jetzt“ abgefragt; ohne Erlaubnis funktioniert die App weiter, nur ohne Erinnerungen
- **Pause** (Kühlschrank): Countdown friert ein, beim Fortsetzen verschiebt sich der nächste Schritt (und damit alle folgenden) um die Pausendauer
- **Zeit anpassen** mit dem iOS-Timer-Scrollrad: Restzeit direkt setzen oder Plan später/früher verschieben (auch: Tipp auf den Countdown)
- **Live Activity**: Countdown auf dem Sperrbildschirm / in der Dynamic Island – eine für alle Backvorgänge; sie zeigt den, der als Nächstes fällig ist, und „+1 weitere“
- **Apple Watch**: Countdown, Erledigt, +5 min, Pause; bei mehreren Backvorgängen zuerst eine Liste. Benachrichtigungen kommen auf die Uhr, wenn das iPhone gesperrt ist
- **Startbildschirm**: Brot und App-Name; das Brot „geht auf“ (pulsiert leicht, nicht bei „Bewegung reduzieren“)
- **Barrierefreiheit**: VoiceOver liest Countdown, Schritt-Status und Bedienelemente verständlich vor; Countdowns wachsen mit der Textgrösse; Statusfarben (fällig, überfällig, Pause, erledigt) haben im hellen Modus genügend Kontrast (≥ 4.5:1)
- **Sprachen**: Englisch (Standard) und Deutsch – App, Watch, Live Activity, Benachrichtigungen und Rezepte folgen der Gerätesprache (bzw. der App-Sprache unter *Einstellungen → BakingChef → Sprache*)

## Einrichten

Funktioniert mit einer gratis Apple-ID („Personal Team“) oder mit dem Apple Developer Program (99 USD/Jahr).

1. Xcode öffnen → **Settings → Apple Accounts** → Apple-ID hinzufügen. Es erscheinen die Teams dieser Apple-ID: gratis ein „Personal Team“, mit Developer Program das bezahlte Team.
2. `BakingChef.xcodeproj` öffnen.
3. In `project.yml` (danach `xcodegen generate`) oder im Projekt **BakingChef** → Tab *Build Settings* (Ebene Projekt, nicht Target):
   - `BASE_BUNDLE_ID` auf etwas Eindeutiges ändern, z. B. `ch.<deinname>.bakingchef`
   - `DEVELOPMENT_TEAM` → die ID deines Teams (Xcode → Settings → Apple Accounts bzw. developer.apple.com → *Membership details*). Eingetragen ist die des Repo-Besitzers; alternativ in den App-Targets (`BakingChef`, `BakingChefWidget`, `BakingChefWatch`) unter *Signing & Capabilities* das Team wählen
4. iPhone per Kabel verbinden, auf dem iPhone **Einstellungen → Datenschutz & Sicherheit → Entwicklermodus** aktivieren.
5. Schema **BakingChef** + dein iPhone wählen → ▶︎ Run.
6. Beim ersten Start auf dem iPhone: **Einstellungen → Allgemein → VPN & Geräteverwaltung** → Entwickler-App vertrauen.
7. Watch: Die Watch-App wird mit der iPhone-App installiert (ggf. in der Watch-App auf dem iPhone unter „Verfügbare Apps“ installieren). Alternativ Schema **BakingChefWatch** mit deiner Uhr als Ziel starten. Auf der Uhr ebenfalls den Entwicklermodus aktivieren.

| | Gratis Apple-ID | Developer Program |
|---|---|---|
| App läuft ab nach | **7 Tagen** → erneut aus Xcode starten (Daten bleiben erhalten) | 1 Jahr |
| TestFlight / App Store | – | ja |
| iCloud, Push u. a. Capabilities | eingeschränkt | ja |

> Nach dem Wechsel zum Developer Program die App einmal neu aus Xcode starten – erst dann gilt die neue Signatur (1 Jahr). Die Team-ID kann dabei gleich bleiben.

Projektdatei neu erzeugen (nach Änderungen an `project.yml` oder neuen Dateien):

```sh
brew install xcodegen   # einmalig
xcodegen generate
```

## Veröffentlichen (TestFlight / App Store)

Voraussetzung: Apple Developer Program und die App in [App Store Connect](https://appstoreconnect.apple.com)
angelegt (Texte und Angaben: `AppStore/metadata.md`, Support- und Datenschutz-URL: `docs/` via GitHub Pages).

1. In `project.yml` die Build-Nummer `CURRENT_PROJECT_VERSION` erhöhen (bei **jedem** Upload), für eine neue
   Version zusätzlich `MARKETING_VERSION` (z. B. `1.1`) → `xcodegen generate`.
2. Xcode: Ziel **Any iOS Device (arm64)** → **Product → Archive** → im Organizer **Distribute App → App Store Connect**.
   Watch-App und Live Activity sind im Archiv enthalten.
3. In App Store Connect unter **TestFlight** selbst testen, dann die Version mit dem Build **zur Prüfung einreichen**
   (Hinweise für App Review: `AppStore/metadata.md`).

Bereits erfüllt: Privacy Manifest (`UserDefaults`, Grund `CA92.1`), `ITSAppUsesNonExemptEncryption = NO`,
App-Icon ohne Transparenz, Benachrichtigungs-Erlaubnis erst bei Bedarf.

## App-Icon

Das Icon (Brotlaib im Vintage-Stil) wird per Script gezeichnet und liegt als 1024×1024-PNG in
`BakingChef/Assets.xcassets` und `BakingChefWatch/Assets.xcassets`. Nach Änderungen an Farben/Formen neu erzeugen:

```sh
swiftc Tools/make-icon.swift -o /tmp/make-icon
/tmp/make-icon BakingChef/Assets.xcassets/AppIcon.appiconset/AppIcon.png
cp BakingChef/Assets.xcassets/AppIcon.appiconset/AppIcon.png BakingChefWatch/Assets.xcassets/AppIcon.appiconset/
# Brot ohne Hintergrund für den Startbildschirm
/tmp/make-icon --logo BakingChef/Assets.xcassets/LaunchLogo.imageset/LaunchLogo.png
```

Startbildschirm: Der statische Teil (`UILaunchScreen` in `project.yml`: Farbe `LaunchBackground`, Bild `LaunchLogo`)
wird nahtlos von `SplashView` mit der Animation fortgesetzt – Bild, Grösse und Position müssen übereinstimmen.

## Rezept-Format (JSON)

```json
{
  "id": "sauerteig-brot",
  "name": { "en": "Sourdough Bread", "de": "Sauerteig Brot" },
  "description": "optional",
  "steps": [
    {
      "title": "Zutaten mischen",
      "ingredients": [
        { "name": "Wasser", "amount": 400, "amountMax": 450, "unit": "g" },
        { "name": "Salz", "amount": 10, "unit": "g" }
      ],
      "work": "00:10",
      "wait": "01:30"
    },
    {
      "title": "Backen 240° mit Deckel",
      "reminder": { "before": "00:45", "text": "Ofen mit Topf auf 240° vorheizen" },
      "work": "00:01",
      "wait": "00:20"
    }
  ]
}
```

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `id` | nein | Eindeutige ID; gleiche ID ersetzt ein vorhandenes Rezept. Fehlt sie, wird sie aus dem Namen gebildet |
| `name` | ja | Anzeigename |
| `description` | nein | Kurzbeschreibung (erscheint oben in der Rezeptansicht) |
| `steps[].title` | ja | Name des Schritts |
| `steps[].wait` | nein | Wartezeit ab „Erledigt“ bis zum nächsten Schritt bzw. bis fertig (`"HH:MM"`). Ohne `wait` überall → Rezept ohne Zeitplan |
| `steps[].work` | nein | Erwartete Bearbeitungsdauer des Schritts (`"HH:MM"`, Standard 0) – nur für die Prognose |
| `steps[].ingredients` | nein | `name`, `amount`, optional `amountMax` (Bereich) und `unit` (Standard `g`) |
| `steps[].note` | nein | Notiz (erscheint in der Benachrichtigung, wenn keine Zutaten) |
| `steps[].reminder` | nein | Zusätzliche Erinnerung `before` (`"HH:MM"`) vor dem Schritt |
| `portion` | nein | Aufteilen in Stücke: `weight` (g pro Stück), `name` (z. B. `{ "en": "Dough balls", "de": "Teiglinge" }`). Die Menge wird dann in Stück gewählt |

**Mehrsprachig:** Jedes Textfeld (`name`, `description`, `title`, `note`, `reminder.text`, `ingredients[].name`, `unit`, `portion.name`)
ist entweder ein einfacher String (gilt für alle Sprachen) oder ein Objekt mit Sprachcodes, z. B.
`{ "en": "Mix ingredients", "de": "Zutaten mischen" }`. Angezeigt wird die Sprache der App, sonst Englisch,
sonst die erste vorhandene. Beides lässt sich im selben Rezept mischen. Fehlt die `id`, wird sie aus dem
englischen Namen gebildet.

Eine Datei darf ein Rezept, ein Array von Rezepten oder `{ "recipes": [...] }` enthalten.
Import: JSON-Datei in iCloud Drive / „Auf meinem iPhone“ ablegen (oder per AirDrop) → in der App **Importieren**.
Eigene, importierte und bearbeitete Rezepte liegen in der App unter `Documents/Recipes`.

## Aufbau

| Ordner | Inhalt |
|---|---|
| `Shared/Core` | Plattformunabhängig: Rezept-Modell und JSON-Parsing (`Recipe`), mehrsprachige Texte (`LocalizedText`), Zeitplan und Benachrichtigungsplan (`BakeSession`), Formatierung (`Format`), iPhone ⇄ Watch (`Sync`) |
| `Shared/UI` | Countdown-View der Watch (`SessionCountdown`) |
| `Shared/LiveActivity` | Daten der Live Activity |
| `Shared/Resources` | `Localizable.xcstrings`: UI-Texte (Englisch als Quelle, deutsche Übersetzung) für alle Targets |
| `BakingChef` | iPhone-App: Zustand (`AppModel`), Rezeptdateien (`RecipeStore`), Export (`RecipeFile`), Benachrichtigungen, Live Activity, Watch-Sync, `Views/` (inkl. Statusfarben mit genügend Kontrast: `StatusColors`), Privacy Manifest (`PrivacyInfo.xcprivacy`) |
| `BakingChefWidget` | Live Activity / Dynamic Island |
| `BakingChefWatch` | Watch-App |
| `Recipes` | Eingebaute Rezepte |
| `Tests` | Unit-Tests für `Shared/Core` (Zeitplan, Rezept-Parsing, Sprachen, Formatierung) und die eingebauten Rezepte |
| `Tools` | Hilfsscripts (App-Icon erzeugen) |
| `AppStore` | Texte und Angaben für App Store Connect (Englisch/Deutsch), Hinweise für App Review |
| `docs` | Support- und Datenschutz-Seite (GitHub Pages: https://c-vti.github.io/BakingChef/) |
