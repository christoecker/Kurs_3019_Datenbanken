<!--
Dozenten-Skript (Zettel für die Vorführung) zu docs/02-theoriephase/termin-08-nosql-ausblick/block-15.md und Teil 1-5.
Wird NICHT von MkDocs veröffentlicht (exclude_docs) und das PDF nicht versioniert.
Bauen: docs/02-theoriephase/_skript-werkzeuge/build-skripte.ps1 termin-08-nosql-ausblick
Box-Typen: aufgabe | loesung | hinweis | warnung | ergaenzung | bs
Kein Token in dieses Dokument schreiben (öffentliches Repo)!
-->

```{=latex}
{\Large\bfseries\color{cUebung} Termin 8, Block 15 -- Vorführung: NoSQL mit InfluxDB am Demonstrator}\hfill{\color{black!65}90 Min.}\par
\vspace{-2pt}{\color{cUebung}\rule{\linewidth}{1.6pt}}\par\vspace{2pt}
{\small\textbf{Fallstudie:} Demonstrator Wiegen-Fördern-Heizen \quad|\quad \textbf{KI-Einsatz:} keiner \quad|\quad \textbf{Werkzeug:} InfluxDB 2.10 (Weboberfläche), TwinCAT 3 (XAE 4026), TF6420}
```

::: hinweis
**Story:** Derselbe Prozess wie in Termin 7 (Wiegen, Fördern, Heizen), aber
jetzt schreibt die SPS die Daten in **InfluxDB**. Gründe für eine
Zeitreihendatenbank könnten **Geschwindigkeit und Datenmenge** sein (das
trifft hier **nicht** zu) oder die **Datenverarbeitung auf der
Datenbankseite**. Genau das nutzen wir für ein einfaches **Condition
Monitoring**: Überwacht wird die **Heizdauer**.

**Ziel:** Die Studierenden sehen, was eine Zeitreihendatenbank mitbringt
(Datenmodell, Auswertung, Alarm), und lernen ihre **Nachteile** kennen.
NoSQL wird **nicht** als „besser" verkauft. Die Studierenden haben nichts
installiert, sie arbeiten nur mit den Kontrollfragen auf der Kurswebseite.
Der zweite Teil des Termins ist die Probeklausur in ILIAS.
:::

| Teil | Seite | Demo | Zeit |
|:--------------------------------------|:-------------|:------------------------------------------|---------:|
| Einstieg, Aufbau, Demonstrator        | Hauptseite   | Diagramm, **Lauf 1** (Prozessablauf, DB leer) | 5 Min.  |
| 1 Was ist NoSQL?                      | Teil 1       | keine                                     | 20 Min. |
| 2 InfluxDB in Aktion                  | Teil 2       | Data Explorer mit Lauf 1, **Vorgeschichte einspielen**, Signalverläufe, **Live-Coding**, **Lauf 2**, Tippfehler | 30 Min. |
| 3 Condition Monitoring                | Teil 3       | Heizkurven, Dashboard, Task, **Lauf 3 und 4** (Lampe altert) | 35 Min. |
| 4 Wann unumgänglich?                  | Teil 4       | keine (Rechnung)                          | 14 Min. |
| 5 Entscheidungshilfe, Klausurfragen   | Teil 5       | keine                                     | 10 Min. |

::: warnung
**Die Zeitangaben der Seiten summieren sich auf etwa 115 Minuten.** Kürzen:
Kontrollfragen von Teil 1, 2 und 4 als Hausaufgabe nach dem Termin
(Studierende können sie auf der Seite lösen), den SQL-Vergleich in Teil 3
(8 Min.) auf die Tabelle verkürzen, Teil 4 und 5 jeweils auf die Rechnung
bzw. die Checkliste beschränken. **Nicht kürzen:** die Live-Demo in Teil 2
und 3, sie trägt den Termin.
:::

# Vorbereitung [Tag des Termins, vorher]{.zeit}

## 1. Wo liegt was

