---
typ: theoriephase-block
termin: 8
block_id: "15"
datum: "2026-12-22"
kurztitel: "NoSQL-Datenbanken – Teil 3"
thema: "Condition Monitoring: Auswertung und Alarm in der Datenbank, Vergleich mit SQL Server plus SPS"
lernziele:
  - "Ihr könnt erklären, warum ein Alarm auf dem gleitenden Mittel weniger Fehlalarme erzeugt als eine Schwelle auf dem Einzelwert."
  - "Ihr könnt die Auswertung als Kette einfacher Schritte lesen und erklären."
  - "Ihr könnt benennen, was eine Zeitreihendatenbank an Auswertung mitbringt und was bei SQL Server und SPS selbst zu bauen wäre."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-22
---

# Teil 3: Auswertung in der Datenbank (22.12.2026)

[← Zurück zu Teil 2](block-15-teil-2.md){ .md-button }
[Weiter zu Teil 4 →](block-15-teil-4.md){ .md-button .md-button--primary }

## Vorführung { .modus-uebung }

### Worum geht es?

Daten zu speichern ist nur die halbe Arbeit. Der Nutzen entsteht, wenn
jemand sie auswertet. Wir zeigen es an einer Aufgabe aus der
Instandhaltung, dem **Condition Monitoring**: Die Anlage soll
warnen, bevor etwas ausfällt. Dabei geht es um die Frage, **wo die
Auswertung liegt** und wie viel Aufwand sie macht.

!!! abstract "Lernziele"
    - Ihr könnt erklären, warum ein Alarm auf dem gleitenden Mittel
      weniger Fehlalarme erzeugt als eine Schwelle auf dem Einzelwert.
    - Ihr könnt die Auswertung als Kette einfacher Schritte lesen und
      erklären.
    - Ihr könnt benennen, was eine Zeitreihendatenbank an Auswertung
      mitbringt und was bei SQL Server und SPS selbst zu bauen wäre.

---

### Das Szenario <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Das Szenario" }

Die Heizlampe des Demonstrators wird mit der Zeit schwächer. Das Teil
braucht länger, bis es seine Zieltemperatur erreicht. Bleibt die Lampe
unbemerkt weiter alt, überschreitet die Heizdauer irgendwann die
Zeitgrenze, und die Anlage bleibt mit dem Fehler **F03** stehen.
Besser wäre eine Warnung, **bevor** es so weit kommt.

Die Daten dazu haben wir: In InfluxDB liegt die Heizdauer jedes
Durchlaufs. Eine gesunde Lampe braucht etwa **4 Sekunden**, eine
gealterte etwa **6 Sekunden**. Die Vorgeschichte der letzten Wochen
stammt aus einem Skript (als `simuliert` gekennzeichnet), live fahren
wir Läufe mit dem Poti am Rack, das die Alterung nachstellt.

**Wann soll der Alarm kommen?** Die naheliegende Antwort ist eine
Schwelle auf dem Einzelwert:

| Schwelle auf dem Einzelwert | Problem |
|---|---|
| niedrig, z. B. 5 s | Ein **einzelner Ausreißer** (jemand hat das Teil falsch eingelegt) löst Alarm aus. Das ist ein Fehlalarm, und wer zu oft Fehlalarme sieht, ignoriert sie. |
| hoch, z. B. 8 s | Kein Fehlalarm, aber die Warnung kommt **spät**, erst kurz vor dem Stillstand. |

Besser ist ein Blick auf den **Trend**: Ein einzelner langer Lauf hebt
den Durchschnitt der letzten zehn Läufe kaum an, ein dauerhafter Anstieg
dagegen deutlich. Der Alarm kommt, wenn dieses **gleitende Mittel**
über 6 Sekunden steigt.

### Die Datenbank rechnet <span class="zeitangabe">ca. 7 Min.</span> { data-toc-label="Die Datenbank rechnet" }

