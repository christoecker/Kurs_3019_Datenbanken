---
typ: theoriephase-block
termin: 7
block_id: "13-14"
datum: "2026-12-15"
kurztitel: "SPS trifft Datenbank – Teil 4"
thema: "Transaktion beim Schreiben eines Durchlaufs, Schreiben über eine gespeicherte Prozedur, Rechte auf EXECUTE beschränken"
lernziele:
  - "Ihr könnt an einem Beispiel zeigen, wie ohne Transaktion unvollständige Daten entstehen, und erklären, was BEGIN TRANSACTION, COMMIT und XACT_ABORT bewirken."
  - "Ihr könnt begründen, warum eine Anlage besser über eine gespeicherte Prozedur schreibt als mit eigenen INSERT-Anweisungen."
  - "Ihr könnt erklären, warum die Anlage nach der Umstellung nur noch das Recht EXECUTE braucht."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-15
---

# Teil 4: Transaktion und Prozedur (15.12.2026)

[← Zurück zu Teil 3](block-13-14-teil-3.md){ .md-button }
[Weiter zu Teil 5 →](block-13-14-teil-5.md){ .md-button .md-button--primary }

## Anforderungen A5 und A6 { .modus-miniprojekt }

### Worum geht es?

Die SPS speichert jetzt alles. Aber noch nicht zuverlässig: Geht
mitten im Schreiben etwas schief, bleibt ein halber Durchlauf in der
Datenbank stehen. Das provoziert ihr absichtlich und behebt es mit einer
Transaktion. Danach räumt ihr auf: Die SPS gibt das Zusammensetzen von
INSERTs ab und ruft nur noch eine Prozedur in der Datenbank auf. Damit
kann sie auch fast alle Rechte abgeben.

!!! abstract "Lernziele"
    - Ihr könnt an einem Beispiel zeigen, wie ohne Transaktion
      unvollständige Daten entstehen, und erklären, was
      `BEGIN TRANSACTION`, `COMMIT` und `XACT_ABORT` bewirken.
    - Ihr könnt begründen, warum eine Anlage besser über eine
      gespeicherte Prozedur schreibt als mit eigenen INSERT-Anweisungen.
    - Ihr könnt erklären, warum die Anlage nach der Umstellung nur noch
      das Recht `EXECUTE` braucht.

<!-- Rettungsstand vorerst gestrichen
!!! tip "Rettungsstand für Teil 4"
    SPS-Code nach Teil 3 (alle Messwerte, noch ohne Transaktion):
    TODO: Link auf code/aufg-12-stand-teil-4.xml ergänzen, sobald der PLCopen-Export vorliegt
    *Download folgt.* Nötige Bibliotheken: `Tc3_Database`,
    `Tc2_Utilities`. In der Datenbank: Skripte 01 bis 04 aus Teil 1.
-->

---

### 5 Ein halber Durchlauf <span class="zeitangabe">ca. 15 Min.</span> { data-toc-label="5 Ein halber Durchlauf" }

!!! info "Anforderung A5"
    Ein Durchlauf steht entweder vollständig in der Datenbank oder gar
    nicht.

👥 **Gemeinsam:** Der SQL-Text aus Schritt 4.3 enthält bis zu sechs
INSERTs. SQL Server führt sie nacheinander aus. Scheitert eines davon,
etwa weil ein Wert gegen eine Regel verstößt oder ein Recht fehlt,
passiert mit den anderen etwas, das ihr jetzt selbst herausfindet.

✏️ **In der Gruppe – Fehler provozieren:**

**1. Vorhersage.** Ihr nehmt der SPS das Recht, in `TEMPERATURWERT` zu
schreiben. Alle anderen Rechte bleiben. Dann fahrt ihr einen
vollständigen Durchlauf mit Heizen.

<quiz>
Was steht nach dem Durchlauf in der Datenbank?

- [ ] gar nichts, weil der SQL-Text als Ganzes abgelehnt wird
  > SQL Server prüft die Rechte nicht vorab für den ganzen Text, sondern bei jeder einzelnen Anweisung.
- [ ] die Kopfzeile und die Zeilen in WIEGUNG, TRANSPORT und HEIZVORGANG, aber keine Temperaturwerte und kein Abtransport
  > Ein fehlendes Recht lässt nur die eine Anweisung scheitern. SQL Server macht danach mit der nächsten weiter, also wird auch der Abtransport eingetragen.