| Was | Ort |
|:-------------------------|:---------------------------------------------------------------|
| Kursseite | `docs/02-theoriephase/termin-08-nosql-ausblick/block-15.md` und `block-15-teil-1..5.md` |
| Demo-Skripte, Flux-Abfragen | `docs/02-theoriephase/termin-08-nosql-ausblick/code/` (`demo-leeren.ps1`, `demo-vorgeschichte.ps1`, `demo-dashboard.ps1`, `demo-*.flux`, `demo-tippfehler.lp`) |
| **TwinCAT-Projekt** | `docs/02-theoriephase/termin-08-nosql-ausblick/TcProjekt_Termin08/TcProjekt_Termin08.sln` (eigenes, privates Git-Repo im Kurs-Repo ignoriert) |
| **Ausgangsstand des Projekts** | Zweig `generalprobe`, Tag `kurs-05-start-trend` (LCD zeigt die Heizdauer, SPS liest den Trend und schaltet die Alarmlampe, **kein** `gewicht_g`) |
| InfluxDB | Entwicklungsrechner, `http://localhost:8086`, Org `Hellwig`, Bucket `demonstrator` |

::: warnung
**Token:** Das Skript fragt den InfluxDB-Token ab (Umgebungsvariable
`INFLUX_TOKEN` oder verdeckte Eingabe). Den Token nie in Dateien oder ins
Repo schreiben. Zum Setzen für die Sitzung:
`$env:INFLUX_TOKEN = '<Token>'`.
:::

## InfluxDB starten (zuerst)

- [ ] **Vor dem Termin InfluxDB starten** (PowerShell). Das Skript beendet
      einen laufenden Server, startet ihn neu und öffnet die Weboberfläche
      `http://localhost:8086`. Die Daten bleiben erhalten. Das Fenster von
      `influxd` **offen lassen**.

```powershell
D:\CGT\Lehre\DUD\00-projektsteuerung\influxdb-starten.ps1
```

## 2. TwinCAT-Projekt vorbereiten

- [ ] **Projekt in den Ausgangsstand bringen** (PowerShell, XAE vorher
      **ohne Speichern** schließen):

```powershell
cd D:\CGT\Lehre\DUD\docs\02-theoriephase\termin-08-nosql-ausblick\TcProjekt_Termin08
git status --short
git restore .
git switch generalprobe
git status -sb
git rev-parse generalprobe "kurs-05-start-trend^{commit}"
```

Die beiden letzten Hashes müssen **gleich** sein, `git status` zeigt
keine Änderungen.

- [ ] `TcProjekt_Termin08.sln` öffnen, Zielsystem = IPC des Racks, **Build**
      (keine Fehler), **Activate Configuration**, Login, Start. Falls
      TwinCAT neu startet: Rack abwarten, dann Login.
- [ ] **TF6420 prüfen:** Lizenz (Testlizenz läuft nach wenigen Tagen ab)
      aktiv, im Configurator der **Verbindungstest** zur InfluxDB erfolgreich
      und Database Server läuft. Läuft die SPS auf dem IPC, ist das Zielsystem
      im Configurator der **IPC** und der Server die **IP des
      Entwicklungsrechners** an der Leitung zum IPC
      (`http://<IP>:8086`, **nicht** `localhost`). Die IP nach jedem
      Netzwerkwechsel prüfen (`ipconfig`).
- [ ] Am Rack: **Schalter 5** an (Aufzeichnung ein). LED 5 leuchtet = alles
      gut, **schnelles Blinken = Schreibfehler**.

## 3. Rack und Testläufe

**Ablauf eines Durchlaufs** (Taster 1 bis 4 und Schalter 5 am Rack):

1. Waage leer, **Taster 1** (Tara).
2. Werkstück auf die Waage legen (Gewicht > 5 g), kurz warten (Steady
   State), wieder **entnehmen**.
3. Werkstück auf das Band legen (Lichtschranke B20), das Band fährt
   automatisch bis zum Ofen (B22).
4. **Taster 3** heizt bis 35 °C, das **LCD zeigt die Heizdauer**. Zeitlimit
   10 s (sonst Fehler F03).
5. **Taster 4** startet den Abtransport bis B23, Werkstück **entnehmen**.
   Danach wird der Datenpunkt geschrieben.
