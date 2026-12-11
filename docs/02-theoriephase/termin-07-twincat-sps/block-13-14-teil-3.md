---
typ: theoriephase-block
termin: 7
block_id: "13-14"
datum: "2026-12-15"
kurztitel: "SPS trifft Datenbank – Teil 3"
thema: "Aus der SPS lesen (SELECT, Ergebnisstruktur) und schreiben (INSERT der Kopfzeile, Detailzeilen und Temperaturverlauf)"
lernziele:
  - "Ihr könnt die Schritte nennen, mit denen die SPS ein Abfrageergebnis liest, und eine passende Ergebnisstruktur angeben."
  - "Ihr könnt erklären, wie die SPS einen SQL-Text aus ihren Daten zusammensetzt und an die Datenbank schickt."
  - "Ihr könnt erklären, wie die Detailzeilen eines Durchlaufs ihre durchlauf_id bekommen und warum der Temperaturverlauf in einem einzigen INSERT gesendet wird."
  - "Ihr könnt den Speicherbedarf einer Messdatenerfassung grob abschätzen."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-15
---

# Teil 3: Lesen und Schreiben (15.12.2026)

[← Zurück zu Teil 2](block-13-14-teil-2.md){ .md-button }
[Weiter zu Teil 4 →](block-13-14-teil-4.md){ .md-button .md-button--primary }

## Anforderung A4 { .modus-miniprojekt }

### Worum geht es?

Die Verbindung steht. Jetzt soll sie etwas tun: Zuerst liest die SPS
einen Wert aus der Datenbank, dann schreibt sie jeden Durchlauf hinein,
erst die Kopfzeile, dann alle Messwerte. An diesen drei Schritten seht
ihr die beiden Grundmuster jeder SPS-Datenbank-Kopplung: Lesen mit
Ergebnisstruktur und Schreiben mit selbst zusammengesetztem SQL-Text.

!!! abstract "Lernziele"
    - Ihr könnt die Schritte nennen, mit denen die SPS ein
      Abfrageergebnis liest, und eine passende Ergebnisstruktur angeben.
    - Ihr könnt erklären, wie die SPS einen SQL-Text aus ihren Daten
      zusammensetzt und an die Datenbank schickt.
    - Ihr könnt erklären, wie die Detailzeilen eines Durchlaufs ihre
      `durchlauf_id` bekommen und warum der Temperaturverlauf in einem
      einzigen INSERT gesendet wird.
    - Ihr könnt den Speicherbedarf einer Messdatenerfassung grob
      abschätzen.

<!-- Rettungsstand vorerst gestrichen
!!! tip "Rettungsstand für Teil 3"
    SPS-Code nach Teil 2 (Verbindung steht):
    TODO: Link auf code/aufg-12-stand-teil-3.xml ergänzen, sobald der PLCopen-Export vorliegt
    *Download folgt.* Nötige Bibliothek: `Tc3_Database`. In der
    Datenbank: Skripte 01 bis 04 aus Teil 1, im Configurator die
    Einstellungen aus Schritt 3.1.
-->

---

### 4.1 Aus der Datenbank lesen <span class="zeitangabe">ca. 12 Min.</span> { data-toc-label="4.1 Aus der Datenbank lesen" }

!!! info "Anforderung A4"
    Jeder Durchlauf wird mit einer eindeutigen Nummer, Zeitstempeln und
    allen Messwerten gespeichert.

👥 **Gemeinsam:** Jeder Durchlauf bekommt eine fortlaufende Nummer der
SPS, `sps_lfd_nr`. Damit die Zählung nach einem Neustart der SPS nicht
wieder bei 1 beginnt, liest die SPS nach dem Verbinden einmal die
höchste schon vergebene Nummer und zählt von dort weiter:

```sql
SELECT ISNULL(MAX(sps_lfd_nr), 0) AS max_nr FROM V_DURCHLAUF_NR
```