In Flux ist die Auswertung eine Kette von Schritten, die mit `|>`
verbunden sind. Jeder Schritt bekommt das Ergebnis des vorigen:

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.7rem'}}}%%
graph LR
A["Heizdauern<br/>holen"] --> B["letzte 10<br/>behalten"] --> C["gleitendes<br/>Mittel"] --> D["über 6 s?"] --> E["Alarm<br/>schreiben"]
```

```js
--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-trend.flux"
```

1. Nur die Daten der letzten 35 Tage.
2. Nur die Messung `heizvorgang` und darin nur das Feld
   `heizdauer_s`. Ein Punkt im Feld `heizdaur_s` (der Tippfehler aus
   Teil 2) fiele hier **unbemerkt heraus**.
3. Alle Datenreihen zu einer Tabelle zusammenfassen.
4. Nach Zeit sortiert die letzten zehn Punkte behalten.
5. Gleitendes Mittel: `movingAverage(n: 10)` bildet den Mittelwert aus
   jeweils zehn aufeinanderfolgenden Werten. Weil nach Schritt 4 genau
   zehn Punkte übrig sind, bleibt **ein** Wert: der Mittelwert dieser
   zehn Heizdauern.
6. Nur Werte über der Schwelle bleiben übrig. Ist das Ergebnis leer,
   gibt es keinen Alarm.

<!--
??? info "Wirkt `movingAverage` auch auf die abgeschnittenen Werte? Und ist die Reihenfolge egal?"
    **Nein, es nutzt nur die zehn Werte, die `tail` übrig lässt.** Alles,
    was `tail` abgeschnitten hat, ist für die späteren Schritte nicht
    mehr da. Das reicht hier, weil das Mittel genau diese zehn Werte
    braucht.

    **Die Reihenfolge ist nicht egal.** Stünde `movingAverage` vor
    `tail`, würde Flux für **jeden** der Punkte der 35 Tage ein eigenes
    Mittel berechnen (aus ihm und seinen neun Vorgängern), und erst
    danach blieben die letzten zehn dieser Mittelwerte übrig. Der
    letzte davon ist derselbe Wert wie vorher. Der Schwellenwert-Filter
    sähe aber **zehn** Mittelwerte statt einem, und ein einziger davon
    über 6 Sekunden würde Alarm auslösen, auch wenn das aktuelle Mittel
    längst wieder darunter liegt. Mit `tail` zuerst ist die Regel
    eindeutig: Es zählt nur das Mittel der **aktuellen** letzten zehn
    Läufe. Gibt es weniger als zehn Läufe, liefert `movingAverage` gar
    nichts, es gibt dann auch keinen Alarm.
-->

Wichtig ist, was hier **nicht** steht: Fenster, Zeitraster und
Mittelwertfunktion mussten wir nicht selbst programmieren, die Funktion
`movingAverage` ist Teil der Sprache. InfluxDB erkennt den Trend
nicht von selbst, es liefert die **Bausteine**, aus denen wir die
Regel zusammensetzen.

### Dashboard und Alarmaufgabe <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Dashboard und Alarmaufgabe" }

Dieselbe Abfrage läuft in InfluxDB in zwei Rollen:

- Im **Dashboard** „Condition Monitoring“ zeigt sie, wie das Mittel
  steigt: die Heizdauer je Durchlauf, die Kurve des gleitenden Mittels
  mit der Schwelle bei 6 s, der aktuelle Wert und eine Tabelle der
  Alarme.
- Als **Aufgabe** (*task*) „Heizlampe überwachen“ läuft sie
  automatisch **jede Minute**. Liefert sie ein Ergebnis, schreibt die
  Datenbank selbst einen Punkt in die Messung `alarm`. Für jeden
  Heizvorgang gibt es dabei höchstens einen Alarm.

Niemand muss die Auswertung anstoßen. Weder die SPS noch ein Skript noch
ein Mensch am Bildschirm sind nötig.

### Zurück an die Anlage <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Zurück an die Anlage" }

Ein Eintrag im Dashboard hilft nur, wenn jemand hinschaut. Deshalb holt
sich die SPS das Ergebnis auch selbst und schaltet am Rack eine
**Alarmlampe**. Alle 5 Sekunden schickt sie eine Flux-Abfrage an den
Database Server und bekommt **eine Zahl** zurück: das Mittel der letzten
zehn Heizdauern. Das Rechnen bleibt in der Datenbank.

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.7rem'}}}%%
graph LR
A["SPS schickt<br/>Flux-Abfrage"] --> B["InfluxDB<br/>rechnet das Mittel"] --> C["SPS vergleicht<br/>mit 6 s"] --> D["Alarmlampe"]
```

