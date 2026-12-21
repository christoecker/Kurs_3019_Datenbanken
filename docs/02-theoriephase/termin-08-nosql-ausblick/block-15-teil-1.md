---
typ: theoriephase-block
termin: 8
block_id: "15"
datum: "2026-12-22"
kurztitel: "NoSQL-Datenbanken – Teil 1"
thema: "Was ist eine NoSQL-Datenbank? Abgrenzung zu SQL, die Speicherformen im Überblick, Begriffe ACID, BASE, CAP"
lernziele:
  - "Ihr könnt erklären, was NoSQL bedeutet und warum es keinen NoSQL-Standard gibt."
  - "Ihr könnt SQL- und NoSQL-Datenbanken anhand von Datenmodell, Schema, Abfragesprache, Beziehungen und Konsistenz vergleichen."
  - "Ihr könnt die fünf Speicherformen einem typischen Anwendungsfall zuordnen."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-22
---

# Teil 1: Was ist eine NoSQL-Datenbank? (22.12.2026)

[← Zurück zur Übersicht](block-15.md){ .md-button }
[Weiter zu Teil 2 →](block-15-teil-2.md){ .md-button .md-button--primary }

## Grundlagen { .modus-uebung }

### Worum geht es?

Der Begriff „NoSQL“ klingt nach einer einzigen Technik. Tatsächlich
steckt dahinter eine ganze Reihe sehr unterschiedlicher Systeme. Hier
klären wir, was sie verbindet, was sie von der relationalen Welt
unterscheidet und welche Arten es gibt.

!!! abstract "Lernziele"
    - Ihr könnt erklären, was NoSQL bedeutet und warum es keinen
      NoSQL-Standard gibt.
    - Ihr könnt SQL- und NoSQL-Datenbanken anhand von Datenmodell,
      Schema, Abfragesprache, Beziehungen und Konsistenz vergleichen.
    - Ihr könnt die fünf Speicherformen einem typischen Anwendungsfall
      zuordnen.

---

### Ein Sammelbegriff, kein Standard <span class="zeitangabe">ca. 3 Min.</span> { data-toc-label="Ein Sammelbegriff, kein Standard" }

„NoSQL“ wird meist als *not only SQL* gelesen: Datenbanken, die **nicht
dem relationalen Modell** folgen. Das ist eine Abgrenzung, keine
Definition. Es gibt keinen NoSQL-Standard, so wie es mit SQL einen für
relationale Systeme gibt. Jedes System hat sein eigenes Datenmodell und
seine eigene Abfragesprache. Was ihr in InfluxDB lernt, hilft euch bei
MongoDB nur wenig.

Entstanden sind diese Systeme, weil einzelne Aufgaben die relationale
Welt an ihre Grenzen brachten: riesige Datenmengen, sehr schnelle
Schreibvorgänge, Daten ohne feste Struktur. Sie sind **Spezialwerkzeuge**
für solche Aufgaben, kein Ersatz für relationale Datenbanken.

### Der Vergleich im Überblick <span class="zeitangabe">ca. 4 Min.</span> { data-toc-label="Der Vergleich im Überblick" }