6. Fehler quittieren: Taster 1 und 2 gleichzeitig (Waage leer, B20/B22/B23
   frei).

**Testläufe vorab** (alle, **bevor** der Bucket in Abschnitt 4 geleert wird):

- [ ] **Testlauf gesund:** Poti R20 (Lampenalterung) auf Anschlag „neu". Soll:
      Heizdauer **etwa 4 s**, LED 5 leuchtet. Prüfen: Data Explorer mit
      `code/demo-kennwerte.flux` (Table) zeigt einen Punkt mit
      `quelle=sps`.
- [ ] **Testlauf gealtert:** R20 so weit zurückdrehen, dass die Heizdauer
      **etwa 8 s** beträgt (unter dem Limit von 10 s!). Position am Gehäuse
      **markieren**. Danach R20 wieder auf „neu".
- [ ] **Live-Coding proben** (siehe Teil 2, Abschnitt „Spontan"). Das
      Ergebnis lässt sich mit der fertigen Fassung vergleichen:

```powershell
cd D:\CGT\Lehre\DUD\docs\02-theoriephase\termin-08-nosql-ausblick\TcProjekt_Termin08
$p = "TcProjekt_Termin08/Prozesssteuerung"
git diff kurs-05-start-trend kurs-06-messwert-trend -- "$p/DUTs" "$p/POUs/FB_InfluxDB.TcPOU"
```

- [ ] **Danach den Ausgangsstand wieder laden** (XAE schließen **ohne
      Speichern**), dann Build, Activate, Login, Start. Der Stand auf dem
      Rack muss `kurs-05-start-trend` sein (kein `gewicht_g`):

```powershell
cd D:\CGT\Lehre\DUD\docs\02-theoriephase\termin-08-nosql-ausblick\TcProjekt_Termin08
git restore .
git status -sb
```

- [ ] Optional: **Tippfehler-Zeile** einmal einfügen (siehe Teil 2).

## 4. Bucket leeren und Dashboard prüfen

::: warnung
**Ablauf am Tag des Termins:** Der Bucket ist **zu Beginn des Termins
komplett leer**. Die simulierte Vorgeschichte wird erst **live in Teil 2**
eingespielt, deshalb jetzt **nicht** `demo-vorgeschichte.ps1` ausführen.
Nach dem Leeren **keinen** Testlauf mehr machen, der Lauf 1 findet im Termin
statt.
:::

**Schritt 1:** Ordner wechseln und Token für diese PowerShell-Sitzung
setzen (verdeckte Eingabe, den Token aus der InfluxDB-Oberfläche per
Rechtsklick einfügen). **Dieses Fenster offen lassen**, du brauchst es in
Teil 2 wieder:

```powershell
cd D:\CGT\Lehre\DUD\docs\02-theoriephase\termin-08-nosql-ausblick\code
$env:INFLUX_TOKEN = Read-Host 'InfluxDB-Token' -MaskInput
```

**Schritt 2:** Bucket komplett leeren (löscht Testläufe, `gewicht_g`,
Tippfehler und alte Alarme; Dashboard und Aufgabe bleiben):

```powershell
.\demo-leeren.ps1
```

**Schritt 3 (Probelauf, sendet nichts):** zeigt die Kennzahlen, die die
Vorgeschichte später haben wird:

```powershell
.\demo-vorgeschichte.ps1 -NurAnzeigen
```

| Kontrollausgabe des Skripts | Soll |
|:------------------------------------|:------------------|
| Heizvorgänge | 672 |
| Mittel der letzten 10 | **etwa 5,4 bis 5,5 s** (Schwelle 6 s) |
| nach 1 Live-Lauf mit 8 s | etwa 5,8 s |
| nach 2 Live-Läufen mit 8 s | etwa 6,2 s (**über** der Schwelle) |

**Schritt 4:** Dashboard und Alarmaufgabe (nur nötig, wenn sie fehlen oder
geändert wurden; sie bleiben beim Leeren erhalten). Vorhandene Objekte mit
gleichem Namen werden ersetzt:

```powershell
.\demo-dashboard.ps1
```

**Schritt 5 (optional, prüft die Abfragen vorab):** zeigt nur die Flux-Texte,
sendet nichts:

```powershell
.\demo-dashboard.ps1 -NurAnzeigen
```

- [ ] In der Weboberfläche: **Dashboards → Condition Monitoring**,
      Zeitraum **Past 30d**, automatische Aktualisierung auf **10 s**.
      Der Bucket ist leer, die Zellen zeigen „No Results", die Alarmtabelle
      ist leer.
- [ ] **Tasks:** „Heizlampe überwachen" ist **aktiv** (läuft jede Minute).
      Bei leerem Bucket sollte die Aufgabe **ohne Fehler** laufen (in der
      Laufhistorie prüfen).
- [ ] Browser-Reiter vorbereiten: (1) Data Explorer, (2) Dashboard,
      (3) Tasks, (4) Load Data > Buckets, (5) Kurswebseite.
- [ ] Zum Kopieren bereit: die Abfragen aus Teil 2, `demo-heizkurven.flux`,
      `demo-tippfehler.lp` (Inhalt der Dateien im Editor offen).
- [ ] Rack bereit: Poti R20 auf „neu", Schalter 5 an, Waage leer.

::: hinweis
**Läufe vor dem Poti-Versuch:** Die Heizvorgänge dürfen **höchstens etwa 5 s** dauern (Poti R20 auf „neu"), damit nicht versehentlich ein Alarm ausgelöst wird. Bis zu **vier gesunde Läufe**
(Lauf 1, Lauf 2 und ggf. Wiederholungen) verändern das Mittel nicht, sie
ersetzen nur die vier alten Normalwerte im Fenster der letzten zehn. Ein
**fünfter** gesunder Lauf würde bereits einen langsamen Lauf aus dem Fenster
schieben, und der Alarm käme später oder gar nicht. Gescheiterte Läufe
(Fehler vor dem Heizen) schreiben nichts und zählen nicht.
:::


```{=latex}
\clearpage
```

# Einstieg und Teil 1 [ca. 25 Min.]{.zeit}

**Hauptseite:** Das Diagramm aus Termin 7 zeigen. Nur die Datenbank wird
getauscht (InfluxDB statt SQL Server, Weboberfläche statt SSMS). Der Prozess
bleibt derselbe: Wiegen, Fördern, Heizen. Ziel des Termins: **wann** passt
welche Speicherform, nicht **wie** die SPS schreibt.

## Lauf 1: der Prozessablauf [ca. 4 Min.]{.zeit}

Der Bucket ist **leer**. Den Prozess nochmal vorführen, dabei entstehen die
ersten Daten:

- [ ] **Poti R20 auf „neu"**, Schalter 5 an, LED 5 leuchtet, Waage leer.
- [ ] Durchlauf fahren (Taster-Folge siehe Abschnitt 3). Beim Heizen zeigt das
      **LCD** die Heizdauer (etwa 4 s), die Studierenden sehen den Prozess.
- [ ] Beim Abtransport sagen: „Jetzt schreibt die SPS in InfluxDB. Was dort
      ankommt, schauen wir uns gleich in Teil 2 an."

::: hinweis
**Wichtig:** Lauf 1 zählt als **gesunder Lauf** (siehe Regel in Abschnitt 4).
Nach dem Durchlauf **nichts am Rack verstellen**.
:::

::: hinweis
**Hinweisen auf:**

- NoSQL ist ein **Sammelbegriff**, kein Standard und **nicht „besser"**.
- Das JSON-Dokument ist **kein** InfluxDB-Format (Dokumentdatenbank wie
  MongoDB). Ein Dokument ist **ein Eintrag**, keine Datei.
- ACID und BASE, CAP, Schema-on-write/-on-read: Die fünf Begriffe sind das
  Rüstzeug für die Klausurfragen am Ende.
:::

Kontrollfragen von Teil 1 (Zuordnung, „NoSQL"-Aussage, Eventual
Consistency) kurz in der Gruppe lösen lassen oder als Hausaufgabe.

# Teil 2: InfluxDB in Aktion [ca. 30 Min.]{.zeit}

## Die ersten Daten: Messung, Tag, Feld [ca. 8 Min.]{.zeit}

Im Bucket liegen bisher **nur die Daten von Lauf 1**. **Load Data → Buckets**
kurz zeigen („so viel zur Einrichtung, mehr gibt es nicht"), dann im
**Data Explorer → Script Editor** (Darstellung **Table**).

**Abfrage 1: eine Zeile je Feld**

```text
from(bucket: "demonstrator")
  |> range(start: -3h)
  |> filter(fn: (r) => r._measurement == "heizvorgang" and r.quelle == "sps")
  |> last()
  |> group()
  |> keep(columns: ["_time", "_field", "_value"])
```

Ergebnis: Zeilen für `heizdauer_s` und `starttemperatur`, **mit demselben
Zeitstempel**. Aussage: „Ein Heizvorgang ist hier keine Zeile, sondern
**eine Zeile je Feld**."

**Abfrage 2: ein Heizvorgang in einer Zeile**

```text
from(bucket: "demonstrator")
  |> range(start: -3h)
  |> filter(fn: (r) => r._measurement == "heizvorgang" and r.quelle == "sps")
  |> last()
  |> group()
  |> pivot(rowKey: ["_time"], columnKey: ["_field"], valueColumn: "_value")
  |> keep(columns: ["_time", "heizdauer_s", "starttemperatur"])
```

Ergebnis: **eine** Zeile mit den Spalten `_time`, `heizdauer_s`,
`starttemperatur`. Das ist der Einschub „Tabelle ist nicht gleich Tabelle".
Der Unterschied zur ersten Abfrage ist **eine Zeile**: `pivot`.

::: hinweis
**Hinweisen auf:** Tags (`anlage`, `quelle`) sind indiziert, Felder nicht.
„Wir haben **nichts angelegt**": keine Tabelle, keine Spalten, die erste
Zeile einer Messung legt sie an. **Ehrlich:** Bei dieser Datenmenge gibt es
**keinen Geschwindigkeitsunterschied** zu SQL Server.
:::

## Vorgeschichte einspielen, Signalverläufe [ca. 6 Min.]{.zeit}

Ein einzelner Lauf sagt wenig über die Lampe. Jetzt kommen **vier Wochen
Vorgeschichte** dazu, aus einem Skript (`quelle=simuliert`). **Im selben
PowerShell-Fenster** (Token noch gesetzt) **ohne** `-Leeren`, sonst wäre
Lauf 1 gelöscht:

```powershell
cd D:\CGT\Lehre\DUD\docs\02-theoriephase\termin-08-nosql-ausblick\code
.\demo-vorgeschichte.ps1
```

Das Skript braucht einige Sekunden und gibt die Kennzahlen aus (672
Heizvorgänge, Mittel der letzten 10 etwa 5,4 s). Dann im **Data Explorer**:

1. **Heizdauer je Durchlauf:** Query Builder, Bucket `demonstrator`,
   Measurement `heizvorgang`, Field `heizdauer_s`, Zeitraum **Past 30d**,
   Graph. Man sieht die Vorgeschichte, **ganz rechts den Punkt von Lauf 1**
   (`quelle=sps`), außerdem den Ausreißer in der ersten Woche.
2. **Signalverlauf:** Die Weboberfläche zeigt auch Verläufe. Script Editor,
   Darstellung **Graph**:

   ```text
   from(bucket: "demonstrator")
     |> range(start: -1d)
     |> filter(fn: (r) => r._measurement == "heizung" and r._field == "temperatur" and r.quelle == "simuliert")
   ```

   Gestern liegen etwa 13 Heizvorgänge, jeder ein Anstieg von etwa 25 auf
   35 °C. Mit der Maus einen Ausschnitt aufziehen, um einen einzelnen Lauf zu
   vergrößern. Für **Lauf 1** dasselbe mit `code/demo-temperatur.flux`
   (Table) oder im Graph mit `quelle == "sps"`.

::: hinweis
**Hinweisen auf:** Zeitreihen sind **Messwerte über die Zeit**. Die
Weboberfläche stellt sie ohne weitere Werkzeuge dar. `quelle=simuliert`
(Skript) gegen `quelle=sps` (live).
:::


## Live-Coding: neuer Messwert `gewicht_g` [ca. 8 Min.]{.zeit}

Vorab auf der Seite den **Weg der Daten** erklären (SPS-Struktur →
Database Server → Line Protocol → InfluxDB). Dann in XAE **zwei Stellen**:

1. `DUTs/ST_Heizvorgang`: unter `fStarttemperatur` ergänzen

   ```iecst
   {attribute 'FieldName' := 'gewicht_g'}
   fGewicht : LREAL;   // g, neuer Messwert
   ```

2. `POUs/FB_InfluxDB`: unter der Zeile mit `fStarttemperatur` ergänzen

   ```iecst
   aVorgang[1].fGewicht := stDurchlauf.fGewicht;
   ```

3. **Build**, **Activate Configuration**, Login, Start (Strukturänderung:
   **kein Online Change** verwenden, sondern vollständig laden; das hast du
   vorher bei der Probe bestätigt).

::: warnung
**Nach der Vorführung nichts speichern bzw. am Ende `git restore .` im
Projektordner** (siehe „Nach dem Termin"), damit der Ausgangsstand erhalten
bleibt.
:::

## Live-Lauf 2: `gewicht_g` erscheint [ca. 5 Min.]{.zeit}

- [ ] Durchlauf fahren (Poti R20 weiter auf „neu"; **gesunde Läufe
      mitzählen**, siehe Regel oben).
- [ ] Data Explorer: Feldliste aktualisieren, **`gewicht_g` taucht auf**.
      `code/demo-kennwerte.flux` (Table): Die Zeile des neuen Laufs hat ein Gewicht, die
      **älteren Zeilen (z. B. Lauf 1) haben keinen Wert**.
- [ ] Hinweisen auf: **Die SPS hat die Hoheit**, was gespeichert wird. In
      InfluxDB wurde **nichts umkonfiguriert**. Fair bleiben: SQL Server geht
      mit `ALTER TABLE ... ADD`, nur bewusst und abgestimmt.

## Kehrseite: der Tippfehler [ca. 4 Min.]{.zeit}

1. **Load Data → Buckets → demonstrator → Add Data → Line Protocol → Enter
   Manually.** Genau **die eine Zeile** aus `code/demo-tippfehler.lp` einfügen
   (ohne Zeitstempel, Precision egal), *Write Data*:

   ```text
   heizvorgang,anlage=Testzelle,quelle=handeingabe heizdaur_s=4.2,starttemperatur=24.8
   ```

2. Die Studierenden **vorher** raten lassen: Was passiert? Dann zeigen:
   **keine Fehlermeldung**, im Data Explorer erscheint ein **neues Feld
   `heizdaur_s`**, in der Heizdauer-Kurve fehlt der Punkt.
3. Nachteile-Tabelle auf der Seite durchgehen (keine Schemaprüfung, alte
   Punkte ohne Wert, Datentyp liegt fest, keine Fremdschlüssel, kein
   Standard, Betrieb).

::: hinweis
**Keine Auswirkung auf den Alarm:** Der Punkt trägt `quelle=handeingabe` und
das Feld `heizdaur_s`. Dashboard und Alarmaufgabe filtern auf `heizdauer_s`.
Kein Aufräumen im Termin nötig.
:::

Kontrollfragen von Teil 2 (Line-Protocol-Zuordnung, Tippfehler, `gewicht_g`,
Nachteile) als Gruppe oder Hausaufgabe.

```{=latex}
\clearpage
```

# Teil 3: Condition Monitoring [ca. 35 Min.]{.zeit}

## Szenario und Heizkurven [ca. 8 Min.]{.zeit}

Frage in den Raum: **Wann soll der Alarm kommen?** Einzelschwelle niedrig
(Fehlalarm bei Ausreißer) gegen hoch (Warnung zu spät). Im Dashboard zeigt
der Graph „Heizdauer je Durchlauf" den **Ausreißer in der ersten Woche**.

**Data Explorer, Script Editor:** `code/demo-heizkurven.flux` einfügen,
Zeitraum **Past 1m**, Darstellung Graph, *Submit*. Die zwei Kurven
**gesund (etwa 4 s)** und **gealtert (etwa 6 s)** liegen übereinander.

::: warnung
**Skript sofort nach dem Einfügen ausführen**, die Kurven werden auf „vor
40 Sekunden" verschoben und wandern sonst aus dem Fenster „Past 1m". Die
Uhrzeit an der Achse ist bedeutungslos.
:::

## Die Auswertung in Flux [ca. 7 Min.]{.zeit}

Auf der Kurswebseite die Pipeline lesen (Diagramm, Flux-Code mit den sechs
Annotationen). Wichtig:

- **`tail` vor `movingAverage`:** Es zählt nur das Mittel der **aktuellen**
  letzten zehn Läufe (Aufklappbox auf der Seite).
- InfluxDB erkennt keinen Trend **von selbst**, es liefert die **Bausteine**.

## Dashboard und Alarmaufgabe [ca. 5 Min.]{.zeit}

- [ ] **Dashboards → Condition Monitoring** (Past 30d): vier Zellen zeigen:
      Heizdauer je Durchlauf, Trend (Mittel der letzten 10 mit
      **Warnschwelle 6 s**), Aktuell (**etwa 5,4**, unter der Schwelle),
      Alarmtabelle (**leer**).
- [ ] **Tasks → „Heizlampe überwachen":** zeigt den Flux-Code (dieselbe
      Abfrage, `every: 1m`) und die Laufhistorie. Aussage: „Weder SPS noch
      Skript noch Mensch stößt das an."

## Live-Läufe 3 und 4: die Lampe altert [ca. 8 Min.]{.zeit}

::: aufgabe
**Frage an die Studierenden vorher:** Nach dem ersten langen Lauf (etwa 8 s):
kommt der Alarm? Nach dem zweiten?
:::

- [ ] **Poti R20 auf die markierte Position „alt"** (Heizdauer etwa 8 s).
- [ ] **Lauf 3:** Dashboard beobachten (Aktualisierung 10 s): Aktuell
      **etwa 5,8 s**, **noch kein Alarm**.
- [ ] **Lauf 4:** Aktuell **etwa 6,2 s** und **über der roten Schwelle**.
      Innerhalb **einer Minute** erscheint in der Alarmtabelle **ein
      Eintrag** (Aufgabe läuft jede Minute). Wer nicht warten will, startet im
      Tasks-Menü die Aufgabe von Hand („Run Task").

::: hinweis
**Hinweisen auf:** Ein **einzelner** langer Lauf löst keinen Alarm aus, erst
die **Reihe**. Das Mittel liegt ab Lauf 4 über 6 s, eine Einzelschwelle von
8 s hätte **später** gewarnt.
:::

::: warnung
**Plan B, falls der Lauf am Rack nicht klappt** (Fehler,
Schreibfehler): Zwei Punkte von Hand einfügen (Load Data → Buckets →
Add Data → Line Protocol → Enter Manually), jeweils mit
`quelle=sps` und etwa 8 s Heizdauer:

```text
heizvorgang,anlage=Testzelle,quelle=sps heizdauer_s=8.0,starttemperatur=25.0
```

Zeitstempel (Sekunden Abstand) so, dass zwei verschiedene Punkte entstehen
(Zeile jeweils einzeln absenden, mit etwa 30 s Abstand).
:::

## Zurück an die Anlage: die Alarmlampe [ca. 4 Min.]{.zeit}

Die SPS fragt alle 5 s das Mittel aus InfluxDB ab (`FB_Trendwarnung`,
solange Schalter 5 an ist) und schaltet über 6 s die **Alarmlampe**.

- [ ] Nach Lauf 4 auf die **Alarmlampe** am Rack zeigen.
- [ ] Optional in XAE online `MAIN.fbTrend` zeigen: `sAbfrage`, `fMittel`
      (gleicher Wert wie „Aktuell" im Dashboard), `bAlarm`.
- [ ] Auf der Seite die Aufklappbox mit dem SPS-Code öffnen.

::: hinweis
**Hinweisen auf:** Das Präfix `IXDB2_FLUX#`, die Antwort wird
**spaltenweise** in die Struktur geschrieben (auch der Zeitstempel), und
die Schwelle steht jetzt an **zwei Stellen** (InfluxDB-Aufgabe und
`GVL_Param.fTrendSchwelle`).
:::

::: warnung
**Lampe bleibt aus?** `fbTrend.sMeldung` ansehen. Steht dort „Keine
Heizvorgaenge gefunden", ist der Bucket leer. Bei Verbindungsfehlern
Server-Adresse im Configurator prüfen.
:::

## Und in SQL Server? [ca. 8 Min.]{.zeit}

Kein Live-Teil. Die Seite zeigt: Die **Rechnung** (`AVG() OVER`, eine Zeile)
geht auch in SQL, **aufwendig ist das Drumherum**: Die SPS müsste die
Abfrage regelmäßig anstoßen, Alarm ablegen (Tabelle, `INSERT`), Verlauf
anzeigen (zusätzliches Werkzeug, z. B. HMI), alte Daten verdichten. Die
Logik liegt **verteilt**.

::: hinweis
**Hinweisen auf (Preis):** InfluxDB ist ein **weiteres System** mit eigener
Abfragesprache, Sicherung und Know-how. Bei **einer** Auswertung und
vorhandenem SQL Server ist SQL meist die einfachere Wahl.
:::

Offene Frage der Seite (Schwelle von 6 auf 5 s, wo ändern?) im Plenum
besprechen.

# Teil 4 und 5: Rechnung und Entscheidungshilfe [ca. 24 Min.]{.zeit}

**Teil 4 (keine Demo):** Die Rechnung **gemeinsam** ausrechnen lassen:
100 Sensoren mal 10 kHz sind 1 Million Werte je Sekunde, rund 86 Milliarden
am Tag, bei 25 Byte je Zeile rund 2 TB am Tag. **Gegenrechnung** (nur grobe
Schätzung, 3 Byte je Wert): rund 0,26 TB am Tag, etwa **achtmal weniger**.
Den größten Schritt bringt das **Verdichten** (Rohdaten 14 Tage, danach
Kennwerte je Minute).

::: hinweis
**Hinweisen auf:** Die 3 Byte sind eine **Annahme**, verrauschte Werte
komprimieren schlechter. InfluxDB **verdichtet nicht von selbst**, erst
Aufbewahrungsfrist und Aufgaben tun das. Auswege in SQL (Kennwerte schon in
der SPS bilden) gibt es, der Preis ist: Rohdaten sind weg.
:::

**Teil 5 (keine Demo):** Die fünf Auswahlfragen und die Checkliste
durchgehen. Klausurstil-Fragen (drei Single-Choice, eine Mehrfachauswahl,
**Kprim-Frage** zur Verpackungsanlage) als Übung für die Probeklausur.

::: hinweis
**Hinweisen auf:** „Wo SQL die richtige Wahl bleibt" (Beziehungen, die
konsistent bleiben müssen), **Polyglot Persistence** (mehrere Systeme
nebeneinander, Preis: Betrieb und Verknüpfung über Schlüssel und
Zeitstempel, kein `JOIN`).
:::

::: bs
**Übergang:** Damit ist der Stoff des Moduls durch. Es folgt die
**Probeklausur in ILIAS** über das ganze Modul, danach die Besprechung der
Musterlösung. Studierende sollen sich Stellen notieren, an denen sie
unsicher waren.
:::

# Nach dem Termin [Aufräumen]{.zeit}

- [ ] XAE schließen **ohne Speichern**, das Projekt bleibt auf
      `generalprobe` / `kurs-05-start-trend`:

```powershell
cd D:\CGT\Lehre\DUD\docs\02-theoriephase\termin-08-nosql-ausblick\TcProjekt_Termin08
git restore .
git switch generalprobe
git status -sb
```

- [ ] Token aus der Sitzung entfernen:

```powershell
Remove-Item Env:INFLUX_TOKEN
```
- [ ] Bucket für den nächsten Durchlauf wieder leeren mit `.\demo-leeren.ps1`
