<!--
Dozenten-Skript (Zettel für die Übung) zu docs/02-theoriephase/termin-06-sqlite/block-11.md.
Wird NICHT von MkDocs veröffentlicht (exclude_docs) und das PDF nicht versioniert.
Bauen: docs/02-theoriephase/_skript-werkzeuge/build-skripte.ps1
Box-Typen: aufgabe | loesung | hinweis | warnung | ergaenzung | bs
Code-Musterlösungen werden per "--8<-- "pfad"" aus docs/ eingelesen (Filter).
-->

```{=latex}
{\Large\bfseries\color{cUebung} Termin 6, Block 11 -- Übung: SQLite auf der Konsole}\hfill{\color{black!65}45 Min.}\par
\vspace{-2pt}{\color{cUebung}\rule{\linewidth}{1.6pt}}\par\vspace{2pt}
{\small\textbf{Fallstudie:} BestTec in SQLite \quad|\quad \textbf{KI-Einsatz:} Stufe 1, Nachschlagewerk (im bS) \quad|\quad \textbf{Werkzeug:} Konsole \texttt{sqlite3}}
```

::: hinweis
**Ziel:** Eingebettete Datenbank erklären und von SQL Server abgrenzen,
mit `sqlite3` arbeiten (öffnen, Skript einlesen, abfragen) und
**vorhersagen, wo sich SQLite anders verhält** (Datentypen, Dialekt,
Fremdschlüssel, Trigger).
:::

| Phase | Zeit |
|:--------------------------------------------|----------:|
| Kurzer Rückblick (2 Fragen)                  | 3 Min.  |
| Was ist SQLite?                              | 5 Min.  |
| Die Konsole kennenlernen                     | 5 Min.  |
| BestTec in SQLite anlegen                    | 5 Min.  |
| Datentypen sind nur Vorschläge               | 5 Min.  |
| Abfragen aus Termin 3 in SQLite              | 5 Min.  |
| Fremdschlüssel: standardmäßig aus            | 7 Min.  |
| Vertiefung: Trigger ja, Prozeduren nein      | 5 Min.  |
| Gesamtergebnis                               | 3 Min.  |

::: warnung
**Vor Beginn bereitlegen:** `sqlite3.exe` und im selben Ordner
`uebung-11-besttec-schema.sql`, `uebung-11-besttec-testdaten.sql`,
`uebung-11-gehaltlog.sql` (Code-Ordner Termin 6). Konsole im Ordner mit
`sqlite3.exe` starten.
:::

# Kurzer Rückblick [ca. 3 Min.]{.zeit}

::: aufgabe
**Frage 1:** Was ist ein Datenbankserver wie SQL Server, was bedeutet
"Client-Server"?
:::

::: loesung
Programm, das Daten verwaltet und im Hintergrund auf Anfragen wartet.
**Clients** (Anwendungen, SSMS) schicken SQL; der **Server** führt aus,
prüft Rechte, liefert das Ergebnis → zentrale Stelle mit denselben Regeln
für alle Clients.
:::

::: aufgabe
**Frage 2:** Unterschied DDL / DML? Je ein Beispiel.
:::

::: loesung
**DDL** legt die Struktur fest (`CREATE TABLE`); **DML** arbeitet mit den
Daten (`INSERT`, `UPDATE`, `DELETE`). `SELECT` wird oft als **DQL**
getrennt geführt.
:::

# Was ist SQLite? [ca. 5 Min.]{.zeit}

SQL Server: Anwendung → Netzwerk → Server, der Datenbankdateien
verwaltet. SQLite: Datenbank = **eine Datei**, die Datenbank-Software steckt
als **Bibliothek** im Programm -- **kein Server**.

