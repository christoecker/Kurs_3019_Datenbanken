<!--
Dozenten-Skript (Zettel für die Übung) zu docs/02-theoriephase/termin-06-sqlite/block-12.md.
Wird NICHT von MkDocs veröffentlicht (exclude_docs) und das PDF nicht versioniert.
Bauen: docs/02-theoriephase/_skript-werkzeuge/build-skripte.ps1
Box-Typen: aufgabe | loesung | hinweis | warnung | ergaenzung | bs
Code-Musterlösungen werden per "--8<-- "pfad"" aus docs/ eingelesen (Filter).
-->

```{=latex}
{\Large\bfseries\color{cUebung} Termin 6, Block 12 -- Übung: SQLite im C-Programm}\hfill{\color{black!65}ca. 30 Min.}\par
\vspace{-2pt}{\color{cUebung}\rule{\linewidth}{1.6pt}}\par\vspace{2pt}
{\small\textbf{Fallstudie:} BestTec (Übung), Vokabeltrainer (bS) \quad|\quad \textbf{KI-Einsatz:} Stufe 3, Pflicht mit Reflexion (bS) \quad|\quad \textbf{Werkzeug:} C-Compiler, \texttt{sqlite3.c}}
```

::: hinweis
**Ziel:** Ablauf eines SQLite-Zugriffs in C beschreiben (öffnen,
vorbereiten, binden, lesen, freigeben, schließen); Werte **binden** statt
in den SQL-Text einsetzen; Fremdschlüssel selbst einschalten; Fehler an
**Rückgabecodes** erkennen. Am Ende steht die **Checkliste** für KI-Code.
:::

| Phase | Zeit |
|:--------------------------------------------|----------:|
| Projekt einrichten                           | 3 Min.  |
| Datenbank öffnen und schließen               | 5 Min.  |
| Abfragen lesen                               | 8 Min.  |
| Werte sicher übergeben                       | 5 Min.  |
| Fremdschlüssel im C-Programm                 | 3 Min.  |
| Die Aufgabe: ein Vokabeltrainer              | 5 Min.  |
| Checkliste für SQLite im C-Programm          | 2 Min.  |

::: warnung
Die Übung ist bewusst **kurz** (ca. 30 Min.), das bS ist entsprechend
**länger** (Teile 8 + 15 + 35 Min.). **Bereitlegen:** Projekt aus der
Vorbereitung (`sqlite3.c`, `sqlite3.h`, `version.c`), `besttec.db`.
:::

