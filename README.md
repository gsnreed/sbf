# Bootsführerschein – iOS-Lern-App

Eine native SwiftUI-App zur Vorbereitung auf die Bootsführerscheinprüfung. Multiple-Choice-Fragen
werden automatisch in fünf Lernfächer einsortiert; eine Frage gilt als gemeistert, sobald sie
dreimal hintereinander richtig beantwortet wurde.

Die ursprüngliche Projektbeschreibung steht in [`boat-licence-learning-app-prompt.md`](boat-licence-learning-app-prompt.md).

## Voraussetzungen

- Xcode 16 oder neuer (das Projekt nutzt mit dem Dateisystem synchronisierte Ordner)
- iOS 17.0+ (iPhone, Hochformat), heller und dunkler Modus
- Kein Server, kein Konto, funktioniert komplett offline

## Loslegen

1. `BoatLicence.xcodeproj` in Xcode öffnen.
2. Im Target **BoatLicence** unter *Signing & Capabilities* das eigene Team auswählen
   (und bei Bedarf die Bundle-ID `com.example.BoatLicence` ändern).
3. Einen iPhone-Simulator wählen und mit **⌘R** starten, mit **⌘U** die Unit-Tests ausführen.

Über die Kommandozeile:

```bash
xcodebuild test -project BoatLicence.xcodeproj -scheme BoatLicence -destination 'platform=iOS Simulator,name=iPhone 16'
```

Alle Dateien in `BoatLicence/` und `BoatLicenceTests/` gehören automatisch zu ihrem Target –
neue Dateien einfach in die Ordner legen, in Xcode muss nichts hinzugefügt werden.

## Fragenkatalog

Die App enthält den amtlichen **Fragen- und Antwortenkatalog für den Sportbootführerschein Binnen**
(ELWIS, gültig ab 01. August 2023) mit allen 300 Fragen in drei Themen:

| Thema | Fragen |
|---|---|
| Basisfragen | 1–72 |
| Spezifische Fragen Binnen | 73–253 |
| Spezifische Fragen Segeln | 254–300 |

Die Fragen liegen in **`BoatLicence/Resources/questions.json`**:

```json
{
  "id": "sbf-162",
  "number": 162,
  "topic": "Spezifische Fragen Binnen",
  "question": "Was bedeutet dieses Schallsignal?\n(— •)",
  "answers": ["Wenden über Steuerbord.", "Kursänderung über Steuerbord.", "Kursänderung nach Backbord.", "Wenden über Backbord."],
  "correctAnswer": 0,
  "explanation": null,
  "image": null
}
```

- **Richtige Antwort**: Wie im amtlichen Katalog ist immer die erste Antwort (a) richtig, daher ist
  `correctAnswer` überall `0`. Die App **mischt die Antworten** bei jeder Lernrunde neu; die
  Reihenfolge wird mit der Runde gespeichert, sodass eine fortgesetzte Runde gleich aussieht.
- **Schallsignale** stehen als Text in der Frage: kurzer Ton = `•`, langer Ton = `—` (Geviertstrich)
  (z. B. Frage 167: `(— — — • •)`).
- **IDs** (`sbf-001` … `sbf-300`) bitte nicht ändern: Der Lernfortschritt wird pro `id` gespeichert.

| Feld | Pflicht | Hinweise |
|---|---|---|
| `id` | ja | Eindeutig und dauerhaft. |
| `question` | ja | Fragetext; `\n` erzeugt einen Zeilenumbruch. |
| `answers` | ja | Vier Antworten. |
| `correctAnswer` | ja | Index ab 0 (0–3). |
| `number` | nein | Wird angezeigt und ist durchsuchbar. Standard: Position in der Datei. |
| `topic` | nein | Standard: „Allgemein“. Themen erscheinen in der Reihenfolge ihres ersten Vorkommens. |
| `explanation` | nein | Optionale Erklärung nach dem Antworten (`null` = keine). |
| `image` | nein | Bildname, siehe unten (`null` = kein Bild). |

Fehlerhafte Einträge (fehlende Pflichtfelder, `correctAnswer` außerhalb des Bereichs, doppelte
IDs) werden übersprungen, statt die App lahmzulegen; die Statistik zeigt an, wie viele es waren.

### Bilder

65 Fragen haben eine Abbildung. Welche das sind, steht mit Fragetext und richtiger Antwort in der
**[Bilder-Checkliste](Bilder-Checkliste.md)**. Das Feld `image` enthält jeweils einen Namen wie
`frage_017`.