**Client-Server (SQL Server)**

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.6rem'}, 'flowchart': {'nodeSpacing': 25, 'rankSpacing': 25}}}%%
graph LR
A["Anwendung (Client)"] -- "Netzwerk" --- S["Datenbankserver"]
S --- D1["Datei 1"]
S ~~~ DX["..."]
S --- DN["Datei n"]
classDef motor fill:#f4a261,stroke:#b45a14,color:#000000
class S motor
style DX fill:transparent,stroke:none
```

**Eingebettete Datenbank (SQLite)**

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.6rem'}, 'flowchart': {'nodeSpacing': 25, 'rankSpacing': 25}}}%%
graph LR
subgraph P["Programm"]
direction LR
C["Eigener Code"] --- L["SQLite-Bibliothek"]
end
L --- F["db-Datei"]
classDef motor fill:#f4a261,stroke:#b45a14,color:#000000
class L motor
style P fill:#ffffff,stroke:#999999,stroke-dasharray:5 5
```

Orange = eigentliche Datenbankarbeit (Server-Programm vs. Bibliothek).

::: aufgabe
Was folgt aus diesem Aufbau für: **Installation**, **Benutzer und
Rechte**, **Zugriff von mehreren Rechnern**, **Weitergabe der Daten**?
:::

::: loesung
| Punkt | SQLite |
|:----------------|:-----------------------------------------------|
| Installation | nichts zu installieren/konfigurieren, kein Dienst, keine Anmeldung; Bibliothek ist Teil des Programms |
| Benutzer/Rechte | **keine** Datenbankbenutzer: wer die Datei öffnen darf, darf alles; Schutz nur über Dateirechte des Betriebssystems |
| Zugriff | mehrere Programme lesen, Änderungen **nacheinander**; kein Netzwerkzugriff vieler Rechner vorgesehen |
| Weitergabe | ganze DB ist **eine Datei**: kopieren, sichern, verschicken |

Einsatz: kleine, wartungsfreie Datenhaltung (Apps, Browser,
Einstellungen/Verläufe, Geräte, Messsysteme). Viele Nutzer + Rechtekonzept
→ **Server**.
:::

# Die Konsole kennenlernen [ca. 5 Min.]{.zeit}

Start in PowerShell/Eingabeaufforderung im Ordner mit `sqlite3.exe`:

```text
sqlite3 besttec.db
```

Datei entsteht erst beim Speichern. Dann `sqlite>`. Zwei Eingabearten:

| Art | Merkmal |
|:----------------|:-------------------------------------------------|
| **SQL-Anweisung** | endet mit `;` (sonst wartet die Konsole mit `...>`) |
| **Punkt-Befehl** | beginnt mit `.`, kein Semikolon, gehört zur Konsole |

::: aufgabe
Befehle finden (Hilfe: `.help`) für: (a) alle Tabellen auflisten, (b)
`CREATE TABLE` einer Tabelle anzeigen, (c) Überschriften und ausgerichtete
Spalten, (d) Konsole beenden.
:::

::: loesung
| Aufgabe | Befehl |
|:-----------------------------|:---------------------------------|
| (a) Tabellen auflisten | `.tables` |
| (b) Definition anzeigen | `.schema ma` (ohne Namen: alle) |
| (c) Überschriften und Spalten | `.headers on` und `.mode column` |
| (d) beenden | `.quit` |
| Skript ausführen | `.read dateiname.sql` |

Punkt-Befehle sind **kein SQL** und funktionieren in einem Programm mit
SQLite nicht. SQL-Gegenstück zu `.tables`: Abfrage auf `sqlite_master`.
:::

::: ergaenzung
**Live-Zusatz: das SQL-Gegenstück zu `.tables`**

```sql
SELECT name FROM sqlite_master WHERE type = 'table';
```
:::

# BestTec in SQLite anlegen [ca. 5 Min.]{.zeit}

::: aufgabe
Das SQL-Server-Skript aus Termin 3 beginnt mit `USE master;`, `GO`, einer
Prüfung mit `DB_ID`, `CREATE DATABASE BestTec;` und `USE BestTec;`. **Was
davon braucht SQLite, und warum?**
:::

::: loesung
**Nichts davon.** Die Datenbank ist die beim Start angegebene Datei: kein
`CREATE DATABASE`/`USE`, `GO` ist nur ein Trennwort der
SQL-Server-Werkzeuge. `CREATE TABLE` samt Constraints bleibt unverändert.
:::

Skripte in den Konsolen-Ordner legen und einlesen:

```text
.read uebung-11-besttec-schema.sql
.read uebung-11-besttec-testdaten.sql
```

::: aufgabe
Mit `.tables` und `SELECT COUNT(*) FROM ma;` prüfen (**20** Mitarbeiter).
Dann in den Ordner sehen: **Wo liegt die Datenbank**, was heißt das für
Sicherung und Weitergabe?
:::

::: loesung
Datei **`besttec.db`** mit Tabellen, Daten, Constraints. Kopieren =
Sicherung/Weitergabe (auch Mail, USB) -- **nur solange kein Programm
hineinschreibt**. SQL Server sichert über Server-Befehle, nicht per
Dateikopie.
:::

# Datentypen sind nur Vorschläge [ca. 5 Min.]{.zeit}

Die Typangabe in `CREATE TABLE` ist nur eine **Empfehlung**.

```sql
CREATE TABLE typtest (zahl NUMERIC(4), text VARCHAR(5));
INSERT INTO typtest VALUES (1500, 'ok');
INSERT INTO typtest VALUES ('viel', 'dieser Text ist viel laenger als fuenf Zeichen');
INSERT INTO typtest VALUES ('12', 'x');
```

::: aufgabe
Welche der drei `INSERT`s würde **SQL Server** abweisen? Was passiert in
**SQLite**? Dann abfragen:

```sql
SELECT zahl, typeof(zahl) AS typ, text FROM typtest;
SELECT zahl FROM typtest WHERE zahl > 1000;
```

Außerdem (kein Datums-Typ): `date('now')`, `datetime('now')`,
`datetime('now', 'localtime')`, `date('now', '+7 days')` -- was fällt an
der Uhrzeit auf?
:::

::: loesung
```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-typtest.sql"
```

| Anweisung | SQL Server | SQLite |
|:----------------------|:----------------------|:------------------------------|
| `(1500, 'ok')` | wird eingefügt | wird eingefügt |
| `('viel', 'dieser …')` | Fehler (keine Zahl, zu lang) | **eingefügt**: `zahl` bleibt Text `viel`, langer Text nicht gekürzt |
| `('12', 'x')` | eingefügt (Umwandlung) | eingefügt, `12` als Zahl |

**Typaffinität:** SQLite versucht umzuwandeln, sonst speichert es
unverändert; `VARCHAR(5)` wird ignoriert. Ein Text gilt als **größer als
jede Zahl** → `viel` erscheint bei `zahl > 1000` (falscher `ma.gehalt`
würde unbemerkt in jeder Gehaltsabfrage auftauchen).

**Abhilfe:** `STRICT`-Tabelle (nur `INTEGER`, `REAL`, `TEXT`, `BLOB`,
`ANY`; SQLite-Besonderheit, ab 3.37, nicht in SQL Server) oder
`CHECK` mit `typeof(...)` (normales SQL, auch ältere Versionen).
:::

::: loesung
**Datum und Uhrzeit:** als Text im ISO-Format (`2026-12-01 08:15:00`).

```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-abfragen.sql:datum"
```

- `date('now')` nur Datum; `datetime('now')` mit Uhrzeit -- **UTC** (im
  deutschen Winter eine Stunde hinter der Wanduhr).
- `'localtime'` → Ortszeit; `'+7 days'` verschiebt. ISO-Text lässt sich
  mit `<`, `>`, `ORDER BY` sauber vergleichen.
- SQL Server: `GETDATE()`; als Spaltenvorgabe `DEFAULT CURRENT_TIMESTAMP`.
:::

# Abfragen aus Termin 3 in SQLite [ca. 5 Min.]{.zeit}

::: aufgabe
Welche laufen **ohne Änderung**, welche nicht -- und welche läuft, liefert
aber **etwas anderes als erwartet**?

```sql
-- (a)
SELECT name, gehalt FROM ma WHERE abtnr = 20 ORDER BY gehalt DESC;
-- (b)
SELECT TOP 3 name, gehalt FROM ma ORDER BY gehalt DESC;
-- (c)
SELECT name + ' (' + job + ')' AS beschreibung FROM ma;
-- (d)
SELECT a.bezeichnung, COUNT(*) AS anzahl
FROM abt a JOIN ma m ON a.abtnr = m.abtnr
GROUP BY a.bezeichnung;
```
:::