| | Relational (z. B. SQL Server) | NoSQL (je nach System) |
|---|---|---|
| **Datenmodell** | Tabellen mit Zeilen und Spalten | Es gibt nicht *das* NoSQL-Modell. Je nach System liegen die Daten als Schlüssel-Wert-Paare, als verschachtelte Dokumente, als Spaltenfamilien, als Graph aus Knoten und Kanten oder als Zeitreihe vor. |
| **Schema** | vorab festgelegt (`CREATE TABLE`), die Datenbank prüft jede Zeile beim Schreiben | oft flexibel oder gar nicht vorhanden. Die Datenbank nimmt auf, was kommt. Ob die Daten sinnvoll aufgebaut sind, muss die Anwendung sicherstellen. |
| **Abfragesprache** | SQL, genormt und in allen Systemen weitgehend gleich | Jedes System bringt seine eigene Sprache mit (Flux, MQL, Cypher, …). Wer das System wechselt, lernt die Abfragesprache neu. |
| **Beziehungen** | Fremdschlüssel und `JOIN`: Die Datenbank prüft Verweise und verknüpft Tabellen bei der Abfrage | meist keine Fremdschlüssel. Zusammengehörige Daten werden gemeinsam abgelegt, oder die Anwendung verknüpft sie selbst. |
| **Konsistenz** | ACID-Transaktionen: Eine Änderung gilt ganz oder gar nicht, und alle sehen denselben Stand | oft schwächere Garantien. Dafür lässt sich schneller schreiben und auf viele Rechner verteilen. Bei manchen Systemen ist das einstellbar. |
| **Skalierung** | vor allem durch einen größeren Rechner (mehr Speicher, schnellere Prozessoren) | oft von Anfang an darauf ausgelegt, die Daten auf viele Rechner zu verteilen und bei Bedarf weitere hinzuzufügen |
| **Stärke** | komplexe Abfragen quer durch die Daten, Integrität der Daten | sehr große Datenmengen, hohe Schreibgeschwindigkeit, wechselnde Datenstrukturen und Spezialaufgaben, für die das System gebaut wurde |

!!! warning "Vorsicht bei Verallgemeinerungen"
    „Oft“ und „je nach System“ stehen mit Absicht in der Tabelle.
    Manche NoSQL-Systeme bieten Transaktionen, manche relationale
    Systeme speichern JSON oder verteilen Daten auf mehrere Rechner. Die
    Grenzen sind nicht scharf.

### Die fünf Speicherformen <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Die fünf Speicherformen" }

Es gibt kein Datenbanksystem, das für jede Aufgabe das beste ist. Je
nachdem, welche Daten anfallen und wie man sie nutzen will, passt ein
anderes System. Die folgenden fünf Speicherformen haben sich dafür
herausgebildet, jede mit einem bekannten Vertreter und einem Beispiel
aus der Automatisierung:

| Speicherform | Grundidee | Bekanntes System | Beispiel aus der Automatisierung |
|---|---|---|---|
| **Key-Value** | zu einem Schlüssel gehört ein Wert | Redis | zuletzt gemeldeter Zustand je Maschine, abrufbar über die Maschinen-ID |
| **Dokument** | Daten als verschachtelte JSON-ähnliche Dokumente | MongoDB | Prüfprotokolle oder Rezepte, deren Aufbau je Produkt verschieden ist |
| **Spalten** | Zeilen mit sehr vielen Spalten, die je Zeile verschieden sein dürfen, verteilt auf viele Rechner | Cassandra | riesige Ereignisprotokolle vieler Anlagen |
| **Graph** | Knoten und Kanten, die Beziehungen sind selbst Daten | Neo4j | Anlagentopologie: Was hängt woran, wer ist von einem Ausfall betroffen? |
| **Zeitreihe** | Messwerte mit Zeitstempel, auf schnelles Schreiben und zeitliche Auswertung optimiert | InfluxDB | Sensor- und Prozessdaten |

Heute schauen wir uns die Zeitreihe genauer an, weil sie zu den
Prozessdaten des Demonstrators passt. Zum Vergleich zeigen wir vorab,
wie dieselben Daten in einer **Dokumentdatenbank** aussähen. Das ist
ein Gedankenspiel, **nicht** das, was wir später in InfluxDB sehen.

Ein *Dokument* ist hier **keine Datei**, sondern ein **einzelner
Eintrag** in der Datenbank, vergleichbar mit einer Zeile in einer
Tabelle. Er hat die Form eines JSON-Objekts. Viele Dokumente gleicher
Art bilden zusammen eine *Sammlung* (in MongoDB: *Collection*), so wie
viele Zeilen eine Tabelle bilden. In einer solchen Sammlung hätte ein
Durchlauf des Demonstrators **ein** Dokument, mit dem Temperaturverlauf
mittendrin. In Termin 7 waren das fünf Tabellen:

