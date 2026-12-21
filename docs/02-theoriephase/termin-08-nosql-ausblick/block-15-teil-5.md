---
typ: theoriephase-block
termin: 8
block_id: "15"
datum: "2026-12-22"
kurztitel: "NoSQL-Datenbanken – Teil 5"
thema: "Entscheidungshilfe: Welche Speicherform passt zu welchem Anwendungsfall, Kontrollfragen im Klausurstil"
lernziele:
  - "Ihr könnt anhand von Auswahlkriterien für einen Anwendungsfall eine Speicherform wählen."
  - "Ihr könnt die Wahl begründen und dabei Gegenargumente nennen."
  - "Ihr könnt erklären, warum in einer Anlage mehrere Speicherformen nebeneinander sinnvoll sein können."
fallstudie: "Verschiedene Anlagenfälle (Auftragsdaten, Messreihen, Rezepte, Anlagentopologie)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-22
---

# Teil 5: Entscheidungshilfe und Kontrollfragen (22.12.2026)

[← Zurück zu Teil 4](block-15-teil-4.md){ .md-button }

## Vorführung { .modus-uebung }

### Worum geht es?

Zum Schluss sammeln wir, was wir gesehen haben, in einer
**Entscheidungshilfe**. Ihr könnt sie bei Anlagenfällen anwenden, auch
in der Klausur.

!!! abstract "Lernziele"
    - Ihr könnt anhand von Auswahlkriterien für einen Anwendungsfall
      eine Speicherform wählen.
    - Ihr könnt die Wahl begründen und dabei Gegenargumente nennen.
    - Ihr könnt erklären, warum in einer Anlage mehrere Speicherformen
      nebeneinander sinnvoll sein können.

---

### Die Auswahlkriterien <span class="zeitangabe">ca. 3 Min.</span> { data-toc-label="Die Auswahlkriterien" }

Stellt diese Fragen in dieser Reihenfolge:

1. **Wie sind die Daten aufgebaut?** Feste Struktur mit Beziehungen
   (Aufträge, Kunden, Stammdaten) oder Messwerte mit Zeitstempel oder
   Dokumente mit wechselndem Aufbau?
2. **Wie wichtig ist die Integrität?** Müssen Fremdschlüssel und
   Transaktionen garantieren, dass nichts verloren geht oder
   widersprüchlich wird?
3. **Wie viele Daten, wie schnell?** Wenige Zeilen oder Millionen pro
   Sekunde?
4. **Wie wird abgefragt?** Beliebige Fragen quer durch die Daten
   (SQL stark) oder immer dieselben Auswertungen über die Zeit?
5. **Was kann der Betrieb leisten?** Gibt es Know-how und Zeit für ein
   weiteres System? Gibt es SQL Server ohnehin?

### Die Checkliste <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Die Checkliste" }

| Anwendungsfall | Geeignete Speicherform | Warum |
|---|---|---|
| Aufträge, Kunden, Stammdaten, Rechnungen | **relational** | feste Struktur, Beziehungen, Integrität zählt |
| Rechte, Benutzer, Protokollierung wichtiger Vorgänge mit Nachweis | **relational** | Transaktionen und Prüfbarkeit |
| Durchlaufdaten einer Anlage in moderater Menge (wie Termin 7) | **relational** | passt, SQL Server ist da, wenig Aufwand |
| Messreihen in hoher Menge, Trendauswertung, Condition Monitoring | **Zeitreihe** | Aufnahmerate, Komprimierung, Auswertung über die Zeit |
| Rezepte, Prüfprotokolle, Konfigurationen mit wechselndem Aufbau | **Dokument** | flexible Struktur, alles zusammen in einem Stück |
| Zuletzt gemeldeter Zustand, Zwischenspeicher, Sitzungen | **Key-Value** | Zugriff nur über den Schlüssel, sehr schnell |
| Anlagentopologie, Abhängigkeiten, „Wer ist betroffen?“ | **Graph** | Beziehungen über viele Stufen sind der Kern |
| sehr große verteilte Ereignisprotokolle | **Spalten** | Verteilung auf viele Rechner, hoher Schreibdurchsatz |

!!! warning "Wo SQL die richtige Wahl bleibt"
    Sobald Daten **Beziehungen** haben, die **konsistent** bleiben
    müssen, ist die relationale Datenbank meist die richtige Wahl. Das
    gilt auch dann, wenn ihr schnell eine neue Spalte braucht: Der
    `ALTER TABLE` schützt euch, so wie er in Teil 2 den Tippfehler
    verhindert hätte. Wählt **NoSQL nicht, weil es neu ist**, sondern
    weil eine der Anforderungen es verlangt.

**In einer Anlage laufen oft mehrere Systeme nebeneinander:** Aufträge
und Stammdaten in SQL Server, Messreihen in einer Zeitreihendatenbank,
Rezepte vielleicht als Dokumente. Das nennt man *Polyglot Persistence*:
je Datenart die passende Speicherform. Der Preis ist, dass man mehrere
Systeme betreiben und die Daten über Schlüssel und Zeitstempel
zusammenführen muss.

---

### Kontrollfragen im Klausurstil <span class="zeitangabe">ca. 3 Min.</span> { data-toc-label="Kontrollfragen im Klausurstil" }

<quiz>
Ein Maschinenbauer verwaltet Kunden, Aufträge, Auftragspositionen und Rechnungen. Welche Speicherform ist die beste Wahl?

- [x] relational, wegen fester Struktur, Beziehungen und der Forderung nach Integrität
- [ ] Zeitreihe, weil Aufträge ein Datum haben
  > Nein: Das Datum macht Aufträge nicht zu Messreihen. Der Kern sind die Beziehungen.
