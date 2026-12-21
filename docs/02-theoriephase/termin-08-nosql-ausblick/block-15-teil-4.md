---
typ: theoriephase-block
termin: 8
block_id: "15"
datum: "2026-12-22"
kurztitel: "NoSQL-Datenbanken – Teil 4"
thema: "Wann eine Zeitreihendatenbank unumgänglich wird: Aufnahmerate, Platzbedarf, Verdichtung und Aufbewahrung"
lernziele:
  - "Ihr könnt Datenmenge und Platzbedarf einer Messdatenerfassung grob abschätzen."
  - "Ihr könnt begründen, ab wann eine relationale Datenbank für Messreihen an ihre Grenzen kommt."
  - "Ihr könnt erklären, warum Rohdaten verdichtet und nach einer Frist gelöscht werden."
fallstudie: "Schwingungsüberwachung (Rechenbeispiel)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-22
---

# Teil 4: Wann es ohne Zeitreihendatenbank nicht mehr geht (22.12.2026)

[← Zurück zu Teil 3](block-15-teil-3.md){ .md-button }
[Weiter zu Teil 5 →](block-15-teil-5.md){ .md-button .md-button--primary }

## Vorführung { .modus-uebung }

### Worum geht es?

Beim Demonstrator hätte SQL Server die Aufgabe genauso gut gelöst.
Gibt es Fälle, in denen das nicht mehr geht? Ja, und sie lassen sich
**vorher ausrechnen**. Hier rechnen wir ein Beispiel durch.

!!! abstract "Lernziele"
    - Ihr könnt Datenmenge und Platzbedarf einer Messdatenerfassung
      grob abschätzen.
    - Ihr könnt begründen, ab wann eine relationale Datenbank für
      Messreihen an ihre Grenzen kommt.
    - Ihr könnt erklären, warum Rohdaten verdichtet und nach einer Frist
      gelöscht werden.

---

### Das Szenario <span class="zeitangabe">ca. 2 Min.</span> { data-toc-label="Das Szenario" }

In einer Fertigung sollen **100 Beschleunigungssensoren** den Zustand
von Lagern und Antrieben überwachen. Schwingungen erkennt man nur, wenn
man schnell misst: Jeder Sensor liefert **10 000 Werte pro Sekunde**
(10 kHz). Die Anlage läuft rund um die Uhr, und die Daten sollen für
spätere Analysen aufbewahrt werden.

### Die Rechnung <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Die Rechnung" }

| Größe | Rechnung | Ergebnis |
|---|---|---|
| Werte pro Sekunde | 100 Sensoren × 10 000 | 1 000 000 |
| Werte pro Tag | 1 000 000 × 86 400 s | rund **86 Milliarden** |
| Werte pro Jahr | 86 Mrd. × 365 | rund **31 Billionen** |
| Platz je Zeile in SQL (grob) | Zeitstempel 8 B + Sensor 2 B + Wert 8 B + Verwaltung | etwa 25 Byte |
| Platz pro Tag | 86 Mrd. × 25 B | rund **2 Terabyte** |
| Platz pro Jahr | 2 TB × 365 | rund **800 Terabyte** |

Zum Vergleich der Demonstrator: eine Temperatur alle 100 ms, das sind
rund 860 000 Werte am Tag, also **100 000-mal weniger**. Auch 500
Sensoren mit einem Wert pro Sekunde ergeben nur etwa 43 Millionen am
Tag. Das schafft SQL Server mit etwas Pflege.

### Was an dieser Menge kippt <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Was an dieser Menge kippt" }

Drei Dinge zusammen machen den Unterschied:

1. **Die Aufnahmerate.** Eine Million Zeilen pro Sekunde einzutragen,
   überfordert eine relationale Datenbank mit Indizes und
   Transaktionsprotokoll schnell. Zeitreihendatenbanken sind auf das
   fortlaufende Anhängen gebaut und schreiben die Daten gebündelt.
2. **Der Platzbedarf.** Zeitreihendatenbanken legen Zeitstempel und
   Werte **komprimiert** ab. Benachbarte Messwerte ähneln sich, und die
   Zeitstempel haben gleiche Abstände. Sie brauchen dadurch oft nur
   einen Bruchteil des Platzes einer Tabelle.
3. **Verdichten und Löschen.** Niemand braucht die Rohwerte von vor
   einem Jahr. Üblich ist: Rohdaten zwei Wochen aufbewahren, danach nur
   noch Kennwerte je Minute (Mittelwert, Maximum, Effektivwert). In
   einer Zeitreihendatenbank sind **Aufbewahrungsfrist** und
   **Verdichtung** eingebaut. In SQL Server baut ihr dafür selbst
   Jobs und Zusammenfassungstabellen.

