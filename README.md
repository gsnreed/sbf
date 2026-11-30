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

## Fragenkatalog austauschen

Die Fragen liegen in **`BoatLicence/Resources/questions.json`**. Diese Datei durch den eigenen
Katalog ersetzen; sonst muss nichts geändert werden.

```json
{
  "questions": [
    {
      "id": "q001",
      "number": 1,
      "topic": "Navigation",
      "question": "Was bedeutet eine rote Lateraltonne?",
      "answers": ["Antwort A", "Antwort B", "Antwort C", "Antwort D"],
      "correctAnswer": 0,
      "explanation": "Optionale Erklärung, die nach dem Antworten angezeigt wird.",
      "image": "lateral_marks.png"
    }
  ]
}
```

| Feld | Pflicht | Hinweise |
|---|---|---|
| `id` | ja | Eindeutig und **dauerhaft**: Der Lernfortschritt wird pro `id` gespeichert, daher IDs beim Überarbeiten von Fragen nicht ändern. |
| `question` | ja | Fragetext. |
| `answers` | ja | Normalerweise 4 Antworten. |
| `correctAnswer` | ja | Index ab 0 (0–3). |
| `number` | nein | Wird in der App angezeigt und ist durchsuchbar. Standard: Position in der Datei. |
| `topic` | nein | Standard: „Allgemein“. Themen erscheinen in der Reihenfolge ihres ersten Vorkommens. |
| `explanation` | nein | `null`, `""` oder ein fehlender Schlüssel bedeuten „keine Erklärung“. |
| `image` | nein | Dateiname eines Bildes, siehe unten. `null`, `""` oder fehlend bedeutet kein Bild. |

Fehlerhafte Einträge (fehlende Pflichtfelder, `correctAnswer` außerhalb des Bereichs, doppelte
IDs) werden übersprungen, statt die App lahmzulegen; die Statistik zeigt an, wie viele es waren.

Für Themen mit typischen Namen wie „Betonnung“, „Lichter“, „Schallsignale“, „Ausweichregeln“,
„Navigation“, „Sicherheit“, „Wetter“, „Seemannschaft“, „Motor“ oder „Recht“ wählt die App
automatisch ein passendes Symbol (siehe `Theme.icon(forTopic:)`).

### Bilder

PNG- oder JPEG-Dateien in **`BoatLicence/Resources/QuestionImages/`** ablegen und im Feld `image`
mit ihrem Dateinamen angeben (z. B. `"image": "north_cardinal.png"`). Fehlt ein angegebenes
Bild, funktioniert die Frage trotzdem und zeigt den Hinweis „Bild nicht verfügbar“.
Ein Tippen auf das Bild öffnet es im Vollbild mit Zoom per Fingergeste.

Die drei Beispielbilder und das App-Symbol sind einfache, generierte Platzhalter.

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
- **Fragebildschirm**: Nummer, Thema, aktuelles Fach, optionales Bild, vier Antworten, sofortiges
  Feedback in Grün/Rot, Erklärung, Fachwechsel, Fortschrittsbalken, Zurück, Überspringen und Verlassen.
- **Extras**: Merkliste, Auswertung nach jeder Runde mit „Fehler wiederholen“, Animation beim
  Meistern einer Frage, Statistik pro Thema, Zurücksetzen mit Bestätigung, unterbrochene Runde fortsetzen.

Die gesamte Oberfläche ist auf Deutsch; die Entwicklungsregion des Projekts ist Deutsch, sodass
auch Systemelemente (z. B. „Zurück“, „Abbrechen“) deutsch erscheinen. Die Beispielfragen sind
noch auf Englisch und werden durch den eigenen Katalog ersetzt.

## Projektstruktur

```
BoatLicence/
  App/            Einstiegspunkt und Root-View (Anzeige der Lernrunden, Hinweis bei leerem Fach)
  Models/         Question, LearningBin, QuestionProgress, Modelle für Lernrunden
  Services/       QuestionRepository (JSON laden), ProgressStore (Speicherung),
                  ProgressManager, LearningStatistics, LearningSession, AppModel
  Theme/          Farben, Wellen und wiederverwendbare UI-Komponenten
  Views/          Startseite, Themen (inkl. Suche und Merkliste), Lernrunde, Statistik
  Resources/      questions.json, QuestionImages/, Assets.xcassets
BoatLicenceTests/ Unit-Tests für Fächer, Speicherung, Laden, Modi, Lernrunden und Statistik
```

Modelle und Services haben keine Abhängigkeit zur Oberfläche, daher ist die Lernlogik
vollständig durch Unit-Tests abgedeckt.