Das Ergebnis einer Abfrage ist eine Tabelle. Die SPS kann damit nur
etwas anfangen, wenn sie vorher weiß, wie eine Ergebniszeile aussieht.
Dafür gibt es eine **Ergebnisstruktur**: je Spalte ein Element, in
derselben Reihenfolge, mit passendem Datentyp (`INT` wird zu `DINT`).
Das kennt ihr schon aus dem Query Editor in Schritt 3.1.

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-1.st:ST_MaxNr-dekl"
```

Die Bausteine des Database Server sind Funktionsbausteine mit
**Methoden**. Eine Methode ruft ihr wie eine Funktion auf, mit dem Namen
der Instanz davor, zum Beispiel `fbSqlDatenbank.Connect(...)`. Für das
Lesen braucht `FB_Datenbank` drei Instanzen:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a41-dekl"
```

| Instanz | Typ | Aufgabe |
|---|---|---|
| `fbSqlDatenbank` | `FB_SQLDatabaseEvt` | baut die Verbindung zur Datenbank-ID auf und koppelt Befehle an sie |
| `fbSqlBefehl` | `FB_SQLCommandEvt` | schickt einen SQL-Text an die Datenbank |
| `fbSqlErgebnis` | `FB_SQLResultEvt` | holt Zeilen eines Abfrageergebnisses ab |

So arbeiten sie zusammen, wenn die SPS die höchste Nummer liest. Jeder
Aufruf ist asynchron wie `Connect` in Teil 2: Die SPS ruft die Methode
in jedem Zyklus erneut auf, bis sie `TRUE` liefert.

```mermaid
sequenceDiagram
    participant SK as Schrittkette in FB_Datenbank
    participant DB as fbSqlDatenbank
    participant BF as fbSqlBefehl
    participant ER as fbSqlErgebnis
    participant DS as Database Server
    SK->>DB: Schritt 10: Connect(Datenbank-ID)
    DB->>DS: Verbindung aufbauen
    DS-->>DB: verbunden
    SK->>DB: Schritt 11: CreateCmd(fbSqlBefehl)
    Note over DB,BF: fbSqlBefehl nutzt ab jetzt diese Verbindung
    SK->>BF: Schritt 12: ExecuteDataReturn(SELECT ..., fbSqlErgebnis)
    BF->>DS: SELECT ausführen
    DS-->>BF: Ergebnis liegt bereit
    SK->>ER: Schritt 13: Read(..., stMaxNr)
    ER->>DS: erste Zeile holen
    DS-->>ER: Zeile
    ER-->>SK: Werte stehen in stMaxNr
    Note over SK: nLetzteNr := stMaxNr.nMaxNr
```

✏️ **In der Gruppe – Reihenfolge ordnen:** Zur Wiederholung: Bringt die
Schritte, mit denen die SPS die höchste Nummer liest, in die richtige
Reihenfolge, ohne nach oben zu schauen.

<quiz>
In welcher Reihenfolge laufen die Schritte ab? Tragt die Position (1 bis 5) ein.

- [[3]] `ExecuteDataReturn` schickt das SELECT und meldet, dass ein Ergebnis bereitliegt
- [[1]] `Connect` baut die Verbindung zur Datenbank-ID auf
- [[5]] Die SPS übernimmt `stMaxNr.nMaxNr` nach `nLetzteNr`
- [[2]] `CreateCmd` koppelt den Befehlsbaustein an die Verbindung
- [[4]] `Read` kopiert die erste Ergebniszeile in die Struktur `stMaxNr`

---
Jeder dieser Aufrufe ist asynchron und braucht deshalb einen eigenen Schritt in der Schrittkette.
</quiz>