**Die Gegenrechnung.** Wie viel Platz bräuchte dieselbe Datenmenge in
InfluxDB? Eine grobe Schätzung, mit einer Annahme, die ihr kennen
müsst: Bei regelmäßig gemessenen Werten braucht InfluxDB nach der
Kompression oft nur **2 bis 4 Byte je Wert**. Wir rechnen mit 3 Byte.
Verrauschte Messwerte lassen sich schlechter komprimieren, dann wäre es
mehr.

| Größe | SQL-Tabelle (grob) | InfluxDB (grob) |
|---|---|---|
| Platz je Wert | 25 Byte | 3 Byte |
| Platz pro Tag (86 Mrd. Werte) | rund 2 TB | rund **0,26 TB** (260 GB) |
| Platz pro Jahr, alle Rohdaten | rund 800 TB | rund **95 TB** |
| Platz, wenn Rohdaten nur 14 Tage bleiben | – | rund **3,6 TB** |

Die Kompression allein macht den Platzbedarf also **rund achtmal
kleiner**. 95 Terabyte im Jahr sind aber immer noch viel. Den eigentlich
großen Schritt bringt erst das **Verdichten**: Behält man die Rohwerte
nur 14 Tage und speichert danach nur noch drei Kennwerte je Sensor und
Minute (Mittelwert, Maximum, Effektivwert), kommen pro Jahr etwa
100 × 1 440 × 3 × 365 ≈ 160 Millionen Kennwerte dazu. Das sind unter
1 Gigabyte. Der Bedarf bleibt dann bei knapp **4 Terabyte** und wächst
kaum noch, statt jedes Jahr um 800 Terabyte.

Wichtig ist die Reihenfolge: InfluxDB speichert die Rohdaten zunächst
**vollständig** (nur komprimiert). Verdichtet und gelöscht wird nicht
von selbst, sondern erst durch die **Aufbewahrungsfrist** und die
**Aufgaben**, die ihr einrichtet.

!!! note "Ehrlich bleiben: Es gibt Auswege in SQL"
    Man kann auch in SQL Server vorverarbeiten: Die SPS oder ein Gateway
    bildet die Kennwerte und speichert nur diese, vielleicht alle
    Sekunden. Dann reichen einfache Tabellen. Der Preis ist, dass die
    Rohdaten **verloren sind**, wenn später jemand eine andere Frage
    stellt. Eine Zeitreihendatenbank macht es leichter, die Rohdaten
    eine Weile zu behalten und später zu verdichten.

**Merksatz:** Zeitreihendatenbanken werden **unumgänglich**, wenn hohe
Aufnahmerate, große Menge und Verdichtung zusammenkommen. Fehlt davon
etwas, reicht meist eine relationale Datenbank.

---

### Kontrollfragen <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Kontrollfragen" }

<quiz>
Warum speichert eine Zeitreihendatenbank dieselben Messwerte oft in viel weniger Platz als eine relationale Tabelle?

- [ ] Sie speichert nur jeden zweiten Wert.
  > Nein: Es gehen keine Werte verloren.
- [ ] Sie verzichtet auf Datentypen.
  > Nein: Felder haben einen festen Datentyp.
- [ ] Sie speichert die Daten nur im Arbeitsspeicher.
  > Nein: Die Daten liegen dauerhaft auf der Festplatte.
- [x] Sie legt Zeitstempel und Werte komprimiert ab, weil sich benachbarte Werte und Zeitabstände ähneln.
</quiz>

<quiz>
Bei welchem Szenario reicht SQL Server wahrscheinlich völlig aus? (Mehrfachauswahl möglich)

- [x] 500 Sensoren, je ein Wert pro Sekunde, Aufbewahrung ein Jahr.
- [ ] 100 Sensoren mit je 10 kHz, alle Rohdaten ein Jahr lang.
  > Nein: Das sind etwa 800 Terabyte pro Jahr.
- [x] Der Demonstrator mit einer Temperatur alle 100 ms.
- [ ] 2 000 Sensoren mit je 1 kHz, Rohdaten sollen dauerhaft bleiben.
  > Nein: Das sind etwa 170 Milliarden Werte am Tag, noch mehr als im Beispiel.
</quiz>

---

[← Zurück zu Teil 3](block-15-teil-3.md){ .md-button }
[Weiter zu Teil 5: Entscheidungshilfe →](block-15-teil-5.md){ .md-button .md-button--primary }