- [x] alles außer den Temperaturwerten
- [ ] alles, die Temperaturwerte werden später nachgetragen
  > Niemand trägt etwas nach. Die SPS bekommt einen Fehler und verwirft den Durchlauf.
</quiz>

**2. Ausprobieren.** Führt in SSMS (als `sa`) aus:

```sql
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-transaktion-test.sql:entziehen"
```

Fahrt einen vollständigen Durchlauf. LED 5 blinkt danach schnell, in
`fbDatenbank.sMeldung` steht eine Fehlermeldung. Prüft mit Skript 92,
was in der Datenbank steht, und vergleicht mit eurer Vorhersage.
Quittiert den Fehler mit Schalter 5 aus.

✏️ **In der Gruppe:** Wer würde später über diesen Durchlauf stolpern?
Nennt ein Beispiel, bei dem eine Auswertung dadurch falsch wird.

??? note "Musterlösung anzeigen"
    In der Datenbank steht ein Durchlauf ohne Fehlercode, mit Wiegung,
    Zufuhr, Heizvorgang und Abtransport, aber ohne einen einzigen
    Temperaturwert. Das INSERT in `TEMPERATURWERT` ist gescheitert, das
    INSERT für den Abtransport danach lief trotzdem. Wer zum Beispiel
    die durchschnittliche Heizkurve auswertet oder für jedes Teil einen
    Nachweis über den Temperaturverlauf braucht, bekommt falsche oder
    lückenhafte Ergebnisse, ohne es zu merken.
    Für die SPS ist der Durchlauf dagegen verworfen. SPS und Datenbank
    widersprechen sich jetzt. Genau so entstehen in echten Anlagen
    Daten, denen niemand mehr traut.

👥 **Gemeinsam:** Eine **Transaktion** fasst mehrere Anweisungen zu einer
Einheit zusammen: Entweder werden alle wirksam oder keine.

- `BEGIN TRANSACTION` beginnt die Einheit.
- `COMMIT TRANSACTION` macht alle Änderungen dauerhaft.
- `SET XACT_ABORT ON` ändert, wie SQL Server auf einen Fehler
  reagiert. Ohne diese Einstellung scheitert bei vielen Fehlern, etwa
  einem fehlenden Recht, nur die eine Anweisung, und die nächste läuft
  weiter. Mit `XACT_ABORT ON` bricht SQL Server beim ersten Fehler den
  ganzen Text ab und rollt alles seit `BEGIN TRANSACTION` zurück.

In der SPS ändern sich dafür nur zwei Stellen in `SqlAufbauen`. Der
Anfang des SQL-Textes wird von

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a43-anfang"
```

zu

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a51-anfang"
```

und am Ende kommt eine Zeile dazu:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a51-ende"
```

**3. Code einfügen.** Ersetzt die Implementierung von `FB_Datenbank`
(nur ein Kommentar ändert sich) und Deklaration und Implementierung der
Methode `SqlAufbauen`.

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="84"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-5-1.st:FB_Datenbank-impl"
    ```

??? example "Zum Einfügen: Methode `SqlAufbauen` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="2"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-5-1.st:FB_Datenbank-SqlAufbauen-dekl"
    ```

??? example "Zum Einfügen: Methode `SqlAufbauen` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="6-7 87"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-5-1.st:FB_Datenbank-SqlAufbauen-impl"
    ```

**4. Noch einmal versuchen.** Das Recht bleibt entzogen. Verbindet neu,
fahrt wieder einen vollständigen Durchlauf und prüft mit Skript 92.
Gebt danach das Recht zurück und fahrt einen letzten Durchlauf zur
Kontrolle:

```sql
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-transaktion-test.sql:zurueck"
```

??? note "Musterlösung anzeigen"
    Mit Transaktion steht vom gescheiterten Durchlauf **nichts** in der
    Datenbank, auch keine Kopfzeile. Die SPS meldet den Fehler und zählt
    den Durchlauf in `nVerworfen`. SPS und Datenbank sind sich jetzt
    einig: Der Durchlauf fehlt in beiden. Ganz gelöst ist das Problem
    damit noch nicht, der Durchlauf ist ja verloren. Aber es gibt keine
    halben Daten mehr. Wie man auch den Verlust verhindert, besprecht
    ihr in Teil 5.

---

### 6.1 Schreiben über eine Prozedur <span class="zeitangabe">ca. 12 Min.</span> { data-toc-label="6.1 Schreiben über eine Prozedur" }

