---
typ: theoriephase-block
termin: 7
block_id: "13-14"
datum: "2026-12-15"
kurztitel: "SPS trifft Datenbank – Teil 1"
thema: "Daten eines Durchlaufs erfassen, Datenbank auf dem IPC anlegen, Zugang für die Anlage einrichten"
lernziele:
  - "Ihr könnt im SPS-Code zeigen, wo die Daten eines Durchlaufs entstehen."
  - "Ihr könnt euch mit SSMS mit einem SQL Server auf einem anderen Gerät verbinden und dort eine Datenbank anlegen."
  - "Ihr könnt abwägen, ob Prozessdaten in einer breiten Tabelle oder in mehreren Tabellen je Prozessschritt liegen sollten."
  - "Ihr könnt begründen, welche Rechte eine Anlage auf ihrer Datenbank braucht und welche nicht."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-15
---

# Teil 1: Daten erfassen und Zugang einrichten (15.12.2026)

[← Zurück zur Übersicht](block-13-14.md){ .md-button }
[Weiter zu Teil 2 →](block-13-14-teil-2.md){ .md-button .md-button--primary }

## Anforderungen A1 und A2 { .modus-miniprojekt }

### Worum geht es?

Bevor die SPS etwas speichern kann, braucht es drei Dinge: Daten, die
die SPS überhaupt sammelt, eine Datenbank mit passenden Tabellen und
einen Zugang, über den die Anlage auf diese Datenbank zugreift. Die
Datenbank liegt dabei nicht auf eurem Laptop, sondern auf dem IPC im
Rack, direkt neben der SPS.

!!! abstract "Lernziele"
    - Ihr könnt im SPS-Code zeigen, wo die Daten eines Durchlaufs
      entstehen.
    - Ihr könnt euch mit SSMS mit einem SQL Server auf einem anderen
      Gerät verbinden und dort eine Datenbank anlegen.
    - Ihr könnt abwägen, ob Prozessdaten in einer breiten Tabelle oder
      in mehreren Tabellen je Prozessschritt liegen sollten.
    - Ihr könnt begründen, welche Rechte eine Anlage auf ihrer Datenbank
      braucht und welche nicht.

---

### 1.1 Wo der Prozess schon Daten sammelt <span class="zeitangabe">ca. 10 Min.</span> { data-toc-label="1.1 Wo der Prozess schon Daten sammelt" }

!!! info "Anforderung A1"
    Die Daten eines Durchlaufs werden strukturiert erfasst und in einem
    passenden Datenmodell abgelegt.

👥 **Gemeinsam:** Der Start-Stand sammelt bereits Messdaten, es
speichert sie nur nicht. Alle Werte eines Durchlaufs landen in einer
Variablen vom Typ `ST_Durchlauf` (Ordner DUTs). Am Ende eines
Durchlaufs kopiert `FB_Prozess` sie nach `stLetzterDurchlauf` und setzt
`bDurchlaufFertig` für genau einen Zyklus auf `TRUE`. Diese beiden
Ausgänge sind die Stelle, an der später die Datenbank andockt.

✏️ **In der Gruppe:** Öffnet `ST_Durchlauf` und `FB_Prozess`. Sucht im
Abschnitt „4. Schrittkette“ alle Stellen, an denen `stDurchlauf`
beschrieben wird, und füllt die Tabelle aus.

| Element von `ST_Durchlauf` | In welchem Schritt (`E_Schritt`) gesetzt? | Wann genau? |
|---|---|---|
| `fGewicht`, `tWiegedauer`, `bWiegenOk` | | |
| `tZufuhrZwischenzeit` | | |
| `tZufuhrDauer`, `bZufuhrOk` | | |
| `fStarttemperatur` | | |
| `aTemperatur`, `nAnzTemperaturwerte` | | |
| `tHeizdauer`, `bHeizenOk` | | |
| `tAbtransportDauer`, `bAbtransportOk` | | |

Das Element `eFehler` müsst ihr nicht suchen: Die Schrittkette merkt sich
einen Fehler zunächst in `eNeuerFehler`, erst Abschnitt 5 überträgt ihn
nach `stDurchlauf.eFehler` und beendet den Durchlauf.