::: ergaenzung
**Whiteboard: Ablauf eines SQLite-Zugriffs** (Leitfaden für die ganze
Übung)

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.6rem'}}}%%
graph LR
O["open_v2"] --> P["PRAGMA<br/>foreign_keys"]
P --> R["prepare_v2"]
R --> B["bind_*"]
B --> S["step<br/>(Schleife)"]
S --> F["finalize"]
F --> C["close"]
```
:::

# Projekt einrichten [ca. 3 Min.]{.zeit}

`besttec.db` in den Ordner kopieren, aus dem das Programm startet (sonst
mit den beiden `.read`-Befehlen aus Block 11 neu erzeugen).

::: aufgabe
Wo sucht ein Programm die Datei, die es nur mit `besttec.db` (ohne Pfad)
öffnet?
:::

::: loesung
Im **Arbeitsverzeichnis** des laufenden Programms -- nicht unbedingt beim
`.c`-File: Visual Studio (Start aus IDE) = Projektordner; Terminal / VS
Code-Terminal = Ordner des Aufrufs. "Datei nicht gefunden" liegt fast
immer am falschen Arbeitsverzeichnis.
:::

# Datenbank öffnen und schließen [ca. 5 Min.]{.zeit}

::: aufgabe
Welche **Schritte** braucht ein Programm (SSMS hat die Verbindung
bisher abgenommen), woran merkt es, dass etwas schiefging? Welcher Befehl
aus Block 11 gehört nach dem Öffnen zu **jeder** Verbindung?
:::

::: loesung
```c
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-12-oeffnen.c"
```

- `sqlite3 *db`: Zeiger auf die Verbindung, erstes Argument aller weiteren
  Funktionen.
- `sqlite3_open_v2` mit `SQLITE_OPEN_READWRITE`: Datei **muss existieren**.
- Jede Funktion liefert einen **Rückgabecode** (`SQLITE_OK` = 0 = Erfolg).
- `sqlite3_errmsg(db)` = Klartext.
- `sqlite3_exec`: SQL ohne Ergebniszeilen (hier `PRAGMA`); Fehlertext
  gehört SQLite → `sqlite3_free`.
- `sqlite3_close` auf **jedem Weg** aus dem Programm, auch im Fehlerfall.
:::

::: aufgabe
Was passiert mit der kürzeren Funktion `sqlite3_open(datei, &db)` bei
Tippfehler im Dateinamen (`besttec.dp`) -- und wie merkt man das?
:::

::: loesung
`sqlite3_open` meldet **Erfolg** und legt eine **neue leere** Datei an;
Fehler erst bei der ersten Abfrage (`no such table: ma`).
`sqlite3_open_v2` mit `READWRITE` ohne `SQLITE_OPEN_CREATE` scheitert
sofort (`unable to open database file`). Neue DB absichtlich: Option
`SQLITE_OPEN_CREATE` dazu.
:::

# Abfragen lesen [ca. 8 Min.]{.zeit}

::: aufgabe
Alle Mitarbeiter der **Zentrale** mit Gehalt und Provision, absteigend
nach Gehalt. Drei Schritte: vorbereiten, Zeile für Zeile lesen,
freigeben. Überlegen:

- Woran erkennt die Schleife das Ende, und warum prüft man den Code danach
  noch einmal?
- Ab welcher Nummer zählen die **Spalten**?
- Was liefert die Funktion für die Provision, wenn der Wert **`NULL`** ist?
:::

::: loesung
Code in `main` hinter das `PRAGMA` (`rc` ist schon deklariert):

```c
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-12-abfrage.c:abfrage"
```

- `sqlite3_prepare_v2` übersetzt SQL in `stmt` (`-1` = Text endet mit
  Null-Zeichen); noch **keine** Ausführung.
- `sqlite3_step`: `SQLITE_ROW` solange Zeilen, `SQLITE_DONE` am Ende.
- `sqlite3_column_text/int/double`: Spalten **ab 0**; Textzeiger gilt nur
  bis zum nächsten `step` (nicht aufheben).
- `NULL`: `column_text` liefert `NULL`-Zeiger, `column_double` liefert 0 →
  vorher `sqlite3_column_type == SQLITE_NULL` prüfen.
- Schleife endet bei `DONE` **und** bei Fehler → danach auf `SQLITE_DONE`
  prüfen.
- `sqlite3_finalize` zu **jedem** `prepare`.
:::

::: {.ergaenzung platz=14}
**Whiteboard: Rückgabecodes, die hier vorkommen**

| Code | Wert | Bedeutung |
|:------------------------------|----:|:--------------------------------------|
| `SQLITE_OK` | 0 | Erfolg |
| `SQLITE_ROW` | 100 | `step` hat eine Zeile |
| `SQLITE_DONE` | 101 | `step` ist fertig |
| `SQLITE_CONSTRAINT` | 19 | Constraint verletzt (jeder Art) |
| `SQLITE_CONSTRAINT_FOREIGNKEY` | 787 | erweitert: Fremdschlüssel |
| `SQLITE_RANGE` | 25 | Parameternummer außerhalb (z. B. 0) |
:::

# Werte sicher übergeben [ca. 5 Min.]{.zeit}

Mitarbeiter nach eingetipptem **Namen** suchen: mit `snprintf` in den
SQL-Text, oder mit Platzhalter `?` = **Werte binden**.

::: hinweis
**Binden:** Wert **getrennt vom SQL-Text** übergeben: (1) `prepare` mit
`?` (Struktur steht fest), (2) `sqlite3_bind_text(stmt, 1, eingabe, …)`
(`_int`, `_double`, `_null`), (3) `step`. SQLite liest gebundene Werte
**nie als SQL**.
:::

::: aufgabe
Vorhersagen: Was passiert bei diesen Eingaben mit **beiden** Varianten?

1. `Meier`
2. `O'Brien`
3. `x' OR '1'='1`
:::

::: loesung
**Variante 1: in den SQL-Text einsetzen**

```c
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-12-bind.c:unsicher"
```

Eingabe wird **Teil des SQL-Befehls**. `prepare` prüft Syntax, Tabellen,
Spalten (nicht die Erreichbarkeit -- `db` ist schon offen); bei Fehler
`return` (hier scheitert Eingabe 2).

:::

::: {.loesung platz=20}
**Variante 2: Wert binden**

