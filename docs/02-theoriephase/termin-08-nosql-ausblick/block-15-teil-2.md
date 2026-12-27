---
typ: theoriephase-block
termin: 8
block_id: "15"
datum: "2026-12-22"
kurztitel: "NoSQL-Datenbanken – Teil 2"
thema: "InfluxDB am Demonstrator: Datenmodell, Line Protocol, Unterschied zur Tabelle, neuer Messwert ohne Umkonfiguration, Nachteile und Grenzen"
lernziele:
  - "Ihr könnt erklären, wie InfluxDB einen Messwert ablegt (Messung, Tag, Feld, Zeitstempel)."
  - "Ihr könnt den Unterschied zwischen einer Tabellenzeile und einem Zeitreihenpunkt beschreiben."
  - "Ihr könnt begründen, warum ein neuer Messwert ohne Umkonfiguration gespeichert werden kann und was das für die Datenqualität bedeutet."
  - "Ihr könnt Nachteile und Grenzen einer schemafreien Zeitreihendatenbank benennen."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
musterloesungen_sichtbar: false
bearbeitungsstatus: entworfen
publish_date: 2026-12-22
---

# Teil 2: InfluxDB in Aktion (22.12.2026)

[← Zurück zu Teil 1](block-15-teil-1.md){ .md-button }
[Weiter zu Teil 3 →](block-15-teil-3.md){ .md-button .md-button--primary }

## Vorführung { .modus-uebung }

### Worum geht es?

Jetzt wird es konkret: Die SPS des Demonstrators schreibt ihre Daten in
InfluxDB. Wir schauen uns an, wie die Datenbank einen Messwert ablegt,
worin sich das von einer Tabellenzeile unterscheidet und was passiert,
wenn die SPS plötzlich einen neuen Messwert liefert. Zum Schluss geht
es um die Kehrseite: Was die Freiheit kostet.

!!! abstract "Lernziele"
    - Ihr könnt erklären, wie InfluxDB einen Messwert ablegt (Messung,
      Tag, Feld, Zeitstempel).
    - Ihr könnt den Unterschied zwischen einer Tabellenzeile und einem
      Zeitreihenpunkt beschreiben.
    - Ihr könnt begründen, warum ein neuer Messwert ohne Umkonfiguration
      gespeichert werden kann und was das für die Datenqualität
      bedeutet.
    - Ihr könnt Nachteile und Grenzen einer schemafreien
      Zeitreihendatenbank benennen.

---

### Was ist InfluxDB? <span class="zeitangabe">ca. 3 Min.</span> { data-toc-label="Was ist InfluxDB?" }

InfluxDB ist eine **Zeitreihendatenbank**: Sie ist für Werte gebaut,
die zu einem Zeitpunkt gemessen wurden und fast immer **neu
dazukommen**, nie geändert werden. Das ist genau die Art von Daten, die
eine SPS erzeugt. Dafür bringt sie mit:

- schnelles Schreiben vieler Punkte,
- eine Abfragesprache (Flux) mit Funktionen für den Umgang mit Zeit:
  Zeitfenster, gleitende Mittelwerte, Änderungsraten,
- automatisches Löschen alter Daten und Aufgaben zum Verdichten,
- eine Weboberfläche mit **Data Explorer**, Dashboards und Aufgaben, die
  regelmäßig laufen.

Bedient wird sie über den Browser. Die SPS schreibt über denselben
TwinCAT Database Server wie in Termin 7, er hat jetzt nur eine zweite
Datenbank konfiguriert.

### So legt InfluxDB einen Messwert ab <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="So legt InfluxDB einen Messwert ab" }

Ein Datenpunkt besteht aus vier Teilen:

| Teil | Bedeutung | Beispiel |
|---|---|---|
| **Messung** (*measurement*) | Art der Daten, vergleichbar mit einem Tabellennamen | `heizvorgang` |
| **Tag** | beschreibende Angabe zum Filtern und Gruppieren, immer Text | `anlage=Testzelle` |
| **Feld** (*field*) | der eigentliche Messwert | `heizdauer_s=4.12` |
| **Zeitstempel** | wann gemessen, auf die Nanosekunde genau | `1797236400000000000` |

InfluxDB nimmt Daten im **Line Protocol** entgegen, einem Textformat mit
einer Zeile je Punkt:

```text
--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-line-protocol.lp"
```