```json
--8<-- "02-theoriephase/termin-08-nosql-ausblick/code/beispiel-dokument.json"
```

JSON ist hier gut lesbar, weil Dokumentdatenbanken genau dieses Format
verwenden. InfluxDB speichert seine Daten anders. Ihr seht es in Teil 2:
ein Textformat mit einer Zeile je Messwert. Auch das ist ein Beispiel
dafür, dass „NoSQL“ keine einheitliche Technik ist.

Der Vorteil des Dokuments: Alles, was zusammengehört, steht beieinander,
ein `JOIN` entfällt. Der Preis: Ändert sich ein Wert, der in vielen
Dokumenten steckt, muss er überall einzeln geändert werden.

### Drei Begriffe, die ihr kennen sollt <span class="zeitangabe">ca. 3 Min.</span> { data-toc-label="Drei Begriffe, die ihr kennen sollt" }

Wenn es um die Wahl der Speicherform geht, fallen immer wieder drei
Begriffsgruppen. Sie sind für diesen Termin wichtig, weil sie erklären,
**was ihr für die Vorteile von NoSQL aufgebt** und was ihr dafür
bekommt. Ohne sie bleibt „NoSQL ist schneller“ eine bloße Behauptung.

**ACID**
: Garantien einer relationalen Transaktion: atomar, konsistent, isoliert, dauerhaft.

**BASE**
: Schwächere Garantien vieler NoSQL-Systeme: grundsätzlich verfügbar, weicher Zustand, irgendwann konsistent (*eventual consistency*).

**CAP-Theorem**
: Ein verteiltes System kann bei einem Netzwerkausfall nicht zugleich Konsistenz und Verfügbarkeit garantieren.

**Schema-on-write**
: Die Struktur wird vorab festgelegt, die Datenbank prüft jede Zeile beim Schreiben (relational).

**Schema-on-read**
: Die Datenbank speichert, was kommt, die Anwendung deutet die Daten erst beim Lesen.

Die ausführliche Erklärung:

**ACID und BASE** beschreiben, wie verlässlich eine Datenbank Änderungen
behandelt. Relationale Datenbanken arbeiten nach **ACID**, das kennt ihr
aus Termin 7: Eine Transaktion ist *atomar* (ganz oder gar nicht),
*konsistent* (die Regeln der Datenbank bleiben gewahrt), *isoliert*
(parallele Transaktionen stören sich nicht) und *dauerhaft*
(Gespeichertes geht nicht verloren). Viele NoSQL-Systeme arbeiten
stattdessen nach **BASE**: Sie sind *grundsätzlich verfügbar* (das System
antwortet fast immer), ihr *Zustand ist weich* (er kann sich ohne neue
Eingaben ändern, weil sich Kopien erst angleichen) und sie sind
*irgendwann konsistent* (*eventual consistency*: alle Kopien werden
gleich, aber nicht sofort). Der Tausch lautet: weniger Garantien, dafür
mehr Geschwindigkeit und die Möglichkeit, auf viele Rechner zu verteilen.

Warum das so ist, erklärt das **CAP-Theorem**. Verteilt eine Datenbank
ihre Daten auf mehrere Rechner, kann das Netzwerk dazwischen ausfallen.
Für diesen Fall kann das System nicht beides zugleich garantieren:
**Konsistenz** (alle sehen denselben Stand) und **Verfügbarkeit** (jede
Anfrage bekommt eine Antwort). Es muss sich für eines entscheiden.
Relationale Systeme auf einem einzelnen Rechner kennen diese Frage
nicht. Das CAP-Theorem begründet also, warum verteilte NoSQL-Systeme
schwächere Konsistenz in Kauf nehmen, und es zeigt, dass es bei
Datenbanken kein „alles zugleich“ gibt.