So sehen die Schritte 11 bis 13 in der Schrittkette aus:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a41-lesen"
```

✏️ **In der Gruppe – Abfrage ändern:** Die Anlage soll nach dem
Verbinden zusätzlich anzeigen, wie viele Durchläufe schon gespeichert
sind. Ändert die Abfrage so, dass sie in derselben Zeile auch die Anzahl
liefert, und gebt die passende Ergebnisstruktur an. Probiert die Abfrage
in SSMS aus.

??? note "Musterlösung anzeigen"
    ```sql
    SELECT ISNULL(MAX(sps_lfd_nr), 0) AS max_nr,
           COUNT(*)                   AS anzahl
    FROM   V_DURCHLAUF_NR
    ```

    ```pascal
    {attribute 'pack_mode' := '1'}
    TYPE ST_MaxNr :
    STRUCT
        nMaxNr   : DINT;   // max_nr
        nAnzahl  : DINT;   // anzahl
    END_STRUCT
    END_TYPE
    ```

    `COUNT(*)` liefert immer eine Zahl, auch bei einer leeren Tabelle,
    deshalb braucht es dort kein `ISNULL`. Wichtig ist die Reihenfolge:
    Stünde `anzahl` in der Abfrage vorn, landete die Anzahl in `nMaxNr`.
    Die SPS ordnet die Werte nur nach ihrer Position zu, nicht nach dem
    Namen.

??? info "Ausblick: mehrere Zeilen lesen"
    Hier liefert die Abfrage genau eine Zeile. Liefert sie mehrere,
    liest die SPS sie in ein Array von Strukturen. Dafür muss sie vorher
    festlegen, wie viele Zeilen sie höchstens annimmt, denn die Größe
    eines Arrays steht in der SPS fest. Bei großen Ergebnissen holt sie
    die Zeilen in Portionen ab. Für eine Steuerung ist das selten nötig:
    Sie braucht meist nur einzelne Werte, etwa einen Parametersatz.

**Code einfügen.**

1. Legt im Ordner DUTs eine neue Struktur `ST_MaxNr` an und ersetzt
   ihren Inhalt.
2. Ersetzt Deklaration und Implementierung von `FB_Datenbank`.

??? example "Zum Einfügen: `ST_MaxNr`"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-1.st:ST_MaxNr-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="2-3 8-10 13-16 19-25 27-28"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-1.st:FB_Datenbank-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="1-3 15 18-20 22-30 32-41 43-50 64 72-84 86-89 94 99-101"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-1.st:FB_Datenbank-impl"
    ```

**Testen.** Verbindet mit Schalter 5. In `sMeldung` steht jetzt
„Verbunden, letzte Nr. 0“, weil noch kein Durchlauf gespeichert ist.

---

### 4.2 Die Kopfzeile schreiben <span class="zeitangabe">ca. 15 Min.</span> { data-toc-label="4.2 Die Kopfzeile schreiben" }

👥 **Gemeinsam:** Jetzt schreibt die SPS. Für jeden beendeten Durchlauf
setzt sie ein INSERT für die Tabelle `DURCHLAUF` zusammen und schickt es
mit `Execute`. Diese eine Zeile nennen wir die **Kopfzeile** des
Durchlaufs: Sie enthält alles, was den Durchlauf als Ganzes
dokumentiert, also seine laufende Nummer, Start und Ende und
gegebenenfalls den Fehlercode. Die Messwerte (Gewicht, Transportzeiten,
Heizvorgang, Temperaturverlauf) kommen in 4.3 als weitere Zeilen in
eigenen Tabellen dazu. Jede davon verweist über `durchlauf_id` auf die
Kopfzeile. Dafür braucht der Durchlauf noch zwei Zeitstempel. Die
SPS setzt sie selbst, nicht die Datenbank: Die Datenbank erfährt erst
nach dem Durchlauf davon, gemessen wird aber vorher.

So wird der Startzeitpunkt gesetzt:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a42-zeitstempel-start"
```

Und so der Endzeitpunkt:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a42-zeitstempel-ende"
```

`F_GetSystemTime()` liefert die Uhrzeit in UTC als Zahl: die Anzahl der
100-Nanosekunden-Schritte seit dem 1.1.1601, wie Windows sie intern
zählt. Die neue Funktion `F_SqlZeit` macht daraus einen Text, den SQL
Server versteht, zum Beispiel `'2026-12-15 09:41:07.250'`.