```c
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-12-bind.c:sicher"
```

`?` hält den SQL-Text fest. Parameter zählen **ab 1** (Spalten ab 0).
`SQLITE_TRANSIENT`: SQLite kopiert den Text.

| Eingabe | mit `snprintf` | mit `bind` |
|:------------------|:-------------------------------|:-----------------|
| `Meier` | 2 Treffer (Manager, Projektleiter) | 2 Treffer |
| `O'Brien` | **Syntaxfehler** (Apostroph beendet Text) | 0 Treffer |
| `x' OR '1'='1` | **alle 20 Mitarbeiter** | 0 Treffer |

Fall 3 = **SQL-Injection** (Vertiefung). Fall 2 kommt auch ohne böse
Absicht vor.
:::

::: warnung
**Merkregel:** **Der SQL-Text ist fest, die Werte werden gebunden.**
:::

# Fremdschlüssel im C-Programm [ca. 3 Min.]{.zeit}

::: aufgabe
Mitarbeiter in Abteilung **99** (gibt es nicht) einfügen, einmal ohne und
einmal mit `PRAGMA`. Wie erkennt das Programm den Fehler und woran, dass
es ein **Fremdschlüssel**-Fehler war?
:::

::: loesung
```c
--8<-- "02-theoriephase/termin-06-sqlite/code/uebung-12-fremdschluessel.c"
```

`rc` = nur `SQLITE_CONSTRAINT` (19) für jede Verletzung;
`sqlite3_extended_errcode` unterscheidet: **787** = Fremdschlüssel.

```text
ohne PRAGMA: eingefuegt (Abteilung 99 gibt es gar nicht!)
mit PRAGMA : Fehler 19 (erweitert 787): FOREIGN KEY constraint failed
```

Ohne `PRAGMA` merkt das Programm **nichts** → inkonsistente Daten. Fehler
muss das Programm **selbst** abfangen und verständlich melden.
:::

# Die Aufgabe: ein Vokabeltrainer [ca. 5 Min.]{.zeit}

Vokabeltrainer für Technik-Englisch, Vokabeln in **Lektionen**:

| Relation | Attribute (PK fett, FK kursiv) |
|:----------|:--------------------------------------------------------|
| `LEKTION` | **lektion_id**, titel (eindeutig) |
| `VOKABEL` | **vokabel_id**, *lektion_id* (FK→`LEKTION`), englisch, deutsch, richtig (Start 0), falsch (Start 0), zuletzt_geprueft (optional) |

**Pflicht im Menü:** Lektionen anzeigen (mit Anzahl Vokabeln) und Lektion
abfragen (englisch zeigen, deutsch tippen, richtig/falsch melden, Zähler
in der DB). Dazu wählbare Erweiterungen.

::: aufgabe
Welche **SQL-Anweisung** steckt hinter jeder Funktion, welche **Werte**
müssen gebunden werden?
:::

::: loesung
| Funktion | SQL | Gebunden |
|:-------------------------|:---------------------------------------|:-------------------|
| Lektionen anzeigen | `SELECT … FROM lektion LEFT JOIN vokabel … GROUP BY …` mit `COUNT` | keine |
| Abfragen: Vokabeln wählen | `SELECT vokabel_id … WHERE lektion_id = ? ORDER BY RANDOM()` | Lektionsnummer |
| Abfragen: speichern | `UPDATE vokabel SET richtig = richtig + ?, …` | Zählerstände, Vokabel-Nr. |
| Vokabel hinzufügen | `INSERT INTO vokabel (lektion_id, englisch, deutsch) VALUES (?, ?, ?)` | Lektion, beide Texte |
| Lektion löschen | `DELETE FROM lektion WHERE lektion_id = ?` | Lektionsnummer |

Jede getippte Eingabe wird **gebunden**; `RANDOM()` = SQLite-Funktion für
Zufallsreihenfolge.

**Auffrischung `LEFT JOIN`:** behält alle Zeilen der **linken** Tabelle
(`lektion`); ohne Partner `NULL`. `COUNT(v.vokabel_id)` zählt dann 0
(normaler `JOIN` würde die leere Lektion verlieren). KI nutzt ihn oft --
muss man lesen können.
:::

```{=latex}
\clearpage
```

# Checkliste für SQLite im C-Programm [ca. 2 Min.]{.zeit}