::: loesung
| Abfrage | Ergebnis in SQLite |
|:--|:-----------------------------------------------------------|
| (a) | läuft unverändert |
| (b) | **Fehler** (`near "3": syntax error`): kein `TOP`, stattdessen `LIMIT` am Ende |
| (c) | **kein Fehler, aber falsch:** jede Zeile `0` (`+` rechnet immer) |
| (d) | läuft unverändert |

```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-abfragen.sql:b"
```

```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-abfragen.sql:c"
```

`LIMIT n` am Ende (mit `ORDER BY`: erste n Zeilen); `||` verbindet Text.
:::

::: warnung
**Gefährlichste Abweichung ist (c):** keine Fehlermeldung, nur falsches
Ergebnis -- genau so rutschen Fehler bei **KI-Übersetzungen** durch.
:::

| SQL Server | SQLite |
|:-------------------------------|:---------------------------------------------|
| `TOP n` | `LIMIT n` am Ende |
| `a + b` für Text | `a || b` |
| `GETDATE()`, `SYSDATETIME()` | `datetime('now')`, `date('now')` (UTC) |
| `ISNULL(a, b)` | `IFNULL(a, b)` oder `COALESCE(a, b)` |
| `IDENTITY(1,1)` | `INTEGER PRIMARY KEY` (`AUTOINCREMENT`, wenn Nummern nie wiederverwendet werden dürfen) |
| `GO`, `USE`, `CREATE DATABASE` | entfällt |

# Fremdschlüssel: standardmäßig ausgeschaltet [ca. 7 Min.]{.zeit}

::: aufgabe
Konsole beenden, neu starten (`sqlite3 besttec.db`), `PRAGMA
foreign_keys;` abfragen (0 = aus, 1 = an). Was passiert beim Einfügen in
eine **nicht existierende Abteilung**?

```sql
INSERT INTO ma VALUES (9001, 'Neu', 'Tester', NULL, 3000, NULL, 99);
```

Zeile wieder löschen (`DELETE FROM ma WHERE manr = 9001;`), dann `PRAGMA
foreign_keys = ON;`, `INSERT` wiederholen. Neu starten und erneut
abfragen.
:::