✏️ **In der Gruppe – Code kommentieren:** So setzt Schritt 20 von
`FB_Datenbank` das INSERT zusammen. Schreibt zu jeder Zeile einen kurzen
Kommentar, was sie tut. Gebt dann an, welcher Text in `sSql` steht, wenn
`nLetzteNr` = 6 ist und der Durchlauf mit Fehler F03 (Code 3)
abgebrochen ist. Die Zeitstempel kürzt ihr mit `'<start>'` und
`'<ende>'` ab.

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a42-insert"
```

??? note "Musterlösung anzeigen"
    ```pascal
    ELSIF bAuftrag THEN                         // ein Durchlauf wartet auf das Speichern
        nNeueNr := nLetzteNr + 1;               // naechste laufende Nummer
        sSql := 'INSERT INTO DURCHLAUF (...) VALUES (';   // Anfang des Befehls
        sSql := CONCAT(sSql, DINT_TO_STRING(nNeueNr));    // Nummer als Text
        sSql := CONCAT(sSql, ', ');
        sSql := CONCAT(sSql, F_SqlZeit(stAuftrag.nStartUtc)); // Startzeit als SQL-Text
        sSql := CONCAT(sSql, ', ');
        sSql := CONCAT(sSql, F_SqlZeit(stAuftrag.nEndeUtc));  // Endzeit als SQL-Text
        sSql := CONCAT(sSql, ', ');
        IF stAuftrag.eFehler = E_Fehlercode.KEIN THEN
            sSql := CONCAT(sSql, 'NULL');       // ohne Fehler: kein Fehlercode
        ELSE
            sSql := CONCAT(sSql, INT_TO_STRING(TO_INT(stAuftrag.eFehler))); // Fehlercode als Zahl
        END_IF
        sSql := CONCAT(sSql, ')');              // Befehl abschliessen
        nSchritt := 21;                         // im naechsten Schritt senden
    ```

    Ergebnis in `sSql`:

    ```sql
    INSERT INTO DURCHLAUF (sps_lfd_nr, start_utc, ende_utc, fehler_code) VALUES (7, '<start>', '<ende>', 3)
    ```

    Die SPS setzt aus ihren Variablen einen Text zusammen, den sie selbst
    nicht versteht. Ob er gültiges SQL ist, merkt erst die Datenbank. Die
    Grenze dieses Vorgehens: `CONCAT` arbeitet mit Texten von höchstens
    255 Zeichen. Für die Kopfzeile reicht das, für die Messwerte nicht.

**Code einfügen.**

1. Bindet im Bibliotheksverwalter die Bibliothek `Tc2_Utilities` ein.
   Sie enthält `FILETIME_TO_SYSTEMTIME`, das `F_SqlZeit` braucht.
2. Ersetzt die Deklaration von `ST_Durchlauf`. Neu sind die beiden
   Zeitstempel.
3. Legt im Ordner POUs eine neue Funktion `F_SqlZeit` an (Rückgabetyp
   `STRING(31)`, Sprache ST) und ersetzt Deklaration und
   Implementierung.
4. Ersetzt die Implementierung von `FB_Prozess` sowie Deklaration und
   Implementierung von `FB_Datenbank` und die Implementierung von
   `MAIN`.

??? example "Zum Einfügen: `ST_Durchlauf` (alles ersetzen)"

    ```pascal hl_lines="7-9"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:ST_Durchlauf-dekl"
    ```

??? example "Zum Einfügen: `F_SqlZeit` – Deklaration"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:F_SqlZeit-dekl"
    ```

??? example "Zum Einfügen: `F_SqlZeit` – Implementierung"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:F_SqlZeit-impl"
    ```

??? example "Zum Einfügen: `FB_Prozess` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="56 172"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:FB_Prozess-impl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="4-5 11-12 21-22 29 34-36"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:FB_Datenbank-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="2-12 14-15 68 72-88 90-102 144 146 150"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:FB_Datenbank-impl"
    ```