- [ ] Key-Value, weil jeder Auftrag eine Nummer hat
  > Nein: Aufträge werden quer abgefragt (Kunde, Zeitraum, Produkt), nicht nur über die Nummer.
- [ ] Graph, weil Kunden mit Aufträgen verbunden sind
  > Nein: Die Beziehungen sind einfach und feststehend. Dafür brauchen wir keinen Graphen.
</quiz>

<quiz>
2 000 Sensoren einer Anlage liefern je 100 Werte pro Sekunde. Die Rohwerte sollen 30 Tage aufbewahrt und danach nur als Minutenkennwerte behalten werden. Welche Speicherform passt?

- [ ] relational, weil SQL Server schon vorhanden ist
  > Nein: 200 000 Werte pro Sekunde und die geforderte Verdichtung sind genau das, wofür SQL Server selbst gebaute Jobs bräuchte.
- [x] Zeitreihe, wegen hoher Aufnahmerate, Komprimierung und eingebauter Aufbewahrung und Verdichtung
- [ ] Dokument, weil jeder Sensor ein eigenes Dokument bekommt
  > Nein: Dokumente sind für wechselnden Aufbau gedacht, nicht für Messreihen.
- [ ] Key-Value, weil jeder Sensor einen Schlüssel hat
  > Nein: Es geht um den Verlauf über die Zeit, nicht um den letzten Wert.
</quiz>

<quiz>
Ein Hersteller führt für jedes Produkt Prüfprotokolle, deren Felder sich je Produktart stark unterscheiden und die selten mit anderen Daten verknüpft werden. Welche Speicherform passt?

- [ ] relational, mit einer Tabelle je Feld
  > Nein: Das würde bei jeder neuen Produktart Schemaänderungen erfordern.
- [x] Dokument, weil jedes Protokoll als ein Stück mit eigenem Aufbau abgelegt werden kann
- [ ] Zeitreihe
  > Nein: Es sind keine Messwerte über die Zeit, sondern strukturierte Protokolle.
- [ ] Graph
  > Nein: Die Verknüpfungen stehen nicht im Mittelpunkt.
</quiz>

<quiz>
Welche Aussagen zum Vergleich SQL gegen NoSQL treffen zu? (Mehrfachauswahl möglich)

- [x] NoSQL-Datenbanken sind für bestimmte Aufgaben gebaut und nicht grundsätzlich besser.
- [ ] Mit einer NoSQL-Datenbank entfällt die Pflege des Datenmodells.
  > Nein: Die Pflege verlagert sich in die Anwendung, und Fehler fallen später auf.
- [x] In einer Anlage können mehrere Speicherformen nebeneinander sinnvoll sein.
- [x] Fremdschlüssel und Transaktionen sind eine Stärke relationaler Datenbanken.
- [ ] Für jede Messreihe ist eine Zeitreihendatenbank unumgänglich.
  > Nein: Bei moderaten Datenmengen reicht eine relationale Datenbank.
</quiz>

**Aussagenfrage (wie in der Klausur):** Eine Verpackungsanlage erzeugt
Auftragsdaten (Kunden, Mengen, Termine), Schwingungsdaten der Antriebe
mit 10 kHz und Rezepte, deren Aufbau je Produkt anders ist. Die Daten
sollen jeweils in der passenden Speicherform liegen. Beurteilt jede der
vier Aussagen mit *richtig* oder *falsch*:

<quiz>
**Aussage 1:** Die Auftragsdaten gehören in eine relationale Datenbank, weil sie feste Beziehungen haben und Integrität wichtig ist.

- [x] richtig
- [ ] falsch
  > Nein: Kunden, Aufträge und Positionen hängen über Fremdschlüssel zusammen, und diese Verweise sollen konsistent bleiben.
</quiz>

<quiz>
**Aussage 2:** Die Schwingungsdaten mit 10 kHz sind ein typischer Fall für eine Zeitreihendatenbank, weil Aufnahmerate, Datenmenge und Verdichtung zusammenkommen.

- [x] richtig
- [ ] falsch
  > Nein: Genau diese drei Punkte machen die Zeitreihendatenbank hier sinnvoll.
</quiz>

<quiz>
**Aussage 3:** Die Rezepte lassen sich in einer Dokumentdatenbank ablegen, ohne dass bei jeder neuen Produktart das Schema geändert werden muss.

- [x] richtig
- [ ] falsch
  > Nein: Jedes Rezept ist ein Dokument mit eigenem Aufbau, das ist die Stärke dieser Speicherform.
</quiz>

<quiz>
**Aussage 4:** Werden alle drei Speicherformen eingesetzt, lassen sich Auftragsdaten und Schwingungsdaten bequem mit einem `JOIN` verknüpfen.

- [ ] richtig
  > Nein: Ein `JOIN` gibt es nur innerhalb eines relationalen Systems. Über Systemgrenzen hinweg muss die Anwendung selbst verknüpfen, etwa über Schlüssel und Zeitstempel.
- [x] falsch
</quiz>

---

### Wie es weitergeht

Damit ist der Stoff des Moduls durch. Im zweiten Teil des Termins
bearbeitet ihr eine **Probeklausur in ILIAS** über das ganze Modul.
Anschließend besprechen wir die Musterlösung. Notiert euch beim
Bearbeiten, wo ihr unsicher wart.

---

[← Zurück zu Teil 4](block-15-teil-4.md){ .md-button }
[Zurück zur Übersicht](block-15.md){ .md-button .md-button--primary }
