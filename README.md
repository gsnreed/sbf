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

Die App enthält die amtlichen **Fragen- und Antwortenkataloge für den Sportbootführerschein Binnen
und See** (ELWIS, gültig ab 01. August 2023) – insgesamt 513 Multiple-Choice-Fragen in vier Themen:

| Thema | Fragen | IDs |
|---|---|---|
| Basisfragen (in beiden Katalogen identisch) | 1–72 | `sbf-001` … `sbf-072` |
| Spezifische Fragen Binnen | 73–253 | `sbf-073` … `sbf-253` |
| Spezifische Fragen Segeln | 254–300 | `sbf-254` … `sbf-300` |
| Spezifische Fragen See | 73–285 | `see-073` … `see-285` |

Die Nummern sind die amtlichen Nummern des jeweiligen Katalogs; deshalb gibt es z. B. eine Frage 107
bei Binnen und eine bei See (die App zeigt dazu das Thema an). Die **Navigationsaufgaben** des
See-Katalogs (286–300, Kartenarbeit auf der Übungskarte D49) sind kein Multiple Choice und nicht
Teil der App.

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
| `explanation` | nein | Optionale Erklärung nach dem Antworten (`null` = keine). Wird angezeigt, sobald die Rückmeldungskarte unter der Frage wieder eingeschaltet ist (in `QuestionScreen.swift` auskommentiert). |
| `image` | nein | Bildname, siehe unten (`null` = kein Bild). |
| `motor` | nein | `true` kennzeichnet eine Motorfrage. Für Binnen S („ohne Motorfragen“) werden solche Fragen ausgeblendet. Der amtliche Katalog kennzeichnet sie nicht; die 33 gekennzeichneten Fragen sind eine eigene Einordnung, siehe [Motorfragen](Motorfragen.md). Standard ist `false`. |

Fehlerhafte Einträge (fehlende Pflichtfelder, `correctAnswer` außerhalb des Bereichs, doppelte
IDs) werden übersprungen, statt die App lahmzulegen; die Statistik zeigt an, wie viele es waren.

### Bilder

Alle 123 Abbildungen sind als Vektorgrafiken (SVG) im Asset-Katalog
`BoatLicence/Resources/Assets.xcassets` angelegt: 65 aus dem Binnen-Katalog (`frage_NNN`) und 58 aus
dem See-Katalog (`see_frage_NNN`). Das Feld `image` enthält den Namen des Image Sets. Eine Übersicht
mit Fragetext und richtiger Antwort steht in der **[Bilder-Checkliste](Bilder-Checkliste.md)**.
Die See-Bilder werden mit den Skripten in [`tools/see_images`](tools/see_images/README.md) erzeugt.

**Bild ersetzen oder neu hinzufügen (empfohlen: Vektorgrafik):**

1. In Xcode `Assets.xcassets` öffnen und das Image Set mit dem Bildnamen anlegen bzw. auswählen,
   z. B. `frage_017`.
2. Die SVG- oder PDF-Datei in das Feld „Universal“ ziehen und im Attributes Inspector
   *Preserve Vector Data* sowie *Scales: Single Scale* wählen.
3. Alternativ funktioniert auch eine hochaufgelöste PNG-/JPEG-Datei `frage_017.png` in
   `BoatLicence/Resources/QuestionImages/`.

iOS unterstützt in SVGs nur einen Teil des Standards: Texte in Pfade umwandeln, keine Filter,
Masken, eingebetteten Bitmaps oder CSS-`<style>`-Blöcke verwenden.

Fehlt ein Bild, sucht die App eine Vorlage `<Bildname>_vorlage` (z. B. eine niedrig aufgelöste
Abbildung) und zeigt sie mit dem Hinweis „Vorlage“; fehlt auch die, zeigt die Frage
„Bild nicht verfügbar“. Ein Tippen auf das Bild öffnet es im Vollbild mit Zoom per Fingergeste.

## Einstellungen: Führerschein-Ziel

Unter **Einstellungen** (Zahnrad auf der Startseite oder Tippen auf „Ziel: …“) wählst du, welchen
Sportbootführerschein du machen möchtest und welchen du bereits besitzt. Grundlage ist die Übersicht
„Sportbootführerschein – Theoretischer Teil“; alle 25 Kombinationen stehen in
`BoatLicence/Models/Licence.swift` (`ExamTable`).