??? example "Zum Einfügen: `MAIN` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="17-18 20-23"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-2.st:MAIN-impl"
    ```

**Testen.** Fahrt mit Verbindung zwei bis drei Durchläufe, davon einen
mit Fehler. Prüft in SSMS (als `sa`):

```sql
SELECT * FROM DURCHLAUF ORDER BY sps_lfd_nr;
```

Fahrt dann einen Durchlauf **ohne** Verbindung (Schalter 5 aus) und
schaut auf `fbDatenbank.nVerworfen` in `MAIN`.

✏️ **In der Gruppe:** Beantwortet kurz:

1\. Warum beginnt `durchlauf_id` nicht bei 1?

2\. `eingang_utc` setzt die Datenbank selbst. Wie groß ist der Abstand
zu `ende_utc` ungefähr, und woher kommt er?

3\. Ist der Durchlauf ohne Verbindung in der Datenbank zu erkennen?

??? note "Musterlösung anzeigen"
    1\. `durchlauf_id` ist eine `IDENTITY`-Spalte. Die Testskripte haben
    schon Zeilen eingefügt und wieder zurückgerollt. Die dabei
    verbrauchten Werte vergibt SQL Server nicht neu. Nach einem
    Neustart des Servers springen die Werte oft sogar um 1000. Lückenlos
    ist nur die fachliche Nummer `sps_lfd_nr`.

    2\. Einige zehn Millisekunden: so lange dauert der Weg vom Ende des
    Durchlaufs über den Database Server bis in die Tabelle. Auffällig
    ist außerdem: Die Millisekunden der SPS-Zeitstempel enden alle auf
    dieselbe Ziffer. Die SPS erfasst Zeitpunkte nur im Zyklustakt von
    10 ms.

    3\. Nein. Die SPS hat ihm nie eine Nummer gegeben, es entsteht keine
    Lücke. Nur der Zähler `nVerworfen` in der SPS zeigt den Verlust. Ein
    Datenverlust, den man in der Datenbank nicht sieht, ist besonders
    tückisch. Darauf kommt ihr in Teil 5 zurück.

---

### 4.3 Alle Messwerte schreiben <span class="zeitangabe">ca. 15 Min.</span> { data-toc-label="4.3 Alle Messwerte schreiben" }

👥 **Gemeinsam:** Zu jedem Durchlauf gehören Zeilen in bis zu vier
weiteren Tabellen. Die SPS schickt sie mit der Kopfzeile in **einem**
SQL-Text, also in einem einzigen `Execute`. Zwei Probleme sind dafür zu
lösen:

- **Die `durchlauf_id`:** Die Detailzeilen brauchen die ID der
  Kopfzeile. Die vergibt aber erst die Datenbank. Die SPS kennt sie
  nicht und darf `DURCHLAUF` nicht einmal lesen. Deshalb lässt sie die
  Datenbank selbst einsetzen: `DECLARE @id INT = SCOPE_IDENTITY();`
  merkt sich direkt nach dem INSERT der Kopfzeile die eben vergebene ID,
  alle folgenden INSERTs verwenden `@id`.
- **Die Länge:** Der Text wird bis zu etwa 2500 Zeichen lang. `sSql` ist
  deshalb jetzt ein `STRING(4000)`, und die neue Methode `Anhaengen`
  hängt Text an, ohne an die 255-Zeichen-Grenze von `CONCAT` zu stoßen.
  Den Text baut die neue Methode `SqlAufbauen` zusammen, je Tabelle ein
  Abschnitt.

So läuft das Schreiben ab. Die Verbindung steht schon (Schritte 10
bis 13 aus 4.1). Weil nichts zurückkommt außer „fertig“, braucht es
weder `ExecuteDataReturn` noch `fbSqlErgebnis`, ein `Execute` genügt:

```mermaid
sequenceDiagram
    participant PR as FB_Prozess
    participant SK as Schrittkette in FB_Datenbank
    participant SA as SqlAufbauen / Anhaengen
    participant BF as fbSqlBefehl
    participant DS as Database Server
    participant SQ as SQL Server
    PR->>SK: bDurchlaufFertig, Daten in stDurchlauf
    Note over SK: stAuftrag := stDurchlauf, bAuftrag := TRUE
    SK->>SA: Schritt 20: SqlAufbauen()
    Note over SA: hängt Abschnitt für Abschnitt an sSql an
    SA-->>SK: kompletter SQL-Text steht in sSql
    SK->>BF: Schritt 21: Execute(sSql)
    BF->>DS: SQL-Text
    DS->>SQ: ein Auftrag mit allen INSERTs
    Note over SQ: Kopfzeile eintragen, @id merken, Messwerte mit @id eintragen
    SQ-->>DS: fertig
    DS-->>BF: fertig
    BF-->>SK: Execute liefert TRUE
    Note over SK: nLetzteNr := nNeueNr, zurück zu Schritt 20
