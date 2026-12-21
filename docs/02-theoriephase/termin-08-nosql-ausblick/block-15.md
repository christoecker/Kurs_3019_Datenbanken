---
typ: theoriephase-block
termin: 8
block_id: "15"
datum: "2026-12-22"
kurztitel: "NoSQL-Datenbanken"
thema: "NoSQL-Datenbanken: Grenzen relationaler Datenbanken, Speicherformen im Überblick, InfluxDB am Demonstrator, begründete Wahl der Speicherform"
lernziele:
  - "Ihr könnt erklären, was eine NoSQL-Datenbank ist und worin sie sich von einer relationalen Datenbank unterscheidet."
  - "Ihr könnt an einem Beispiel zeigen, was eine Zeitreihendatenbank mitbringt, das ihr sonst selbst bauen müsstet."
  - "Ihr könnt Nachteile und Grenzen von NoSQL-Datenbanken benennen."
  - "Ihr könnt für einen Anwendungsfall eine Speicherform wählen und die Wahl begründen."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-22
---

# NoSQL-Datenbanken (22.12.2026)

[Weiter zu Teil 1 →](block-15-teil-1.md){ .md-button .md-button--primary }

## Vorführung { .modus-uebung }

### Worum geht es?

Bisher habt ihr eure Daten immer in einer relationalen Datenbank
gespeichert, und für vieles ist das auch die richtige Wahl. Heute geht
es um die Frage, **wann eine andere Speicherform besser passt**. Dazu
schauen wir uns an einem Beispiel eine Zeitreihendatenbank an:
InfluxDB, gefüttert vom Demonstrator aus Termin 7.

NoSQL ist dabei **nicht die bessere Datenbank**. Sie ist für andere
Aufgaben gebaut, und sie hat Nachteile, die wir offen benennen. Am Ende
steht eine Entscheidungshilfe, die ihr auch in der Klausur anwenden
könnt.

!!! abstract "Lernziele"
    - Ihr könnt erklären, was eine NoSQL-Datenbank ist und worin sie
      sich von einer relationalen Datenbank unterscheidet.
    - Ihr könnt an einem Beispiel zeigen, was eine Zeitreihendatenbank
      mitbringt, das ihr sonst selbst bauen müsstet.
    - Ihr könnt Nachteile und Grenzen von NoSQL-Datenbanken benennen.
    - Ihr könnt für einen Anwendungsfall eine Speicherform wählen und
      die Wahl begründen.

---

### Der Ablauf <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Der Ablauf" }

| Teil | Thema |
|---|---|
| [Teil 1](block-15-teil-1.md) | Was ist eine NoSQL-Datenbank? |
| [Teil 2](block-15-teil-2.md) | InfluxDB in Aktion |
| [Teil 3](block-15-teil-3.md) | Auswertung in der Datenbank: Condition Monitoring |
| [Teil 4](block-15-teil-4.md) | Wann eine Zeitreihendatenbank unumgänglich wird |
| [Teil 5](block-15-teil-5.md) | Entscheidungshilfe und Kontrollfragen |

### Der Demonstrator, kurz erinnert

Der Demonstrator aus Termin 7 wiegt ein Teil, fördert es zur
Heizstation und erwärmt es. Die SPS hat dabei bisher alles in eine
SQL-Server-Datenbank geschrieben: eine Zeile je Durchlauf in
`DURCHLAUF`, dazu die Zeilen in `WIEGUNG`, `TRANSPORT`, `HEIZVORGANG`
und, viele Male je Durchlauf, in `TEMPERATURWERT`. Die Verbindung
stellte der TwinCAT Database Server her.

Heute bleibt der Prozess derselbe. Geändert hat sich nur das Ziel: Die
SPS schreibt in eine zweite Datenbank, die anders gebaut ist. Wie sie
das macht, ist **nicht** das Thema, und wir zeigen davon nur ganz
kleine Ausschnitte. Wichtig ist, was die Datenbank danach für uns
leistet.

Aus Termin 7 kennt ihr den Aufbau: Die SPS spricht über ADS mit dem
TwinCAT Database Server, und der reicht die Aufträge an die Datenbank
weiter. Heute tauschen wir genau diese Datenbank aus:

```mermaid
%%{init: {"block": {"padding": 14}, "themeVariables": {"fontSize": "18px"}}}%%
block-beta
  columns 1
  block:ipc
    columns 3
    ipcTitel["IPC<span style='visibility:hidden'>xxxxxxxxxxxxxxxxx</span>"] space space
    sps["SPS"] dbs["TwinCAT Database Server"] influx["InfluxDB"]
  end
  space
  block:dev
    columns 3
    tc["TwinCAT 3"] cfg["TF6420 Configurator"] web["InfluxDB-Weboberfläche"]
    devTitel["Entwicklungsrechner<span style='visibility:hidden'>xxxxx</span>"] space space
  end
  sps<-- "ADS" <-->dbs
  dbs<-- "HTTP" <-->influx
  tc-.-sps
  cfg-.-dbs
  web-.-influx
  style ipcTitel fill:transparent,stroke:none
  style devTitel fill:transparent,stroke:none
  style ipc fill:white,stroke:#555,stroke-width:2px,stroke-dasharray:6 4
  style dev fill:white,stroke:#555,stroke-width:2px,stroke-dasharray:6 4
```

Statt SQL Server steht jetzt InfluxDB am Ende der Kette, und statt SSMS
nutzen wir die Weboberfläche von InfluxDB. Was das für die Daten
bedeutet, schauen wir uns in den nächsten Teilen an.

---

[Weiter zu Teil 1: Was ist eine NoSQL-Datenbank? →](block-15-teil-1.md){ .md-button .md-button--primary }