Das dritte Paar, **Schema-on-write** und **Schema-on-read**, betrifft den
Zeitpunkt, an dem die Struktur geprüft wird. Bei *Schema-on-write*
(relational) legt ihr die Struktur vorher fest, und die Datenbank prüft
jede Zeile beim Schreiben. Bei *Schema-on-read* speichert die Datenbank,
was kommt, und erst die Anwendung deutet die Daten beim Lesen. Das ist
flexibler, aber **fehleranfälliger**. Genau das erlebt ihr in Teil 2:
Ein neuer Messwert lässt sich ohne Umbau speichern, ein Tippfehler im
Namen aber auch.

---

### Kontrollfragen <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Kontrollfragen" }

<quiz>
Welche Speicherform passt am besten zu welchem Anwendungsfall?

1. Key-Value
2. Dokument
3. Graph
4. Zeitreihe

Ordne den Anwednungsfällen zu:

- [[2]] Prüfprotokolle, deren Aufbau je Produkt unterschiedlich ist.
- [[4]] Temperaturen von 200 Sensoren im Sekundentakt.
- [[1]] Zuletzt gemeldeter Zustand je Maschine, abgefragt über die Maschinen-ID.
- [[3]] Welche Baugruppen hängen an welchen Anlagen, wer ist von einem Ausfall betroffen?

---
Tipp: Fragt euch, was im Mittelpunkt steht: der Schlüssel, die Struktur, die Beziehung oder die Zeit.
</quiz>

<quiz>
Welche Aussage über „NoSQL“ stimmt?

- [ ] NoSQL bedeutet, dass keine Abfragesprache zur Verfügung steht.
  > Nein: Jedes System hat eine Abfragesprache, nur ist es meist nicht SQL.
- [x] NoSQL ist ein Sammelbegriff für Datenbanken, die nicht dem relationalen Modell folgen.
- [ ] NoSQL-Datenbanken sind grundsätzlich schneller als relationale.
  > Nein: Das hängt von der Aufgabe ab. Für manche sind sie viel schneller, für andere deutlich langsamer.
- [ ] Alle NoSQL-Datenbanken verwenden dieselbe Abfragesprache.
  > Nein: Es gibt keinen NoSQL-Standard. Flux, MQL und Cypher haben kaum etwas gemeinsam.
</quiz>

<quiz>
Was bedeutet „Eventual consistency“?

- [ ] Die Daten sind nie konsistent.
  > Nein: Sie sind nur nicht sofort überall gleich.
- [x] Alle Kopien der Daten gleichen sich mit der Zeit an, aber nicht sofort.
- [ ] Jede Änderung wird mit einer Transaktion abgesichert.
  > Nein: Das beschreibt ACID, nicht BASE.
- [ ] Die Datenbank prüft die Daten erst beim Lesen.
  > Nein: Das wäre Schema-on-read, ein anderes Thema.
</quiz>

**Offene Frage:** Ein Kollege sagt: „Wir nehmen für das neue Projekt
eine NoSQL-Datenbank, die ist moderner und schneller.“ Welche
Rückfragen stellt ihr?

??? note "Musterlösung anzeigen"
    Welche Aufgabe soll die Datenbank erfüllen? Wie viele Daten fallen
    an, wie schnell? Brauchen wir Beziehungen zwischen den Daten und
    Garantien wie Fremdschlüssel und Transaktionen? Wer pflegt das
    System, und kennt das Team die Abfragesprache? „Moderner“ und
    „schneller“ sind keine Gründe, solange die Aufgabe nicht feststeht.
    NoSQL ist für bestimmte Aufgaben gebaut und für andere die
    schlechtere Wahl.

---

[← Zurück zur Übersicht](block-15.md){ .md-button }
[Weiter zu Teil 2: InfluxDB in Aktion →](block-15-teil-2.md){ .md-button .md-button--primary }
