# Motorfragen (Binnen S „ohne Motorfragen“)

Für den Sportbootführerschein Binnen unter Segel (Binnen S) werden laut Prüfungstabelle keine
Motorfragen gestellt. Der amtliche Fragenkatalog (ELWIS, August 2023) und die SpFV kennzeichnen
aber nicht, welche Fragen das sind. Die App verwendet deshalb eine **eigene Einordnung**:

- Motor- und Antriebstechnik, Störungen, Überwachung der Maschine
- Propeller und Radeffekt, Manövrieren mit Außenborder oder Einbaumaschine
- Tanken, Kraftstoff und Öl in der Bilge, Quickstopp
- Fahrerlaubnis und Rudergänger bei Booten mit Antriebsmaschine
- Wasserski und Wassermotorrad
- Ausweichregeln, die nur aus Sicht eines Motorboots gelten

Nicht als Motorfrage gilt, was auch ein Segler wissen muss: Verhalten gegenüber Maschinenfahrzeugen,
Lichter und Signale anderer Fahrzeuge, Tafelzeichen (z. B. Fahrverbot für Maschinenfahrzeuge) und
Segeln mit Motorunterstützung.

Die Kennzeichnung steht in `questions.json` als `"motor": true`. Sie wirkt nur, wenn in den
Einstellungen ein Ziel mit „ohne Motorfragen“ gewählt ist: Dann fehlen diese Fragen im Lernstoff und
in der Prüfungssimulation. Zum Ändern einfach `"motor": true` hinzufügen oder entfernen und den Test
`testEngineQuestionsAreMarked` anpassen.

## Gekennzeichnete Fragen (33)

| Nr. | Teil | Frage |
|---|---|---|
| 14 | Basis | Wie weichen zwei Motorboote aus, die sich auf entgegengesetzten Kursen nähern? |
| 15 | Basis | Zwei Motorboote nähern sich auf kreuzenden Kursen. Es besteht die Gefahr eines Zusammenstoßes. Wer ist ausweichpflichtig? |
| 41 | Basis | Wie verhält sich im Allgemeinen das Schiff im Rückwärtsgang bei einem rechtsdrehenden Propeller? |
| 42 | Basis | Was bewirkt der Quickstopp? |
| 43 | Basis | Was ist zu unternehmen, wenn Treibstoff oder Öl in die Bilge gelangt? |
| 44 | Basis | Was ist unter einem rechtsdrehenden Propeller zu verstehen? |
| 45 | Basis | Was ist unter einem linksdrehenden Propeller zu verstehen? |
| 46 | Basis | Was ist unter der indirekten Ruderwirkung (Radeffekt) des Propellers zu verstehen? |
| 47 | Basis | Weshalb ist die Kenntnis der Propellerdrehrichtung von Bedeutung? |
| 48 | Basis | Welche Anlegeseite ist mit rechtsdrehendem Propeller empfehlenswert und warum? |
| 49 | Basis | Was muss beim Tanken beachtet werden? |
| 50 | Basis | Wodurch wird bei einem Fahrzeug mit Außenbordmotor und ohne Ruderanlage die Ruderwirkung erzielt? |
| 51 | Basis | Weshalb setzt bei einem Fahrzeug mit Einbaumaschine und starrer Welle bei Aufnahme der Rückwärtsfahrt die Ruderwirkung erst relativ spät ein? |
| 52 | Basis | Während der Fahrt sollte die Maschinenanlage ständig überwacht werden. Worauf muss besonders geachtet werden? |
| 53 | Basis | Die Temperatur der Antriebsmaschine überschreitet die zulässigen Grenzwerte. Was könnte die mögliche Ursache sein? |
| 54 | Basis | Die Ladekontrolllampe erlischt nach dem Starten nicht. Was könnte die mögliche Ursache sein? |
| 55 | Basis | Die Ölkontrollleuchte leuchtet nach dem Starten weiter. Was könnte die mögliche Ursache sein? |
| 56 | Basis | Der Motor ist gestartet worden. Was kann die Ursache sein, wenn nach dem Einkuppeln der Antriebswelle der Motor stehenbleibt? |
| 57 | Basis | Ein Außenborder mit gefülltem Tank bleibt während der Fahrt stehen. Was könnten die Ursachen sein? |
| 59 | Basis | Unter welchen Voraussetzungen darf ein Sportboot mit Elektromotor ohne Fahrerlaubnis geführt werden? |
| 73 | Binnen | Für welche Sportboote ist der Sportbootführerschein mit dem Geltungsbereich Binnenschifffahrtsstraßen vorgeschrieben? |
| 78 | Binnen | Welche Anforderungen neben der körperlichen und geistigen Tauglichkeit und fachlichen Eignung muss der Führer eines Sportbootes auf Binnenschifffahrtsstraßen erfüllen, wenn die größte Nutzleistung der Antriebsmaschine 11,03 kW bei Verbrennungsmotoren bzw. 7,5 kW bei Elektromotoren Betriebsart S1 (Dauerbetrieb) oder weniger beträgt? |
| 79 | Binnen | Welche Anforderungen neben der körperlichen und geistigen Tauglichkeit und fachlichen Eignung muss der Führer eines Sportbootes auf dem Rhein erfüllen, wenn die Nutzleistung der Antriebsmaschine mehr als 11,03 kW bei Verbrennungsmotoren bzw. 7,5 kW bei Elektromotoren Betriebsart S1 (Dauerbetrieb) beträgt? |
| 80 | Binnen | Welche Anforderungen werden an die Person gestellt, mit der der Schiffsführer das Ruder eines Sportbootes mit Antriebsmaschine auf Binnenschifffahrtstraßen besetzen will? |
| 86 | Binnen | Wo findet man Regeln für den Verkehr von Wassermotorrädern und für das Wasserskilaufen? |
| 135 | Binnen | Welche Lichter muss ein Kleinfahrzeug unter Motor führen, wenn es ein anderes Kleinfahrzeug ohne Maschinenantrieb schleppt? |
| 142 | Binnen | Wie muss sich ein Kleinfahrzeug mit Maschinenantrieb gegenüber einem Segelsurfer, der auf Kollisionskurs liegt, verhalten? |
| 214 | Binnen | Wem darf der Schiffsführer das Ruder eines motorisierten Sportbootes überlassen? |
| 221 | Binnen | Wo darf auf Binnenschifffahrtsstraßen Wasserski gelaufen werden? |
| 222 | Binnen | Zu welcher Tageszeit und bei welchen Sichtweiten darf auf den erlaubten Gewässerabschnitten Wasserski gelaufen werden? |
| 223 | Binnen | Wie muss sich der Wasserskiläufer bei der Vorbeifahrt an Fahrzeugen, Schwimmkörpern oder Badenden verhalten? |
| 224 | Binnen | Unter welchen Voraussetzungen darf außerhalb der ausgewiesenen Strecken/Wasserflächen Wassermotorrad gefahren werden? |
| 225 | Binnen | Wie hat sich der Führer eines Wassermotorrades außerhalb der ausgewiesenen Strecken/Wasserflächen zu verhalten? |
