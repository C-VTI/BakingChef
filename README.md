# Baking Bread 🍞

*Im App Store „Baking Bread Timer“; im Code, Repo und in der Bundle-ID heisst das Projekt weiterhin BakingChef.*

Back-Zeitplan als abhakbare Taskliste mit Erinnerungen – für iPhone, iPad und Apple Watch.

- **Rezepte** als JSON – eingebaut: *Sauerteig Brot*, *Pizzateig*, *Anstellgut auffrischen* (Englisch + Deutsch); eigene per „Importieren“ oder im Editor
- **Rezept-Editor** („+“ bzw. „Bearbeiten“): Name, Beschreibung, Schritte, Zeiten, Zutaten, Erinnerungen; Löschen per Wischen, ⊖ bei der Zutat bzw. „Schritt löschen“. Texte pro Sprache, fehlende Übersetzungen orange markiert; eingebaute Rezepte lassen sich aufs Original zurücksetzen oder löschen (werden nur ausgeblendet; unten in der Liste „Eingebaute Rezepte wiederherstellen“). **Variante**: Teilen → „Kopie erstellen“ legt eine Kopie „… (2)“ an
- **Teilen** (Rezeptansicht → Teilen): als **Link** oder **QR-Code** – das Rezept steckt komprimiert im Link (`…/r/#1.…`, siehe `RecipeLink`). Die Webseite `docs/r/` zeigt das Rezept im Browser und öffnet es per `bakingbread://` in der App; dort Vorschau → „Sichern“ (gleiche ID → als Kopie „… (2)“). Oder als **JSON-Datei** (ein Rezept oder in der Rezeptliste alle) – per AirDrop/Nachricht empfangene Dateien öffnen sich direkt in der App
- **Menge** mit Multiplikator (0.5er-Schritte) oder – bei Rezepten mit `portion` – als Anzahl **Teiglinge** (z. B. Pizza à 200 g), mit Teiggewicht zur Kontrolle
- **Bäckerprozente**: Wasser und Salz in % des Mehls (inkl. Semola) fürs ganze Rezept, z. B. „Wasser 65 % · Salz 2.4 %“ – in der Rezeptansicht und live im Editor. Mehl, Wasser und Salz werden am Zutatennamen erkannt (Englisch/Deutsch)
- **Zeitplan**: „Start jetzt“ rechnet alle Schritte vorwärts. Die Wartezeit startet mit „Erledigt“; spätere Schritte und „Fertig ca.“ sind eine Prognose, die sich nachführt
- **Abhaken** hakt alle Schritte davor mit ab; Tippen auf einen erledigten Schritt öffnet ihn und alle folgenden wieder
- **Mehrere Backvorgänge parallel**: „Läuft“ über der Rezeptliste, der fällige zuoberst. Optionale Bezeichnung (z. B. „Dinkel“) beim Start oder per ✏️, sonst „… (2)“. Pause, Zeit anpassen, Beenden gelten pro Backvorgang
- **Benachrichtigungen** (lokal): 5 min vorher und bei Fälligkeit (mit „Erledigt ✓“), „Fertig“, optional eine eigene Erinnerung pro Schritt (z. B. Ofen vorheizen). Die Erlaubnis wird erst beim ersten „Start jetzt“ abgefragt
- **Pause / Kühlschrank**: mit Dauer (Timer-Rad Stunden/Minuten, bis 23 h 59 min) oder **bis** Datum/Uhrzeit (Rad wie beim Wecker, auch über Tage), mit Vorschau „Weiter um … · Fertig ca. …“ – der nächste Schritt ist dann fällig (die Kühlschrank-Zeit ersetzt die restliche Wartezeit); „Jetzt herausnehmen“ beendet sie früher. Oder ohne Ende: Countdown friert ein, beim Fortsetzen verschiebt sich der Plan um die Pausendauer
- **Zeit anpassen** mit dem Timer-Rad: Restzeit setzen oder Plan verschieben (auch Tipp auf den Countdown)
- **Live Activity** (Sperrbildschirm / Dynamic Island): eine für alle, zeigt den als Nächstes fälligen Backvorgang und „+1 weitere“
- **Apple Watch**: Countdown, Erledigt, +5 min, Pause; bei mehreren Backvorgängen zuerst eine Liste. Benachrichtigungen kommen auf die Uhr, wenn das iPhone gesperrt ist
- **iPad**: gleiche App, alle Ausrichtungen und Fenstergrössen (Stage Manager, Split View); der Editor öffnet sich gross. Ohne Watch und ohne Abgleich mit dem iPhone (Daten pro Gerät)
- **Startbildschirm** mit „aufgehendem“ Brot (nicht bei „Bewegung reduzieren“); im Schriftzug stehen **Ba** und **Br** als Element-Kacheln
- **Barrierefreiheit**: VoiceOver-Labels, Countdowns wachsen mit der Textgrösse, Statusfarben mit Kontrast ≥ 4.5:1
- **Sprachen**: Englisch (Standard) und Deutsch – folgt der Geräte- bzw. App-Sprache (*Einstellungen → Baking Bread → Sprache*)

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

**Screenshots** liegen in `AppStore/Screenshots/en|de` (iPhone 6.9" 1320×2868, Apple Watch 46 mm 416×496,
iPad 13" 2064×2752 → `…/ipad-13/`, iPad Pro 13-inch Simulator);
App Store Connect verlangt „iPhone with Dynamic Island (medium)“ = 6.3" 1206×2622 → `…/iphone-6.3/`
(verkleinert mit `sips -z 2622 1206`).
Neu erzeugen im Simulator (iPhone 18 Pro Max + gekoppelte Watch) mit einem Debug-Build und dem Launch-Argument
`-demo` – das zeigt drei Beispiel-Backvorgänge (nur in Debug-Builds enthalten).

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
        { "name": "Wasser", "amount": 400, "unit": "g" },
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
| `steps[].ingredients` | nein | `name`, `amount` und `unit` (Standard `g`) |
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
| `docs` | Support- und Datenschutz-Seite, Rezeptseite für geteilte Links `r/` (GitHub Pages: https://c-vti.github.io/BakingChef/) |