Drei Dinge fallen auf: Ein Punkt kann **mehrere Felder** tragen. Die
Temperaturkurve besteht aus vielen einzelnen Punkten, jeder mit eigenem
Zeitstempel. Und den Alarm, den wir in Teil 3 sehen, schreibt die
Datenbank selbst.

??? info "Messung, Tag und Feld im Vergleich zu SQL"
    Grob gilt: Die Messung entspricht dem Tabellennamen, die Felder den
    Messwert-Spalten und die Tags den Spalten, nach denen ihr filtert
    (`WHERE anlage = 'Testzelle'`). Der wichtige Unterschied: Tags sind
    **indiziert** und damit schnell zu filtern, Felder nicht. Wer eine
    Angabe, nach der später gefiltert wird (etwa die Anlage), als Feld
    statt als Tag speichert, bezahlt das mit langsamen Abfragen.

### Einschub: „Tabelle ist nicht gleich Tabelle“ <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Einschub: Tabelle ist nicht gleich Tabelle" }

Im Data Explorer sieht ein Ergebnis aus wie eine Tabelle. Das verdeckt
einen Unterschied zur relationalen Welt:

**SQL Server:** Ein Heizvorgang ist **eine Zeile**. Alle Werte stehen
nebeneinander und gehören durch die Zeile zusammen:

| Zeitpunkt | Heizdauer_s | Starttemperatur | Gewicht_g |
|---|---|---|---|
| 09:15:00 | 4,12 | 24,8 | 118,4 |

**InfluxDB:** Die Abfrage liefert zunächst **eine Zeile je Feld**. Der
Name des Feldes steht in einer Spalte, der Wert in einer anderen:

| _time | _field | _value |
|---|---|---|
| 09:15:00 | heizdauer_s | 4,12 |
| 09:15:00 | starttemperatur | 24,8 |
| 09:15:00 | gewicht_g | 118,4 |

<!-- DEMO-START -->
??? example "Flux-Abfrage 1: eine Zeile je Feld"
    Im Data Explorer auf **Script Editor** umschalten, die Abfrage
    einfügen und mit *Submit* ausführen (Darstellung **Table**):

    ```text
    from(bucket: "demonstrator")
      |> range(start: -30d)
      |> filter(fn: (r) => r._measurement == "heizvorgang" and r.quelle == "sps")
      |> last()
      |> group()
      |> keep(columns: ["_time", "_field", "_value"])
    ```
<!-- DEMO-ENDE -->


Erst die Funktion `pivot()` dreht das in die gewohnte breite Form. Eine
Zeile ist hier also keine Einheit, die die Datenbank
zusammenhält. Zusammen gehört, was **dieselbe Messung, dieselben Tags
und denselben Zeitstempel** hat.

<!-- DEMO-START -->
??? example "Flux-Abfrage 2: ein Heizvorgang in einer Zeile"
    Dieselbe Abfrage, nur mit `pivot()` am Ende:

    ```text
    from(bucket: "demonstrator")
      |> range(start: -30d)
      |> filter(fn: (r) => r._measurement == "heizvorgang" and r.quelle == "sps")
      |> last()
      |> group()
      |> pivot(rowKey: ["_time"], columnKey: ["_field"], valueColumn: "_value")
      |> keep(columns: ["_time", "heizdauer_s", "starttemperatur"])
    ```
<!-- DEMO-ENDE -->


Hinzu kommen zwei Unterschiede: Es gibt **keinen Fremdschlüssel**. Der
Temperaturverlauf aus Termin 7 verwies per `Durchlauf_ID` auf seinen
Durchlauf, hier gehört er über Zeitstempel und Tags dazu. Und ein Punkt
mit **gleicher Messung, gleichen Tags und gleichem Zeitstempel
überschreibt** den vorigen.

!!! note "Ehrlich bleiben"
    Bei der Datenmenge unseres Demonstrators merkt ihr **keinen
    Geschwindigkeitsunterschied** zu SQL Server. Der Vorteil zeigt sich
    erst bei sehr viel mehr Daten, dazu mehr in Teil 4.

### Die Daten im Data Explorer <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Die Daten im Data Explorer" }

Im Data Explorer sehen wir die Daten, die der Demonstrator geschrieben
hat. Dazu gehört eine **Vorgeschichte** aus einem Skript (als
`quelle=simuliert` gekennzeichnet) und die Läufe, die wir live fahren
(`quelle=sps`). Wir starten einen neuen Durchlauf und schauen zu, wie
nach seinem Ende ein neuer Punkt erscheint:

- die Heizdauer als Kurve über alle Läufe,
- die Temperaturkurve des einzelnen Laufs.

<!-- DEMO-START -->
??? example "PowerShell: Vorgeschichte einspielen"
    Im Ordner `code` des Kurses, mit gesetztem InfluxDB-Token (nicht mit
    `-Leeren`, sonst ist der erste Testlauf wieder gelöscht):

    ```powershell
    .\demo-vorgeschichte.ps1
    ```
<!-- DEMO-ENDE -->


<!-- DEMO-START -->
??? example "Flux-Abfrage: Heizdauern pro Durchlauf über der Zeit"
    Script Editor, Darstellung **Graph**. Gezeigt werden die simulierte
    Vorgeschichte und der vorherige Testlauf (je eine Linie je `quelle`):

    ```text
    from(bucket: "demonstrator")
      |> range(start: -30d)
      |> filter(fn: (r) => r._measurement == "heizvorgang" and r._field == "heizdauer_s")
      |> group(columns: ["quelle"])
    ```
<!-- DEMO-ENDE -->


<!-- DEMO-START -->
??? example "Flux-Abfrage: alle gespeicherten Temperaturverläufe"
    Dieselbe Darstellung (**Graph**). Über eine manuelle Auswahl mit der
    Maus lässt sich in einen einzelnen Heizvorgang hineinzoomen, auch in
    den zuletzt gefahrenen Testlauf:

    ```text
    from(bucket: "demonstrator")
      |> range(start: -30d)
      |> filter(fn: (r) => r._measurement == "heizung" and r._field == "temperatur")
      |> group(columns: ["quelle"])
    ```
<!-- DEMO-ENDE -->


Auf eine Besonderheit achtet bitte schon jetzt: Wir mussten **nichts
anlegen**, keine Tabelle, keine Spalten. Die erste Zeile einer Messung
legt sie an.

### Spontan: ein neuer Messwert <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Spontan: ein neuer Messwert" }

Die Anlage wiegt jedes Teil, aber das Gewicht haben wir bisher nicht
gespeichert. Wir ergänzen es jetzt live. Damit die Ergänzung
verständlich wird, hier zuerst, **wie die Daten vom Programm in die
Datenbank kommen**.

**Der Weg eines Heizvorgangs:**

```mermaid
%%{init: {'themeVariables': {'fontSize': '0.7rem'}}}%%
graph LR
A["Struktur in der SPS<br/>(Variable mit den<br/>Kennwerten)"] --> B["Database Server<br/>übersetzt in<br/>Line Protocol"] --> C["InfluxDB<br/>speichert den<br/>Punkt"]
```

1. **In der SPS** liegen die Kennwerte eines Heizvorgangs in einer
   Struktur (`ST_Heizvorgang`). Sie ist wie ein Datensatz aufgebaut: ein
   Element je Wert. Über Attribute, die direkt über dem Element stehen,
   legt der Programmierer fest, welche Rolle das Element in InfluxDB
   spielt: `TagName` macht es zum Tag, `FieldName` zum Feld, und der
   angegebene Name wird der Name in der Datenbank.
2. **Nach jedem Durchlauf** füllt die SPS die Struktur mit den
   aktuellen Werten und übergibt sie dem Database Server, dazu den Namen
   der Messung (`heizvorgang`).
3. **Der Database Server** liest die Attribute, baut daraus eine Zeile
   im Line Protocol (siehe oben) und schickt sie an InfluxDB. Den
   Zeitstempel ergänzt er selbst.

So sieht die Struktur heute aus, und so wird sie gefüllt:

```iecst
--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-struktur.st:struktur"

--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-struktur.st:befuellen"
```

Daraus entsteht je Heizvorgang genau eine Zeile:

```text
heizvorgang,anlage=Testzelle,quelle=sps heizdauer_s=4.12,starttemperatur=24.8 1797236400000000000
```

| Aus der SPS-Struktur | Wird im Line Protocol zu |
|---|---|
| Name der Messung, beim Übergeben angegeben | `heizvorgang` |
| `sAnlage` mit `TagName := 'anlage'` | Tag `anlage=Testzelle` |
| `sQuelle` mit `TagName := 'quelle'` | Tag `quelle=sps` |
| `fHeizdauer` mit `FieldName := 'heizdauer_s'` | Feld `heizdauer_s=4.12` |
| `fStarttemperatur` mit `FieldName := 'starttemperatur'` | Feld `starttemperatur=24.8` |