**Eigenes Bild hinzufügen (empfohlen: Vektorgrafik):**

1. In Xcode `BoatLicence/Resources/Assets.xcassets` öffnen und ein neues *Image Set* mit genau
   dem Bildnamen anlegen, z. B. `frage_017`.
2. Die SVG- oder PDF-Datei in das Feld „Universal“ ziehen und im Attributes Inspector
   *Preserve Vector Data* sowie *Scales: Single Scale* wählen.
3. Fertig – die App verwendet ab sofort dieses Bild. Alternativ funktioniert auch eine
   hochaufgelöste PNG-/JPEG-Datei `frage_017.png` in `BoatLicence/Resources/QuestionImages/`.

**Vorlagen:** Bis ein eigenes Bild existiert, zeigt die App die niedrig aufgelöste Abbildung aus dem
PDF (`QuestionImages/Vorlagen/frage_017_vorlage.png`) mit dem Hinweis „Vorlage“. Ist ein Bild
fertig, kann die zugehörige Vorlage gelöscht werden. Die Abbildungen der Binnen-Fragen sind im
PDF nur in Graustufen enthalten – die Lichterfarben stehen in der richtigen Antwort.

Fehlt ein Bild ganz, funktioniert die Frage trotzdem und zeigt „Bild nicht verfügbar“.
Ein Tippen auf das Bild öffnet es im Vollbild mit Zoom per Fingergeste.

## Lernsystem

| Aktuelles Fach | Antwort | Neues Fach |
|---|---|---|
| Unbeantwortet | richtig | 1x richtig |
| Falsch beantwortet | richtig | 1x richtig |
| 1x richtig | richtig | 2x richtig |
| 2x richtig | richtig | 3x richtig (gemeistert) |
| 3x richtig | richtig | 3x richtig |
| beliebig | falsch | Falsch beantwortet |

Pro Frage speichert die App die aktuelle Serie richtiger Antworten, die Zahl der Versuche,
der richtigen und falschen Antworten, das Datum des letzten Versuchs und das aktuelle Fach.
Der Fortschritt wird nach jeder Antwort als JSON im Ordner „Application Support“ der App gespeichert.

## Funktionen

- **Startseite**: Gesamtfortschritt, Anzahl beantworteter Fragen, Erfolgsquote, gemeisterte
  Fragen, Verteilung auf die Fächer und eine antippbare Karte pro Lernfach.
- **Lernmodi**: nach Thema (mit Suche nach Nummer oder Text), 1 bis Ende, Zufällig (ohne
  Wiederholung innerhalb einer Runde) und nach Lernfach (gemischt). Leere Fächer zeigen einen
  freundlichen Hinweis.
- **Fragebildschirm**: Nummer, Thema, aktuelles Fach, optionales Bild, vier gemischte Antworten, sofortiges
  Feedback in Grün/Rot, Erklärung, Fachwechsel, Fortschrittsbalken, Zurück, Überspringen und Verlassen.
- **Extras**: Merkliste, Auswertung nach jeder Runde mit „Fehler wiederholen“, Animation beim
  Meistern einer Frage, Statistik pro Thema, Zurücksetzen mit Bestätigung, unterbrochene Runde fortsetzen.

Die gesamte Oberfläche ist auf Deutsch; die Entwicklungsregion des Projekts ist Deutsch, sodass
auch Systemelemente (z. B. „Zurück“, „Abbrechen“) deutsch erscheinen.

## Projektstruktur

```
BoatLicence/
  App/            Einstiegspunkt und Root-View (Anzeige der Lernrunden, Hinweis bei leerem Fach)
  Models/         Question, LearningBin, QuestionProgress, Modelle für Lernrunden
  Services/       QuestionRepository (JSON laden), ProgressStore (Speicherung),
                  ProgressManager, LearningStatistics, LearningSession, AppModel
  Theme/          Farben, Wellen und wiederverwendbare UI-Komponenten
  Views/          Startseite, Themen (inkl. Suche und Merkliste), Lernrunde, Statistik
  Resources/      questions.json (300 Fragen), QuestionImages/Vorlagen/, Assets.xcassets
BoatLicenceTests/ Unit-Tests für Fächer, Speicherung, Laden, Modi, Lernrunden und Statistik
```

Modelle und Services haben keine Abhängigkeit zur Oberfläche, daher ist die Lernlogik
vollständig durch Unit-Tests abgedeckt.