```

Der Temperaturverlauf ist ein Array mit bis zu 50 Werten. Er wird nicht
als 50 einzelne INSERTs geschickt, sondern als **ein** INSERT mit
mehreren Zeilen:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a43-temperaturen"
```

✏️ **In der Gruppe – Vorhersage:** Ein Heizvorgang hat drei Werte
geliefert: 28,7 °C, 29,1 °C und 29,6 °C. Die Abtastzeit ist 200 ms.
Welcher Text entsteht?

<quiz>
Welchen SQL-Text erzeugt die Schleife für die drei Werte?

- [ ] `INSERT INTO TEMPERATURWERT (...) VALUES (@id, 1, 200, 28.7); INSERT INTO TEMPERATURWERT (...) VALUES (@id, 2, 400, 29.1); INSERT INTO TEMPERATURWERT (...) VALUES (@id, 3, 600, 29.6);`
  > Die Schleife hängt nur die Wertegruppen an, das `INSERT INTO` steht einmal davor. Außerdem beginnt der Zeitversatz bei 0.
- [x] `INSERT INTO TEMPERATURWERT (...) VALUES (@id, 1, 0, 28.7), (@id, 2, 200, 29.1), (@id, 3, 400, 29.6);`
- [ ] `INSERT INTO TEMPERATURWERT (...) VALUES (@id, 1, 0, 28.7), (@id, 2, 200, 29.1), (@id, 3, 400, 29.6), ;`
  > Das Komma steht nur **vor** jeder Gruppe ab der zweiten (`IF nIndex > 1`). So entsteht am Ende kein überzähliges Komma.
- [ ] `INSERT INTO TEMPERATURWERT (...) VALUES (1, 1, 0, 28.7), (1, 2, 200, 29.1), (1, 3, 400, 29.6);`
  > Die SPS kennt die `durchlauf_id` nicht. Sie schreibt `@id` in den Text, die Datenbank setzt den Wert ein.
</quiz>

??? info "Warum ein INSERT mit mehreren Zeilen?"
    Jeder Auftrag an die Datenbank ist eine Rundreise: SPS → Database
    Server → SQL Server und zurück, jedes Mal einige Millisekunden und
    mehrere SPS-Zyklen. 50 einzelne INSERTs als 50 Aufträge würden bis
    zu 50 Rundreisen kosten. Hier ist es eine. SQL Server erlaubt bis
    zu 1000 Zeilen in einer `VALUES`-Liste. Für viel längere Messreihen
    braucht es andere Wege, etwa Massenimport aus Dateien oder eine
    Zeitreihendatenbank (mehr dazu in Termin 8).

👥 **Gemeinsam:** So sieht ein kompletter Text aus, den `SqlAufbauen`
bei einem Testlauf am Rack zusammengesetzt hat. In `sSql` steht er als
eine lange Zeile, hier ist er zum Lesen nach Anweisungen umgebrochen.
Ein einziges `Execute` schickt alle diese Anweisungen auf einmal:

```sql
SET NOCOUNT ON;
INSERT INTO DURCHLAUF (sps_lfd_nr, start_utc, ende_utc, fehler_code) VALUES (5, '2026-12-11 11:29:31.031', '2026-12-11 11:29:43.381', NULL);
DECLARE @id INT = SCOPE_IDENTITY();
INSERT INTO WIEGUNG (durchlauf_id, gewicht_g, dauer_ms) VALUES (@id, 18.0, 1100);
INSERT INTO TRANSPORT (durchlauf_id, art, dauer_ms, zwischenzeit_ms) VALUES (@id, 'Z', 2240, 1650);
INSERT INTO HEIZVORGANG (durchlauf_id, starttemperatur_c, dauer_ms) VALUES (@id, 25.68395, 1450);
INSERT INTO TEMPERATURWERT (durchlauf_id, lfd_nr, zeitversatz_ms, temperatur_c) VALUES
    (@id, 1, 0, 25.68395), (@id, 2, 200, 25.68395), (@id, 3, 400, 25.68395), (@id, 4, 600, 25.67785),
    (@id, 5, 800, 28.70831), (@id, 6, 1000, 30.26475), (@id, 7, 1200, 34.02155), (@id, 8, 1400, 34.98288);
INSERT INTO TRANSPORT (durchlauf_id, art, dauer_ms, zwischenzeit_ms) VALUES (@id, 'A', 1330, NULL);
```