!!! info "Anforderung A6"
    Die Anlage kann nur über eine festgelegte Schnittstelle schreiben
    und hat nur die Rechte, die sie dafür braucht.

👥 **Gemeinsam:** Bisher weiß die SPS sehr viel über die Datenbank: alle
Tabellen- und Spaltennamen, welche Zeilen bei welchem Fehler entstehen,
wie eine Transaktion geht. Eine **gespeicherte Prozedur** dreht das um.
Die Logik liegt in der Datenbank, die SPS ruft sie nur noch auf und
übergibt ihre Werte.

Am Weg dorthin ändert sich für die SPS wenig: Sie setzt weiterhin einen
Text in `sSql` zusammen und schickt ihn mit `Execute`. In diesem Text
stehen aber keine INSERT-Anweisungen mehr, sondern nur noch **der
Aufruf der Prozedur**: `EXEC` und der Name der Prozedur, danach jeder
Parameter mit Namen und Wert. Diesen Aufruf baut die neue Methode
`AufrufAufbauen` zusammen. So beginnt sie:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a61-kopf"
```

Fertig zusammengesetzt steht in `sSql` zum Beispiel der folgende Text.
In `sSql` ist er eine einzige Zeile, hier ist er zum Lesen umgebrochen:

```sql
EXEC dbo.P_DURCHLAUF_SPEICHERN
    @sps_lfd_nr = 7, @start_filetime = 134418012600000000,
    @ende_filetime = 134418012740000000, @fehler_code = 0,
    @gewicht_g = 24.8, @wiegen_ms = 1210, @zufuhr_ms = 3020,
    @zufuhr_b21_ms = 1480, @heizen_ms = 2400, @starttemperatur_c = 28.7,
    @abtransport_ms = 1990, @abtastung_ms = 200,
    @temperaturen = N'[287,291,296]'
```

Wo ein Schritt nicht stattgefunden hat, etwa nach einem Abbruch,
übergibt die SPS `-1`. Was daraus in den Tabellen wird, entscheidet die
Prozedur.

Die Prozedur `P_DURCHLAUF_SPEICHERN` entscheidet selbst, welche Zeilen
sie anlegt, und arbeitet in einer Transaktion. Den Temperaturverlauf
bekommt sie als eine Liste im JSON-Format, zum Beispiel
`'[287,291,296]'` (Zehntelgrad). Eine zweite, kleine Prozedur
`P_LETZTE_NR` liefert die höchste Laufnummer. Sie wird über einen
eigenen Baustein `FB_SQLStoredProcedureEvt` aufgerufen.

Führt in SSMS (als `sa`) das Skript 05 aus. Es legt beide Prozeduren an
und gibt der Rolle `r_sps` das Recht, sie auszuführen.

[⬇ 05_prozeduren.sql](code/aufg-12-sql-05_prozeduren.sql)

??? example "Skript 05 ansehen"

    ```sql
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-05_prozeduren.sql"
    ```

✏️ **In der Gruppe – Vergleichen und bewerten:** Einfacher wird der
SPS-Code kaum. Warum lohnt sich die Prozedur trotzdem? Vergleicht beide
Wege und vervollständigt die Tabelle.

| Gesichtspunkt | SQL-Text aus der SPS (bis Schritt 5) | Prozedur (ab 6.1) |
|---|---|---|
| Was muss die SPS über die Tabellen wissen? | | |
| Eine Spalte wird umbenannt oder eine Tabelle geteilt. Was muss geändert werden? | | |
| Welche Rechte braucht der Zugang der Anlage? | | |
| Wo kann man das Schreiben ohne Anlage testen? | | |
| Wer stellt sicher, dass ein Durchlauf ganz oder gar nicht gespeichert wird? | | |

??? note "Musterlösung anzeigen"
    | Gesichtspunkt | SQL-Text aus der SPS | Prozedur |
    |---|---|---|
    | Wissen über die Tabellen | alle Tabellen, Spalten und Regeln | nur Name und Parameter der Prozedur |
    | Änderung am Datenmodell | SPS-Programm ändern, übersetzen, auf jede Anlage laden | nur die Prozedur anpassen, die Anlage merkt nichts |
    | Rechte | INSERT auf fünf Tabellen, SELECT auf die Sicht | nur EXECUTE auf zwei Prozeduren |
    | Testen | nur über die Anlage | direkt in SSMS mit `EXEC` |
    | Ganz oder gar nicht | die SPS, über den richtigen Text | die Datenbank selbst |

    Der Kern: Die Prozedur ist eine **Schnittstelle**. SPS-Team und
    Datenbank-Team können unabhängig voneinander arbeiten, solange sich
    die Schnittstelle nicht ändert. Und die Anlage kann nur noch genau
    das tun, wofür die Prozedur gebaut ist.

<!--
??? info "Warum ein Aufruf als Text?"
    Eigentlich kann `FB_SQLStoredProcedureEvt` Parameter direkt und mit
    Datentyp übergeben. Am Rack scheiterte das aber, sobald ein
    Parameter kein `INT` war („Ungültige Parametergröße“). Für
    `P_LETZTE_NR` ohne Parameter funktioniert der Baustein, deshalb
    wird er dort verwendet. Bei `P_DURCHLAUF_SPEICHERN` schickt die SPS
    den Aufruf als Text `EXEC …`, wie bisher die INSERTs. Auch das ist
    ein Stück Praxis: Nicht jede Funktion einer Bibliothek hält, was
    die Dokumentation verspricht.
-->

**Code einfügen.**

1. Ersetzt Deklaration und Implementierung von `FB_Datenbank`.
2. Legt die neue Methode `AufrufAufbauen` an und ersetzt Deklaration
   und Implementierung.
3. **Löscht** die Methode `SqlAufbauen` (Rechtsklick → Löschen). Sie
   wird nicht mehr gebraucht.

??? example "Zum Einfügen: `FB_Datenbank` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="2-8 29 31 33-34 36-37 42 47-51"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-6-1.st:FB_Datenbank-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="35 45-48 55-64 66 84 88 94 109-112 114 133-135 142-145 155"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-6-1.st:FB_Datenbank-impl"
    ```