Beantwortet außerdem: Was passiert heute mit den Daten in
`stLetzterDurchlauf`, wenn der nächste Durchlauf endet?

??? note "Musterlösung anzeigen"
    | Element | Schritt | Wann genau? |
    |---|---|---|
    | `fGewicht`, `tWiegedauer`, `bWiegenOk` | `WIEGEN_AKTIV` | sobald die Waage einen stabilen Wert meldet (Steady State) |
    | `tZufuhrZwischenzeit` | `ZUFUHR_AKTIV` | wenn das Werkstück Sensor B21 erreicht |
    | `tZufuhrDauer`, `bZufuhrOk` | `ZUFUHR_AKTIV` | wenn das Werkstück B22 (Ofen) erreicht |
    | `fStarttemperatur` | `HEIZEN_WARTEN` | beim Druck auf Taster 3, also beim Einschalten der Lampe |
    | `aTemperatur`, `nAnzTemperaturwerte` | `HEIZEN_AKTIV` | alle 200 ms (Abtastzeit) ein neuer Wert |
    | `tHeizdauer`, `bHeizenOk` | `HEIZEN_AKTIV` | wenn die Zieltemperatur überschritten ist |
    | `tAbtransportDauer`, `bAbtransportOk` | `ABTRANSPORT_AKTIV` | wenn das Werkstück B23 erreicht |

    Geleert wird `stDurchlauf`, wenn in `WIEGEN_WARTEN` ein neues
    Werkstück erkannt wird, und noch einmal direkt nach dem Kopieren
    in `stLetzterDurchlauf` (Abschnitt 5). Bei einem Abbruch bleiben die bis dahin
    gesammelten Teilwerte erhalten, die `...Ok`-Flags zeigen, welche
    Schritte fertig wurden.

    `stLetzterDurchlauf` hält die Daten des zuletzt beendeten
    Durchlaufs bereit, bis der nächste Durchlauf endet und die Variable
    überschreibt. Wofür das gut ist: Eine Bedienoberfläche (HMI) an der
    Anlage könnte daraus die Werte des letzten Teils anzeigen, etwa
    Gewicht, Heizdauer und Fehlercode. Diese HMI gibt es hier nicht, die
    Variable ist aber genau dafür gedacht. Gespeichert wird nichts: Nach
    dem nächsten Durchlauf sind die alten Werte verloren.

---

### 1.2 Die Datenbank auf dem IPC anlegen <span class="zeitangabe">ca. 15 Min.</span> { data-toc-label="1.2 Die Datenbank auf dem IPC anlegen" }

👥 **Gemeinsam:** Auf dem IPC jedes Racks läuft ein SQL Server. Dort legt
ihr die Datenbank an, mit SSMS von eurem Laptop aus. Bisher lagen Server
und SSMS immer auf demselben Rechner. Jetzt verbindet ihr euch über das
Netzwerk mit einem anderen Gerät, so wie es in einem Betrieb üblich ist.

✏️ **In der Gruppe:**

**1. IP-Adresse des IPC herausfinden.** Meldet euch per Remotedesktop
am IPC an, wie ihr es aus dem Modul „Industrielle Steuerungstechnik“
kennt. Öffnet dort eine Eingabeaufforderung (`cmd`) und gebt
`ipconfig` ein. Notiert die **IPv4-Adresse** des Netzwerkadapters, über
den euer Laptop mit dem IPC verbunden ist. Die Remotedesktop-Sitzung
könnt ihr danach schließen.

**2. Mit SSMS verbinden.** Startet SSMS auf eurem Laptop und füllt den
Verbindungsdialog so aus:

| Feld | Eintrag |
|---|---|
| Servername | die IPv4-Adresse des IPC |
| Authentifizierung | SQL Server-Authentifizierung |
| Anmeldename | `sa` |
| Kennwort | wird im Termin bekanntgegeben |
| Verschlüsselung / Serverzertifikat | **Serverzertifikat vertrauen** anhaken |

Der SQL Server auf dem IPC hat kein Zertifikat einer offiziellen Stelle.
Ohne den Haken bricht SSMS die Verbindung deshalb ab.