Ihr seht die Abschnitte aus `SqlAufbauen` in ihrer Reihenfolge: erst
die Kopfzeile, dann `@id`, dann je Prozessschritt ein INSERT, der
Temperaturverlauf als ein INSERT mit acht Zeilen. Die Zufuhr (`Z`) und
der Abtransport (`A`) landen beide in `TRANSPORT`.

**Code einfügen.**

1. Ersetzt die Deklaration von `GVL_Param` (neu: `N_SQL_LAENGE`).
2. Ersetzt Deklaration und Implementierung von `FB_Datenbank`.
3. Legt zwei neue Methoden an: Rechtsklick auf `FB_Datenbank` →
   **Hinzufügen → Methode …**, Namen `Anhaengen` und `SqlAufbauen`,
   Sprache ST. Ersetzt jeweils Deklaration und Implementierung.

??? example "Zum Einfügen: `GVL_Param` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="13"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:GVL_Param-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="4-6 39-42"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:FB_Datenbank-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="74-78 80 84"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:FB_Datenbank-impl"
    ```

??? example "Zum Einfügen: Methode `Anhaengen` – Deklaration"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:FB_Datenbank-Anhaengen-dekl"
    ```

??? example "Zum Einfügen: Methode `Anhaengen` – Implementierung"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:FB_Datenbank-Anhaengen-impl"
    ```

??? example "Zum Einfügen: Methode `SqlAufbauen` – Deklaration"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:FB_Datenbank-SqlAufbauen-dekl"
    ```

??? example "Zum Einfügen: Methode `SqlAufbauen` – Implementierung"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-4-3.st:FB_Datenbank-SqlAufbauen-impl"
    ```

**Testen.** Fahrt einen vollständigen Durchlauf und einen mit Fehler F03
oder F04. Schaut euch online den Text in `fbDatenbank.sSql` an (Wert
anklicken, dann wird er ganz angezeigt). Prüft in SSMS mit Skript 92: Es
zeigt je Durchlauf eine Zeile mit allen Details, die Anzahl der
Temperaturwerte und den Verlauf des letzten Heizvorgangs.

[⬇ 92_durchlaeufe_pruefen.sql](code/aufg-12-sql-92_durchlaeufe_pruefen.sql)

??? info "Wie viel Speicher braucht das? Eine grobe Rechnung"
    Eine Zeile in `TEMPERATURWERT` belegt mit Verwaltungsaufwand grob
    30 Byte (zwei `INT`, ein `SMALLINT`, ein `DECIMAL`, dazu Zeilenkopf
    und Index). Ein Heizvorgang mit 40 Werten braucht damit etwa
    1,2 KB. Die übrigen Zeilen eines Durchlaufs sind dagegen klein,
    zusammen etwa 0,2 KB.

    Angenommen, die Zelle fertigt in zwei Schichten (16 Stunden) an
    250 Tagen im Jahr jede Minute ein Teil:

    | Größe | Rechnung | Ergebnis |
    |---|---|---|
    | Durchläufe je Jahr | 60 × 16 × 250 | 240 000 |
    | Speicher je Durchlauf | 1,2 KB + 0,2 KB | ca. 1,4 KB |
    | Speicher je Jahr | 240 000 × 1,4 KB | ca. 340 MB |

    Für eine Zelle ist das wenig. Eine Fabrik mit 100 solchen Zellen
    und einer Abtastung alle 20 ms statt alle 200 ms läge aber schon bei
    knapp 300 GB im Jahr (100 × 240 000 × ca. 12 KB), nur für Temperaturverläufe. Dann wird die Frage
    wichtig, welche Daten wie lange und in welcher Auflösung aufbewahrt
    werden.

---

[← Zurück zu Teil 2](block-13-14-teil-2.md){ .md-button }
[Weiter zu Teil 4: Transaktion und Prozedur →](block-13-14-teil-4.md){ .md-button .md-button--primary }