??? example "SPS-Code: Trend aus InfluxDB lesen"
    Die Abfrage:

    ```iecst
    --8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-lesen.st:abfrage"
    ```

    Die Struktur, in die die Antwort geschrieben wird:

    ```iecst
    --8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-lesen.st:struktur"
    ```

    Die Entscheidung in der SPS:

    ```iecst
    --8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-lesen.st:auswerten"
    ```

Zwei Dinge sind dabei leicht zu übersehen:

- Die Abfrage beginnt mit `IXDB2_FLUX#`. Daran erkennt der Database
  Server, dass es sich um Flux handelt.
- Die Antwort wird **Spalte für Spalte** in die Struktur geschrieben.
  Weil zuerst der Zeitstempel kommt, braucht die Struktur auch dafür ein
  Element. Fehlt es, landet der Zeitstempel in `fMittel`, ohne dass ein
  Fehler gemeldet wird.

Der Preis: Die Schwelle von 6 s steht jetzt an **zwei Stellen**, in der
Aufgabe von InfluxDB und im SPS-Programm.

### Live: Die Lampe altert <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Live: Die Lampe altert" }

Der Stand vor dem Versuch: Die letzten sechs Läufe waren schon
schlechter, das Mittel liegt bei etwa **5,5 s**, unter der Schwelle.
Kein Alarm, die Lampe am Rack ist aus. Dann stellen wir am Poti die Lampe schlechter und fahren
zwei Läufe mit etwa **8 s**:

1. Nach dem ersten Lauf steigt das Mittel auf etwa 5,8 s. Noch kein
   Alarm.
2. Nach dem zweiten Lauf liegt es bei etwa 6,2 s und damit über der
   Schwelle. Innerhalb einer Minute erscheint in der Alarmtabelle ein
   **Eintrag**, und am Rack geht die **Alarmlampe** an.

Beobachtet dabei: Ein einzelner langer Lauf hätte den Alarm nicht
ausgelöst. Erst die **Reihe** zeigt, dass etwas nicht stimmt.

### Und in SQL Server? <span class="zeitangabe">ca. 8 Min.</span> { data-toc-label="Und in SQL Server?" }

Ganz ehrlich: Dieselbe Auswertung geht auch in SQL Server. Das gleitende
Mittel ist eine Zeile:

```sql
--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/vergleich-trend.sql"
```

1. Eine Fensterfunktion: Der Mittelwert wird über die aktuelle und die
   neun vorigen Zeilen gebildet. Das sind zusammen die letzten zehn.

Die Rechnung selbst ist also kein Argument für InfluxDB. Aufwendig wird
alles **drumherum**:

| Aufgabe | InfluxDB | SQL Server und SPS |
|---|---|---|
| gleitendes Mittel der letzten 10 | `movingAverage(n: 10)` | `AVG() OVER (…)`, genauso kurz |
| regelmäßig ausführen | Aufgabe (*task*) in der Datenbank | Die **SPS** müsste die Abfrage immer wieder selbst anstoßen (Timer im Programm) und das Ergebnis auswerten |
| Alarm ablegen | im selben Schritt (`to()`) | zusätzliche Tabelle, `INSERT` in einer Prozedur |
| Verlauf und Alarme anzeigen | Dashboard ist enthalten | zusätzliches Werkzeug nötig, z.B. HMI |
| alte Rohdaten verdichten oder löschen | Aufbewahrungsfrist und Aufgaben | selbst gebaute Jobs mit `DELETE` und Zusammenfassungstabellen |
| Werte in Zeitfenster bündeln | `aggregateWindow()` | `GROUP BY` mit Datumsrechnung |
| **wo liegt die Logik?** | an **einer** Stelle | **verteilt** auf SPS, Abfrage, Prozedur und Anzeige |