??? example "Zum Einfügen: Methode `AufrufAufbauen` – Deklaration"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-6-1.st:FB_Datenbank-AufrufAufbauen-dekl"
    ```

??? example "Zum Einfügen: Methode `AufrufAufbauen` – Implementierung"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-6-1.st:FB_Datenbank-AufrufAufbauen-impl"
    ```

**Testen.** Fahrt einen vollständigen Durchlauf und einen mit Fehler.
Schaut online in `fbDatenbank.sSql`, wie der Aufruf aussieht, und prüft
mit Skript 92, dass die Daten wie vorher ankommen.

---

### 6.2 Nur noch EXECUTE <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="6.2 Nur noch EXECUTE" }

👥 **Gemeinsam:** Die SPS schreibt jetzt nur noch über die Prozeduren.
Die Rechte aus Schritt 2 auf die Tabellen braucht sie nicht mehr. Dass
die Prozedur trotzdem in die Tabellen schreiben darf, liegt an der
**Besitzverkettung**: Prozedur und Tabellen gehören demselben Besitzer
(`dbo`). Wer die Prozedur ausführen darf, für den prüft SQL Server die
Rechte auf die Tabellen darin nicht noch einmal.

✏️ **In der Gruppe – Vorhersage:** Skript 06 entzieht der Rolle `r_sps`
alle INSERT-Rechte und das Leserecht auf die Sicht. Welche Rechte
bleiben übrig? Notiert sie, führt dann das Skript aus und vergleicht mit
der Rechteliste, die es am Ende anzeigt.

[⬇ 06_rechte_nur_execute.sql](code/aufg-12-sql-06_rechte_nur_execute.sql)

??? example "Skript 06 ansehen"

    ```sql
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-06_rechte_nur_execute.sql"
    ```

Fahrt danach einen Durchlauf. Er wird weiterhin gespeichert, obwohl die
SPS keine Tabelle mehr direkt beschreiben darf.

??? note "Musterlösung anzeigen"
    Übrig bleiben `EXECUTE` auf `P_LETZTE_NR` und
    `P_DURCHLAUF_SPEICHERN` und `SELECT` auf `PROZESSPARAMETER`. Das
    Leserecht auf die Parametersätze braucht die Anlage in Teil 5.

    Selbst wer jetzt den Zugang der Anlage samt Passwort erbeutet, kann
    damit nur neue Durchläufe über die Prozedur anlegen. Lesen,
    Ändern oder Löschen von Messdaten ist nicht möglich.

---

[← Zurück zu Teil 3](block-13-14-teil-3.md){ .md-button }
[Weiter zu Teil 5: Anlage und Datenbank im Zusammenspiel →](block-13-14-teil-5.md){ .md-button .md-button--primary }