::: ergaenzung
**Whiteboard: Der Schalter gehört zur Verbindung, nicht zur Datei.**

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.6rem'}}}%%
graph LR
S1["Sitzung 1<br/>PRAGMA = 0"] --> ON["PRAGMA foreign_keys = ON<br/>jetzt wird geprueft"]
ON --> Q[".quit"]
Q --> S2["Sitzung 2<br/>PRAGMA wieder 0"]
```
:::

::: loesung
```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-fremdschluessel.sql"
```

- Ohne `PRAGMA` klappt das `INSERT` trotz Abteilung 99.
- Nach `ON` (gilt nur für die aktuelle Verbindung; in Transaktion
  wirkungslos): **Fehler 19** `FOREIGN KEY constraint failed` (SQL Server:
  547); auch Löschen einer Abteilung mit Mitarbeitern scheitert.
- Nach Neustart wieder `0`.
:::

## Welcher Fremdschlüssel wurde verletzt?

SQL Server nennt den Namen; SQLite meldet **nur** `FOREIGN KEY constraint
failed` (auch mit benanntem FK wie `fk_ma_abt`; im C-Programm nur Code,
erweitert **787**). Verursacher mit zwei `PRAGMA`s finden:

::: loesung
```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-fk-name.sql"
```

- `foreign_key_check` (ganze DB, auch bei ausgeschalteten FK): Tabelle,
  `rowid`, Elterntabelle, FK-Nummer.
- `foreign_key_list(ma)`: erste Spalte = Nummer, hier `1`: `abtnr` → `abt`.
  Der Name `fk_ma_abt` steht nur im Schema.
- **`OFF` ist Absicht:** wir brauchen eine vorhandene verletzte Zeile
  (bei `ON` würde das `INSERT` sofort scheitern).

Den FK folgert man aus Tabelle und Spalte der fehlgeschlagenen Anweisung.
:::

## Warum sind Fremdschlüssel standardmäßig aus?

| Grund | Kern |
|:---------------------------|:--------------------------------------------------|
| **Abwärtskompatibilität** | Schreibweise gab es lange vor der Durchsetzung (2009, 3.6.19); sofortiges Einschalten hätte alte Programme gebrochen |
| **Schalter je Verbindung** | steht nicht in der Datei; jedes Programm muss `PRAGMA foreign_keys = ON;` selbst ausführen |
| **Mehr Verantwortung** | die Anwendung ist Teil der Datenbank und schaltet die Regeln ein (vgl. Termin 4: Datenbank oder Anwendung?) |

::: warnung
**Praxisregel:** Nach **jedem** Öffnen die Fremdschlüssel einschalten
(gleich auch im C-Programm).
:::

# Vertiefung: Trigger ja, Prozeduren nein [ca. 5 Min.]{.zeit}

Trigger aus Termin 4 (Gehaltsänderungen in `gehalt_log`): Spalten `lognr`,
`manr`, `gehalt_alt`, `gehalt_neu`, `zeitpunkt`. Ohne `benutzer` (SQLite
kennt keine Datenbankbenutzer); Zeitpunkt per `CURRENT_TIMESTAMP` (UTC).

```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-gehaltlog.sql"
```

::: aufgabe
SQLite-Trigger ähneln eher dem Lehrbuch als SQL Server. Welche Teile der
Fassung `ON ma AFTER UPDATE AS BEGIN … inserted … deleted … END` müssen
sich ändern? Wie viele Zeilen stehen nach jeder Anweisung in
`gehalt_log`? (Davor jeweils `DELETE FROM gehalt_log;`.)

- (a) `UPDATE ma SET gehalt = 3000 WHERE manr = 7329;`
- (b) `UPDATE ma SET gehalt = gehalt * 1.05 WHERE abtnr = 20;`
- (c) `UPDATE ma SET job = 'Entwickler' WHERE manr = 7329;`
- (d) `UPDATE ma SET gehalt = gehalt WHERE abtnr = 20;`
- (e) `UPDATE ma SET gehalt = 0 WHERE abtnr = 99;`
:::

::: loesung
```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-trigger.sql"
```

- `AFTER UPDATE OF gehalt` (entspricht `IF UPDATE(gehalt)`).
- Nur **zeilenweise** Trigger: einmal je betroffener Zeile.
- `WHEN` filtert unveränderte Werte (SQL Server: `i.gehalt <> d.gehalt`).
- `OLD`/`NEW` statt `deleted`/`inserted`, keine Verknüpfung über `manr`.

```sql
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-11-trigger-test.sql"
```

Gleiche Zeilenzahlen wie SQL Server, anderer Weg: (b) Trigger läuft
**sechsmal**; (e) läuft **gar nicht** (SQL Server: mit leerem `inserted`).

**Prozeduren gibt es nicht** (kein `CREATE PROCEDURE`/`EXEC`): Prüfungen
über `CHECK`, FK oder Trigger (`RAISE(ABORT, 'Text')`); der "feste Weg"
gehört ins **Programm** → nächster Block in C.
:::

# Gesamtergebnis [ca. 3 Min.]{.zeit}

::: aufgabe
Zuerst überlegen: bei welchen Themen unterscheiden sich SQL Server und
SQLite (Aufbau, Rechte, Datentypen, Fremdschlüssel, Trigger/Prozeduren),
für welche Einsätze wählt man was?
:::

::: loesung
| Thema | SQL Server | SQLite |
|:------------------|:-------------------------|:-------------------------------|
| Aufbau | Server, Clients über Netz | Bibliothek im Programm |
| Speicherung | vom Server verwaltete Dateien | eine einzelne Datei |
| Benutzer/Rechte | Anmeldungen, Rollen, `GRANT`/`DENY` | keine (Dateirechte) |
| Datentypen | streng | Vorschlag, `STRICT` erzwingt |
| Fremdschlüssel | immer aktiv | aus, bis `PRAGMA` (je Verbindung) |
| Trigger | je Anweisung, `inserted`/`deleted` | je Zeile, `OLD`/`NEW` |
| Prozeduren | `CREATE PROCEDURE`, `EXEC` | keine, Logik im Programm |
| Gleichzeitig | viele Nutzer/Schreiber | viele Leser, Schreiben nacheinander |
| Einsätze | Firmendaten, viele Nutzer | Apps, Geräte, Messsysteme |

**SQL Server:** viele Nutzer über Netz, Rechte/Regeln zentral. **SQLite:**
Daten gehören zu Programm/Gerät, wartungsfrei, ein einzelner Zugriff
genügt.
:::

```{=latex}
\clearpage
```

::::: bs
**Betreutes Selbststudium (45 Min.): Aufgabe 10 -- SQLite auf der Konsole
anwenden.** KI-**Stufe 1** (Syntax/Fehlermeldungen nachschlagen, Lösungen
selbst).

| Teil | Auftrag | Kernpunkt der Lösung |
|:-----|:------------------------------|:-----------------------------|
| **A** ca. 15 Min. KI-Skript prüfen | `aufgabe10.db` + BestTec + `gehalt_log`; je Anweisung Fehlermeldung vorhersagen, Fehler benennen, für SQLite korrigieren: `USE`, `testlauf` mit `GETDATE()`, `INSERT`, Trigger in SQL-Server-Form, `+` in `SELECT`, nach Neustart `DELETE FROM prj WHERE prjnr = 232;`; was bliebe unbemerkt? | `USE` Syntaxfehler (entfällt); `testlauf` wird **ohne Fehler** angelegt, scheitert erst beim `INSERT` (`GETDATE()` → `CURRENT_TIMESTAMP`); Trigger `near "ON": syntax error`, außerdem `inserted`/`deleted` erst zur Laufzeit (`no such table`); `+` liefert **0**; neue Verbindung: `DELETE` klappt (FK aus), `PRAGMA foreign_key_check` zeigt es. Schutz: Ergebnisse prüfen, `PRAGMA`, `STRICT`, System/Version im Prompt |
| **B** ca. 20 Min. Messreihe | `messreihe.db`: `SENSOR`, `MESSWERT` mit `PRAGMA`, `STRICT`, Auto-Nummer; Daten laden (**12** Werte); Abfragen: je Sensor Anzahl/Mittel/Min/Max; 2 neueste von Sensor 1; Sensor 2 am 01.12.2026; Sensor 9 einfügen (beide Sitzungen); `.dump` | `INTEGER PRIMARY KEY` vergibt Nummer (1), `AUTOINCREMENT` nicht nötig; nur `INTEGER`/`REAL`/`TEXT` (kein `DATETIME`); Zeit als ISO-Text; Mittelwerte 184,1 / 149,1 / 1198,375; `ORDER BY zeitpunkt DESC LIMIT 2`; `date(zeitpunkt)` (3 Zeilen); Sensor 9: Sitzung 1 **Fehler 19**, nach Neustart **klappt**; `.dump` = lesbare Sicherung (`.output` für Datei) |
| **C** ca. 10 Min. SQLite oder Server? | 3 Szenarien + 2 recherchierte Beispiele (an zweiter Quelle prüfen) | (1) Prüfstand, ein Programm → **SQLite**; (2) 25 Mitarbeiter, Rechte → **SQL Server**; (3) Puffer bei Verbindungsausfall → **SQLite** lokal, zentrale DB Server (Vorgriff Termin 7). Beispiele: Smartphone-Apps, Browser, Dateiformate, Geräte |

::: hinweis
Musterlösungen: `aufg-10-besttec-teil-a.sql`, `aufg-10-messreihe-teil-b.sql`,
Daten: `aufg-10-messreihe-daten.sql` (Code-Ordner Termin 6).
:::

::: warnung
**Moderation:** Die gefährlichsten Fehler sind die **ohne Fehlermeldung**
(A.5, A.6). C.3 stellt die Brücke zu Termin 7 her.
:::
:::::