**3. Das Datenmodell ansehen.** Bevor ihr die Tabellen anlegt, schaut
ihr euch an, wie die Daten eines Durchlaufs abgelegt werden sollen. Das
Relationenmodell liegt als drawDB-Datei bereit. Öffnet
[drawDB](https://www.drawdb.app/editor), wählt als Datenbank **MSSQL**
und im Dialog „Neues Diagramm erstellen“ die Kachel **JSON**. Dort ladet
ihr die Datei hoch. In einem schon geöffneten Diagramm geht es auch über
**Datei → Importieren**.

[⬇ Datenmodell als drawDB-Datei (.ddb)](code/aufg-12-datenmodell.ddb)

Im Überblick:

| Tabelle | Inhalt | je Durchlauf |
|---|---|---|
| `DURCHLAUF` | Kopf: Nummer, Start- und Endzeit, Fehlercode, Parametersatz, Eingangszeit in der DB | 1 Zeile |
| `WIEGUNG` | Gewicht und Dauer des Wiegens | 1 Zeile |
| `TRANSPORT` | Dauer von Zufuhr (`Z`) und Abtransport (`A`) | 0 bis 2 Zeilen |
| `HEIZVORGANG` | Starttemperatur und Heizdauer | 0 oder 1 Zeile |
| `TEMPERATURWERT` | Temperaturverlauf während des Heizens | 0 bis 50 Zeilen |
| `FEHLERART` | Katalog der Fehlercodes F01 bis F05 | – |
| `PROZESSPARAMETER` | Parametersätze (Zieltemperatur, Zeitgrenzen, …) | – |

✏️ **In der Gruppe, kurz:** Man hätte auch alles in **eine** breite
Tabelle `DURCHLAUF` schreiben können, mit einer Spalte je Wert. Stellt
Vor- und Nachteile beider Varianten gegenüber, je zwei bis drei
Stichpunkte genügen.

??? note "Musterlösung anzeigen"
    | | Eine breite Tabelle | Eine Tabelle je Prozessschritt |
    |---|---|---|
    | **Pro** | einfach zu verstehen; ein INSERT je Durchlauf; Abfragen ohne JOIN | keine Spalten, die bei Abbrüchen leer bleiben; Temperaturverlauf als eigene Zeilen statt 50 Spalten; neue Prozessschritte kommen als neue Tabelle dazu, bestehende bleiben unverändert; Auswertungen je Schritt sind einfach |
    | **Contra** | viele NULL-Werte bei abgebrochenen Durchläufen; der Temperaturverlauf passt nicht in feste Spalten (wie viele?); jede Änderung am Prozess ändert die eine große Tabelle | mehrere INSERTs je Durchlauf, die zusammengehören (dazu mehr in Schritt 5); Abfragen brauchen JOINs |

    Technisch möglich ist beides. Sinnvoll ist die Aufteilung vor allem
    wegen des Temperaturverlaufs (eine 1:n-Beziehung) und weil Durchläufe
    an jeder Stelle abbrechen können. Den Preis zahlt die SPS: Sie muss
    mehrere Tabellen beschreiben, und zwar so, dass nichts halb
    gespeichert wird.

**4. Skripte ausführen.** Ladet die drei Skripte herunter, öffnet sie in
SSMS und führt sie nacheinander aus. Sie legen die Datenbank
`Demonstrator`, die Tabellen und die Startdaten an.

[⬇ 01_datenbank_anlegen.sql](code/aufg-12-sql-01_datenbank_anlegen.sql)
[⬇ 02_tabellen_anlegen.sql](code/aufg-12-sql-02_tabellen_anlegen.sql)
[⬇ 03_startdaten.sql](code/aufg-12-sql-03_startdaten.sql)

??? example "Skript 02 ansehen: die Tabellen"

    ```sql
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-02_tabellen_anlegen.sql"
    ```

**5. Prüfen.** Im Objekt-Explorer erscheint die Datenbank `Demonstrator`
mit sieben Tabellen. `SELECT * FROM PROZESSPARAMETER;` liefert eine
Zeile mit den Startwerten der Anlage.

---

### 2 Ein eigener Zugang für die Anlage <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="2 Ein eigener Zugang für die Anlage" }

!!! info "Anforderung A2"
    Die Anlage greift mit einem eigenen Zugang auf die Datenbank zu,
    nicht mit einem Administrator-Zugang.

👥 **Gemeinsam:** Mit `sa` darf man auf dem Server alles, auch Tabellen
löschen. Bekäme die SPS diesen Zugang, könnte ein Programmfehler oder
ein Angreifer im Anlagennetz die ganze Datenbank zerstören. Die Anlage
bekommt deshalb wie in Termin 4 einen eigenen Login `l_sps`, einen
Benutzer `u_sps` und eine Rolle `r_sps`, die genau die nötigen Rechte
hat.

✏️ **In der Gruppe:** Was muss die Anlage dürfen?

<quiz>
Welche Rechte sollte die Anlage (`u_sps`) auf der Datenbank haben? (Mehrfachauswahl möglich)

- [ ] gespeicherte Messwerte nachträglich ändern (`UPDATE`)
  > Nein: Was einmal gemessen wurde, darf die Anlage nicht mehr ändern. Sonst taugen die Daten nicht als Nachweis.
- [x] neue Durchläufe in `DURCHLAUF` eintragen
- [ ] alte Durchläufe löschen (`DELETE`)
  > Nein: Aufräumen ist Aufgabe der Datenbankverwaltung, nicht der Anlage.
- [x] die Parametersätze in `PROZESSPARAMETER` lesen
- [ ] neue Parametersätze anlegen
  > Nein: Parametersätze legt die Produktion an. Die Anlage liest sie nur.
- [ ] die gespeicherten Messwerte lesen
  > Nein: Die Anlage schreibt die Messwerte nur. Lesen wollen sie andere, zum Beispiel die Qualitätssicherung.
- [x] Messwerte in `WIEGUNG`, `TRANSPORT`, `HEIZVORGANG` und `TEMPERATURWERT` eintragen
- [ ] Tabellen anlegen oder ändern
  > Nein: Die Struktur der Datenbank legt ihr mit dem Admin-Zugang fest.
- [x] die höchste bereits vergebene Laufnummer lesen
- [ ] neue Fehlerarten in `FEHLERART` eintragen
  > Nein: Der Fehlerkatalog ist Stammdaten und passt zu den Fehlercodes im SPS-Programm.
</quiz>

!!! warning "Vor dem Ausführen: Kennwort für `l_sps` festlegen"
    Das Skript enthält in der Zeile mit `CREATE LOGIN` den Platzhalter
    `<euer Kennwort>`. Sucht euch als Gruppe ein eigenes Kennwort aus
    und tragt es dort zwischen den Hochkommas ein. Nehmt mindestens
    8 Zeichen mit Groß- und Kleinbuchstaben und Ziffern, ein zu
    einfaches Kennwort kann SQL Server ablehnen. Notiert es euch: In
    Teil 2 tragt ihr es im Configurator ein.

Führt jetzt das Skript 04 aus. Am Ende zeigt das Skript alle Rechte
der Rolle `r_sps`. Vergleicht sie mit eurer Auswahl.

[⬇ 04_nutzer_und_rechte.sql](code/aufg-12-sql-04_nutzer_und_rechte.sql)

??? example "Skript 04 ansehen"

    ```sql
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-04_nutzer_und_rechte.sql"
    ```

??? note "Warum liest die Anlage über eine Sicht?"
    Die SPS braucht aus `DURCHLAUF` nur die Laufnummern. Naheliegend
    wäre ein Leserecht nur auf diese Spalte. In SSMS funktioniert das,
    über den TwinCAT Database Server aber nicht: Er liest bei einer
    Abfrage die Struktur der ganzen Tabelle und scheitert an den
    gesperrten Spalten. Die Sicht `V_DURCHLAUF_NR` enthält deshalb nur
    die erlaubten Spalten, und die Anlage bekommt das Leserecht auf die
    Sicht statt auf die Tabelle.

---

[← Zurück zur Übersicht](block-13-14.md){ .md-button }
[Weiter zu Teil 2: Die Verbindung →](block-13-14-teil-2.md){ .md-button .md-button--primary }