::: {.warnung title="Checkliste -- für jedes Programm und jeden KI-Vorschlag" platz=16}
| Schritt | Worauf achten |
|:------------------|:-------------------------------------------------------|
| 1. Öffnen | `sqlite3_open_v2` mit `SQLITE_OPEN_READWRITE`, Code prüfen, `sqlite3_errmsg` |
| 2. Fremdschlüssel | `PRAGMA foreign_keys = ON;` direkt nach dem Öffnen |
| 3. Vorbereiten | SQL-Text fest, Werte als `?`, Rückgabe von `prepare_v2` prüfen |
| 4. Binden | `sqlite3_bind_*` für jede Eingabe, ab **1**, nie `sprintf` für Werte |
| 5. Lesen | Schleife über `SQLITE_ROW`, danach `SQLITE_DONE`, Spalten ab **0**, `NULL` beachten |
| 6. Schreiben | `step` einmal, `SQLITE_DONE` erwarten, Constraint-Fehler abfangen |
| 7. Freigeben | `finalize` zu jedem `prepare`, auch im Fehlerfall |
| 8. Schließen | `sqlite3_close`; `sqlite3_free` für Fehlertexte von `exec` |
:::

```{=latex}
\clearpage
```

::::: bs
**Betreutes Selbststudium (ca. 60 Min.): Aufgabe 11 -- Vokabeltrainer mit
SQLite.** KI **ausdrücklich** erlaubt (Stufe 3: nutzen **und**
dokumentieren: übernommen / angepasst / verworfen). Ordner mit
`sqlite3.c`/`sqlite3.h`; Schema siehe Übung.

| Teil | Auftrag | Kernpunkt der Lösung |
|:-----|:------------------------------|:-----------------------------|
| **A** ca. 8 Min. **in der Konsole** | `vokabeln.db`: beide Tabellen (`PRAGMA`, `STRICT`, Zähler ab 0); Daten laden; Apostroph-Frage; alle Vokabeln mit Lektionstitel; Anzahl je Lektion inkl. leerer | `INTEGER PRIMARY KEY`, `DEFAULT 0`; **4** Lektionen, **12** Vokabeln; `'it''s broken'` (doppeltes Apostroph); 12 Zeilen; `LEFT JOIN` + `COUNT(v.vokabel_id)`: 4/4/4/**0** (Pneumatik) |
| **B** ca. 15 Min. KI-Rohbau prüfen | Fertigen Prompt (ohne Fehlerbehandlung/Sicherheit) an KI; übersetzen; gegen Checkliste prüfen; 6 Testfälle (a)--(f) | Typische Fehler: `sprintf` statt `bind` (`it's broken`), fehlendes `finalize`, Schleife `!= SQLITE_DONE` (Endlos), `PRAGMA` fehlt / `sqlite3_open`, falsche Nummern (`SQLITE_RANGE`); `#define _CRT_SECURE_NO_WARNINGS`, `fgets` statt `scanf` |
| **C** ca. 35 Min. Erweitern + dokumentieren | Mind. eine Erweiterung: **E1** Vokabel hinzufügen, **E2** Statistik (Quote, `NULL` als Strich), **E3** schwierige Vokabeln, **E4** Lektion löschen; je Testlauf inkl. Fehlerfall; **Pflicht-Dokumentationstabelle** | E1: leere Eingaben selbst prüfen, Code vor `finalize` lesen (787 = Lektion fehlt). E2: `COALESCE`, `100.0`, `NULLIF`-Effekt (Division → `NULL`), `LEFT JOIN`. E3: `falsch > richtig ORDER BY falsch - richtig DESC, RANDOM()`. E4: Code sichern, `sqlite3_changes` = 0 → unbekannt, FK verhindert Löschen mit Vokabeln (Alternative `ON DELETE CASCADE`, begründen) |

::: hinweis
Musterlösungen (Code-Ordner Termin 6): `aufg-11-vokabeltrainer-teil-a.sql`,
`aufg-11-vokabeln-daten.sql`, `aufg-11-typische-fehler.c`,
`aufg-11-vokabeltrainer.c` (vollständiges Programm, alle 4 Erweiterungen).
:::

::: warnung
**Moderation:** Studierende bleiben **"im Lead"**: KI liefert, ihr prüft
gegen die Checkliste. Dokumentationstabelle einfordern (inkl. Änderungen
aus Teil B). Die Zeit ist knapp: eine Erweiterung ist Pflicht.
:::
:::::