- Die App zeigt die Zusammensetzung deiner theoretischen Prüfung (Basis, See, Navigation, Binnen,
  Segeln), die Gesamtzahl der Fragen und die Prüfungszeit – oder dass keine Prüfung nötig ist
  (Umschreibung bei der DSV-Zentrale).
- Lernfächer, Lernmodi, Themen, Suche und Statistik verwenden nur die Fragen, die du brauchst
  (z. B. ohne Segelfragen bei Binnen AM). Der Lernfortschritt aller Fragen bleibt gespeichert.
- Die Navigationsaufgaben (Kartenarbeit) sind nicht Teil der App; die Prüfungsübersicht in den
  Einstellungen führt sie der Vollständigkeit halber mit auf.
- Standard ist „See + Binnen AMS“ ohne vorhandenen SBF, also alle Fragen beider Kataloge.

## Quelle der Fragen

Die Fragen und Antworten stammen aus den amtlichen Fragen- und Antwortenkatalogen für den
Sportbootführerschein Binnen und See (Stand 1. August 2023) der Wasserstraßen- und
Schifffahrtsverwaltung des Bundes, veröffentlicht auf [ELWIS](https://www.elwis.de). Laut den
[Nutzungsbedingungen von ELWIS](https://www.elwis.de/DE/Service/Haftungsausschluss-und-Nutzungsbedingungen/Haftungsausschluss-und-Nutzungsbedingungen-node)
dürfen die Inhalte auch kommerziell genutzt werden, solange der Inhalt unverändert bleibt und
www.elwis.de als Quelle genannt wird. Die App nennt die Quelle deshalb

- in den Einstellungen (Abschnitt „Quelle: www.elwis.de“ mit Links zu beiden Katalogen),
- unter der Themenliste und
- unter jeder Frage in der Lernrunde („Quelle: Fragenkatalog Binnen/See, www.elwis.de“).

Der Wortlaut der Fragen und Antworten bleibt unverändert; eigene Erklärungen gehören in das Feld
`explanation`. Für eine Veröffentlichung im App Store gehört die Quellenangabe auch in die
App-Beschreibung.

## Prüfungssimulation

Auf der Startseite unter **Prüfungssimulation**. Grundlage ist die Auswahl in den Einstellungen:

- Die Prüfung besteht aus einem oder zwei Prüfungsbögen (bei zwei Zeitangaben wie „60 + 35“ ein
  Bogen See und ein Bogen Binnen), jeweils mit Zeitlimit.
- Die Fragen werden pro Teil zufällig aus dem passenden Katalogteil gezogen; wie in der Prüfung gibt
  es keine Rückmeldung, Antworten können bis zur Abgabe geändert werden. Bei Zeitablauf wird
  automatisch abgegeben.
- Pause: Ein Tipp auf die Uhr hält die Zeit an; die Fragen sind dann ausgeblendet. Beim Verlassen der
  App wird automatisch pausiert. Die laufende Simulation wird bei jeder Antwort gespeichert und
  lässt sich nach dem Schließen der App auf der Startseite oder der Seite „Prüfungssimulation“
  fortsetzen („Prüfung fortsetzen“), mit denselben Fragen, Antworten und der verbleibenden Zeit.
  Über ✕ kann man pausieren und später weitermachen oder ohne Wertung abbrechen.
- Auswertung pro Teil (ein Punkt pro richtiger Antwort; jeder Teil muss bestanden werden, SpFV § 8
  Abs. 6), Durchsicht aller Fragen, „Fehler wiederholen“ und Liste der letzten Simulationen.
  Beantwortete Fragen fließen in die Lernfächer ein.
- Verlauf: Ab zwei Simulationen zeigt ein Diagramm den Anteil richtiger Antworten pro Versuch
  (letzte 20, filterbar nach Prüfungsbogen) mit Anzahl bestandener Versuche, Durchschnitt der letzten
  fünf und Tendenz. Es steht auf der Seite „Prüfungssimulation“ und in der Statistik.
- Bestehensgrenzen (`ExamRules` in `BoatLicence/Models/Exam.swift`): Basisfragen 5 von 7,
  spezifische Fragen 18 von 23, Navigationsaufgabe 7 von 9 – die SpFV selbst nennt keine Werte, sie
  stammen aus den Richtlinien der beliehenen Verbände (übereinstimmend in Ausbildungsunterlagen).
  Segeln 5 von 7 ist nach demselben Schema angenommen; für die Blöcke „ohne Motorfragen“ ist keine
  Grenze hinterlegt, dort wird nur die Punktzahl angezeigt. Welche Fragen dort fehlen, steht in
  [Motorfragen](Motorfragen.md).
- Die Navigationsaufgabe wird nicht simuliert.

## App unterstützen (Trinkgeld-Kasse und Stand)

Auf der Startseite (unten) und in den Einstellungen führt „App unterstützen“ zu einer Seite mit

- dem Hinweis, dass die App nur weitergeführt werden kann, wenn genug Menschen sie unterstützen
  (Apple-Entwicklerprogramm 99 € im Jahr, Aktualisierungen der Fragenkataloge),
- dem **Stand**: eingegangener Betrag, Ziel, Fortschrittsbalken, Datum,
- drei einmaligen Unterstützungen über Apples In-App-Kauf (Verbrauchsartikel ohne Gegenleistung;
  sie schalten nichts frei, alle Inhalte bleiben kostenlos).

**Einrichten im App Store:** In App Store Connect drei In-App-Käufe vom Typ „Verbrauchsartikel“ mit
den IDs `sbf.support.small`, `sbf.support.medium` und `sbf.support.large` anlegen (Preise frei
wählbar, z. B. 1,99 €, 4,99 €, 9,99 €). Dafür braucht es das kostenpflichtige Entwicklerprogramm und
die Vereinbarung für kostenpflichtige Apps.

**Testen in Xcode:** Das Schema verwendet `StoreKit/Support.storekit`; damit lassen sich Käufe im
Simulator ohne App Store ausprobieren. Falls Xcode die Datei nicht findet: *Product → Scheme → Edit
Scheme → Run → Options → StoreKit Configuration*.

**Stand aktualisieren:** Die App lädt `funding.json` aus diesem Repository (Branch `main`) über
`raw.githubusercontent.com`, höchstens alle sechs Stunden, und zeigt offline den letzten Stand. Zum
Aktualisieren die Datei auf `main` ändern:

```json
{ "raised": 412, "goal": 1500, "currency": "EUR", "period": "Jahresziel 2027", "updated": "2027-01-31", "supporters": 57 }
```

`raised` ist der Betrag nach Abzug der App-Store-Gebühren (App Store Connect → Zahlungen und
Finanzberichte), so wie es die App auch erklärt. Die Adresse steht in `SupportConfig.fundingURL`
(`BoatLicence/Models/Support.swift`).

**Rechtliches (keine Rechtsberatung):** Die App nennt es bewusst „Unterstützung“, nicht „Spende“ –
steuerlich absetzbare Spenden gibt es nur an gemeinnützige Organisationen. Die Einnahmen sind
steuerpflichtige Einnahmen. Der Hinweistext muss stimmen (UWG); die Unterstützung darf laut Apple
nichts freischalten. In die Datenschutzerklärung gehört, dass die App den Stand von GitHub lädt und
dabei die IP-Adresse an GitHub übertragen wird; das ist die einzige Internetverbindung der App.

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
  Models/         Question, LearningBin, QuestionProgress, Lernrunden, Führerschein-Tabelle (Licence), Prüfung (Exam)
  Services/       QuestionRepository (JSON laden), ProgressStore (Speicherung),
                  ProgressManager, LearningStatistics, LearningSession, AppModel
  Theme/          Farben, Wellen und wiederverwendbare UI-Komponenten
  Views/          Startseite, Themen (inkl. Suche und Merkliste), Lernrunde, Prüfungssimulation, Statistik, Einstellungen, Unterstützen
  Resources/      questions.json (513 Fragen), Assets.xcassets (123 Bilder als SVG: 65 Binnen, 58 See)
BoatLicenceTests/ Unit-Tests für Fächer, Speicherung, Laden, Modi, Lernrunden und Statistik
```

Modelle und Services haben keine Abhängigkeit zur Oberfläche, daher ist die Lernlogik
vollständig durch Unit-Tests abgedeckt.