Der letzte Punkt zählt am meisten. Die Schwelle ändert sich von 6 auf 5
Sekunden: In InfluxDB ändert ihr eine Zahl in der Aufgabe. Bei der
verteilten Lösung müsst ihr wissen, in welchem der vier Teile sie
steckt, und alle Teile müssen zusammenpassen.

!!! warning "Der Preis dafür"
    Dafür betreibt ihr ein **weiteres System** neben SQL Server, mit
    eigener Abfragesprache, eigener Sicherung und eigenem Know-how.
    Lohnt sich das? Das hängt davon ab, wie viele solcher Auswertungen
    ihr braucht. Für **eine** Auswertung und bereits vorhandenen SQL
    Server ist SQL meist die einfachere Wahl.

---

### Kontrollfragen <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Kontrollfragen" }

<quiz>
Was bringt InfluxDB für die Detektion der Alterung und der dafür nötigen Datenauswertung mit, das ihr bei SQL Server und SPS selbst bauen müsstet? (Mehrfachauswahl möglich)

- [ ] Fremdschlüssel zwischen Heizdauer und Alarm.
  > Nein: Fremdschlüssel gibt es in InfluxDB nicht, das ist eine Stärke von SQL Server.
- [x] Funktionen für gleitende Mittel und Zeitfenster.
- [ ] Eine Transaktion, die Heizdauer und Alarm gemeinsam speichert.
  > Nein: Transaktionen über mehrere Messungen gibt es in InfluxDB nicht.
- [x] Eine Aufgabe, die die Abfrage regelmäßig ausführt.
- [x] Ein Dashboard, das den Verlauf und die Alarme anzeigt.
</quiz>

<quiz>
Gegeben ist die folgende Behauptung: Das gleitende Mittel der letzten 10 Heizdauern lässt sich in SQL Server mit einer Fensterfunktion berechnen. Welche Aussage trifft zu?

- [ ] Das geht in SQL Server nicht, deshalb ist InfluxDB nötig.
  > Nein: `AVG() OVER (…)` rechnet das in einer Zeile.
- [x] Die Rechnung ist nicht das Problem, aufwendig sind Zeitsteuerung, Alarmablage und Anzeige drumherum.
- [ ] Es geht nur, wenn die Daten in einer NoSQL-Datenbank liegen.
  > Nein: Es sind relationale Daten.
- [ ] Es geht, aber nur mit einer SPS als Zwischenstation.
  > Nein: Die SPS wird nicht gebraucht. Ob man sie einbindet, ist eine Entwurfsfrage.
</quiz>

**Offene Frage:** Die Schwelle soll von 6 auf 5 Sekunden sinken. Wo
müsst ihr bei der InfluxDB-Lösung eingreifen, wo bei einer Lösung aus
SPS, SQL-Abfrage und Prozedur? Was folgt daraus für Wartung und Fehlersuche?

??? note "Musterlösung anzeigen"
    InfluxDB: in der Aufgabe, in der die Schwelle als Zahl steht. In
    unserem Aufbau zusätzlich im SPS-Programm, das die Alarmlampe
    schaltet. Verteilte Lösung: Die Schwelle kann in der SPS, in der
    Abfrage oder in der Prozedur stehen, vielleicht sogar an mehreren Stellen.
    Man muss erst herausfinden, wo, und danach alle Stellen
    gleichzeitig ändern, sonst widersprechen sie sich. Je mehr Orte die
    Logik teilen, desto schwerer sind Änderungen und Fehlersuche. Das
    ist ein Argument für zentrale Logik, aber nicht automatisch für
    InfluxDB: Man kann auch SQL-Lösungen so bauen, dass die Logik an
    einer Stelle liegt, etwa in einer Prozedur.

---

[← Zurück zu Teil 2](block-15-teil-2.md){ .md-button }
[Weiter zu Teil 4: Wann eine Zeitreihendatenbank unumgänglich wird →](block-15-teil-4.md){ .md-button .md-button--primary }