**Jetzt die Ergänzung.** Das Gewicht soll mit in den Heizvorgang. Dazu
sind **zwei Zeilen SPS-Code** nötig: ein neues Element in der Struktur,
und beim Füllen eine Zuweisung:

```iecst
--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-gewicht.st:struktur"

--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-gewicht.st:zuweisung"
```

Der Database Server findet das neue Element samt Attribut selbst und
hängt `gewicht_g=118.4` an die Zeile an. Wir laden das Programm, fahren
einen Lauf, und im Data Explorer taucht das Feld `gewicht_g` auf. **In
InfluxDB haben wir nichts umkonfiguriert.**

Die SPS hat damit die **Hoheit darüber, was gespeichert wird**. Bei
SQL Server wäre vorher ein `ALTER TABLE` nötig gewesen, mit der
Abstimmung zwischen SPS-Programmierer und Datenbankverwaltung.

### Die Kehrseite: Nachteile und Grenzen <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Die Kehrseite: Nachteile und Grenzen" }

Dieselbe Freiheit, die eben bequem war, ist auch die größte Schwäche.
Wir zeigen es live: Jemand tippt einen Feldnamen falsch,
`heizdaur_s` statt `heizdauer_s`.

<!-- DEMO-START -->
??? example "Eingabe mit dem Tippfehler (Line Protocol)"
    In der Weboberfläche: **Load Data → Buckets → demonstrator → Add Data
    → Line Protocol → Enter Manually**, diese eine Zeile einfügen (ohne
    Zeitstempel, es gilt „jetzt") und absenden. Der Fehler steckt in
    `heizdaur_s`:

    ```text
    heizvorgang,anlage=Testzelle,quelle=handeingabe heizdaur_s=4.2,starttemperatur=24.8
    ```
<!-- DEMO-ENDE -->


Das passiert:

1. InfluxDB nimmt die Zeile **ohne Fehlermeldung** an.
2. Im Data Explorer taucht ein **neues Feld `heizdaur_s`** auf.
3. In der Heizdauer-Kurve fehlt der Punkt, denn er steckt im falschen
   Feld. Auswertungen, die nach `heizdauer_s` fragen, sehen ihn nie.

<!-- DEMO-START -->
??? example "Flux-Abfrage: alte und neue Daten nebeneinander"
    Script Editor, Darstellung **Table**. Man sieht den Lauf von der
    SPS und den von Hand eingegebenen Lauf, bei dem der Wert in der Spalte
    `heizdaur_s` steht (und `heizdauer_s` leer ist). Die SPS-Läufe mit
    `gewicht_g` zeigen außerdem das in der SPS ergänzte Feld:

    ```text
    from(bucket: "demonstrator")
      |> range(start: -30d)
      |> filter(fn: (r) => r._measurement == "heizvorgang" and (r.quelle == "sps" or r.quelle == "handeingabe"))
      |> group()
      |> pivot(rowKey: ["_time"], columnKey: ["_field"], valueColumn: "_value")
      |> keep(columns: ["_time", "quelle", "heizdauer_s", "heizdaur_s", "starttemperatur", "gewicht_g"])
      |> sort(columns: ["_time"])
    ```
<!-- DEMO-ENDE -->


<!-- DEMO-START -->
??? example "Flux-Abfrage: Heizdauern anzeigen, der Eintrag fehlt"
    Dieselbe Abfrage wie bei der Heizdauer-Kurve. Die Handeingabe
    erscheint nicht, weil sie im Feld `heizdaur_s` liegt:

    ```text
    from(bucket: "demonstrator")
      |> range(start: -30d)
      |> filter(fn: (r) => r._measurement == "heizvorgang" and r._field == "heizdauer_s")
      |> group(columns: ["quelle"])
    ```
<!-- DEMO-ENDE -->


Die Datenbank kann nicht wissen, dass es ein Tippfehler war, weil es
kein Schema gibt, gegen das sie prüfen könnte. SQL Server hätte sofort
„Ungültiger Spaltenname“ gemeldet.

Weitere Nachteile und Grenzen, die ihr kennen solltet:

| Nachteil | Was das bedeutet |
|---|---|
| **Keine Schemaprüfung** | Tippfehler und falsche Einheiten fallen nicht auf, die Qualität der Daten liegt bei der Anwendung. |
| **Alte Punkte ohne Wert** | Das neue Feld `gewicht_g` gibt es nur für Punkte ab dem Tag der Änderung. Frühere Läufe haben keinen Wert, und ihn nachzutragen ist aufwendig. |
| **Datentyp liegt fest** | Wurde ein Feld als Dezimalzahl angelegt, kann derselbe Name nicht mit Text oder Ganzzahl beschrieben werden, der Schreibvorgang schlägt fehl. |
| **Keine Fremdschlüssel** | Verweise zwischen Daten prüft niemand. Es gibt auch keine Transaktion über mehrere Messungen hinweg. |
| **Ändern und Löschen sind umständlich** | Zeitreihen sind zum Anhängen gebaut, nachträgliches Korrigieren ist nicht vorgesehen. |
| **Kein Standard** | Flux lernt ihr nur für InfluxDB, bei einem Wechsel des Systems beginnt ihr neu. |
| **Betrieb und Know-how** | Ein weiteres System bedeutet Installation, Sicherung, Updates und jemanden, der es kann. |

!!! note "Fair bleiben"
    Auch SQL Server kann ein neues Feld aufnehmen (`ALTER TABLE … ADD`).
    Der Unterschied ist, dass dort jemand diesen Schritt bewusst
    ausführen muss. Das kostet Zeit, **schützt aber vor genau dem
    Tippfehler** von eben.

---

### Kontrollfragen <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Kontrollfragen" }

<quiz>
Gegeben ist eine Zeile aus einem Line Protocol: `heizvorgang,anlage=Testzelle,quelle=sps heizdauer_s=4.12 1797236400000000000`

1. Messung
2. Tag
3. Feld
4. Zeitstempel

Was ist in dieser Zeile was?

- [[3]] `heizdauer_s=4.12`
- [[1]] `heizvorgang`
- [[4]] `1797236400000000000`
- [[2]] `quelle=sps`

---
Tipp: Der Messwert selbst ist das Feld. Tags beschreiben ihn und dienen zum Filtern.
</quiz>

<quiz>
Die SPS schreibt versehentlich in das Feld `heizdaur_s` statt `heizdauer_s`. Was passiert?

- [ ] InfluxDB lehnt den Schreibvorgang mit einer Fehlermeldung ab.
  > Nein: Es gibt kein Schema, gegen das geprüft werden könnte.
- [ ] InfluxDB korrigiert den Namen automatisch.
  > Nein: Die Datenbank kann nicht wissen, was gemeint war.
- [x] InfluxDB legt stillschweigend ein neues Feld an, Abfragen auf `heizdauer_s` sehen den Wert nicht.
- [ ] Der Wert landet im Feld `heizdauer_s`, weil beide Namen ähnlich sind.
  > Nein: Feldnamen werden Zeichen für Zeichen verglichen.
</quiz>

<quiz>
Was war nötig, damit InfluxDB den neuen Messwert `gewicht_g` aufnimmt?

- [ ] Ein `ALTER TABLE` in InfluxDB.
  > Nein: Es gibt keine Tabellen, die man ändern müsste.
- [ ] Ein Neustart der Datenbank.
  > Nein: Das Feld wird beim ersten Schreiben angelegt.
- [ ] Eine Änderung der Konfiguration im Database Server.
  > Nein: Die Konfiguration kennt nur die Datenbank, nicht die einzelnen Felder.
- [x] Ein Element in der SPS-Struktur und eine Zuweisung im SPS-Code.
</quiz>

<quiz>
Welche Aussagen über InfluxDB sind Nachteile oder Grenzen? (Mehrfachauswahl möglich)

- [x] Tippfehler in Feldnamen bleiben unbemerkt.
- [ ] Neue Messgrößen brauchen eine Änderung am Schema.
  > Nein: Das ist ein Vorteil, kein Nachteil.
- [x] Fremdschlüssel gibt es nicht, Verweise prüft niemand.
- [x] Die Abfragesprache gilt nur für dieses System.
- [ ] Es lassen sich keine Zeitstempel speichern.
  > Nein: Der Zeitstempel gehört zu jedem Punkt.
</quiz>

---

[← Zurück zu Teil 1](block-15-teil-1.md){ .md-button }
[Weiter zu Teil 3: Auswertung in der Datenbank →](block-15-teil-3.md){ .md-button .md-button--primary }
