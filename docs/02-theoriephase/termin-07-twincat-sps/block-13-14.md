---
typ: theoriephase-block
termin: 7
block_id: "13-14"
datum: "2026-12-15"
kurztitel: "SPS trifft Datenbank"
thema: "SPS-Datenbank-Kopplung an einem Demonstrator: Verbindung, Lesen, Schreiben, Transaktion, Prozedur und minimale Rechte, Verriegelung, Prozessparameter aus der Datenbank (TwinCAT 3, TF6420, SQL Server)"
lernziele:
  - "Ihr könnt aus einem betrieblichen Bedarf Anforderungen an die Datenhaltung einer Anlage ableiten."
  - "Ihr könnt erklären, wie eine SPS über den TwinCAT Database Server eine Verbindung zu einer Datenbank aufbaut und warum dafür eine Schrittkette nötig ist."
  - "Ihr könnt erklären, wie die SPS Daten per SQL liest und wie das Ergebnis in eine passende Struktur gelangt."
  - "Ihr könnt erklären, wie die SPS die Daten eines Durchlaufs in mehrere Tabellen schreibt, und begründen, warum dafür eine Transaktion nötig ist."
  - "Ihr könnt begründen, warum eine Anlage besser über eine Prozedur und mit minimalen Rechten schreibt als mit eigenen INSERT-Anweisungen."
  - "Ihr könnt beurteilen, wie stark eine Anlage von ihrer Datenbank abhängen soll, und erklären, wie Daten aus der Datenbank den Ablauf auf der SPS steuern."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-15
---

# SPS trifft Datenbank (15.12.2026)

## Projekt { .modus-miniprojekt }

### Worum geht es?

Heute koppelt ihr eine SPS mit einer Datenbank. Am Rack läuft ein kleiner
Prozess: Ein Werkstück wird gewogen, zum „Ofen“ gefördert, erwärmt und
wieder abtransportiert. Dabei fallen Messdaten an, die bisher nach jedem
Durchlauf verloren gehen. Schritt für Schritt erweitert ihr das Projekt,
bis die SPS jeden Durchlauf vollständig in SQL Server speichert und ihre
Einstellungen aus der Datenbank holt.

Ziel ist nicht, das Projekt selbst zu programmieren. Den Code findet ihr
fertig auf diesen Seiten. Ihr fügt ihn ein, testet ihn am Rack und prüft
in SSMS, was in der Datenbank ankommt. Die eigentliche Arbeit ist, zu
verstehen, **was** der Code tut und **warum** er so gebaut ist. Dafür
gibt es zu jedem Schritt eine kleine Aufgabe.

!!! abstract "Lernziele"
    - Ihr könnt aus einem betrieblichen Bedarf Anforderungen an die
      Datenhaltung einer Anlage ableiten.
    - Ihr könnt erklären, wie eine SPS über den TwinCAT Database Server
      eine Verbindung zu einer Datenbank aufbaut und warum dafür eine
      Schrittkette nötig ist.
    - Ihr könnt erklären, wie die SPS Daten per SQL liest und wie das
      Ergebnis in eine passende Struktur gelangt.
    - Ihr könnt erklären, wie die SPS die Daten eines Durchlaufs in
      mehrere Tabellen schreibt, und begründen, warum dafür eine
      Transaktion nötig ist.
    - Ihr könnt begründen, warum eine Anlage besser über eine Prozedur
      und mit minimalen Rechten schreibt als mit eigenen
      INSERT-Anweisungen.
    - Ihr könnt beurteilen, wie stark eine Anlage von ihrer Datenbank
      abhängen soll, und erklären, wie Daten aus der Datenbank den Ablauf
      auf der SPS steuern.

---

### Die Ausgangslage <span class="zeitangabe">ca. 3 Min.</span> { data-toc-label="Die Ausgangslage" }

Die Anlage am Rack steht stellvertretend für eine Fertigungszelle der
fiktiven Firma *Hellwig Thermoform*: Werkstücke werden gewogen,
vorgewärmt und an die nächste Station weitergegeben. Die Zelle läuft
zuverlässig, aber sie vergisst alles. Was ein Durchlauf gemessen hat,
steht nach dem Durchlauf nirgends mehr.

Die Produktionsleitung will das ändern und nennt zwei Gründe:

1. **Nachweise und Erkenntnisse.** Ein Kunde reklamiert ein Teil: Wann
   wurde es gefertigt, wie schwer war es, wie lange wurde es erwärmt?
   Ohne gespeicherte Daten gibt es keine Antwort. Dazu kommen
   Berichtspflichten, etwa wie viele Teile mit welchem Fehler
   abgebrochen sind. Und mit genug Daten lässt sich die Fertigung
   verbessern: Wo geht Zeit verloren, wie verändert sich die Heizdauer
   über die Wochen?
2. **Flexibilität.** Die Einstellungen der Zelle (Zieltemperatur,
   Zeitgrenzen, Abtastzeit) stehen heute fest im SPS-Programm. Jede
   Änderung braucht jemanden, der das Programm ändert und neu lädt.
   Künftig sollen die Einstellungen als Parametersätze in der Datenbank
   liegen und an der Anlage ausgewählt werden.

---

### Der Demo-Prozess <span class="zeitangabe">ca. 12 Min.</span> { data-toc-label="Der Demo-Prozess" }

Bevor es um die Datenbank geht, bringt ihr den Prozess auf eurem Rack
zum Laufen. Den Code lest ihr dabei noch **nicht** durch. Es geht nur
darum, dass das Projekt übersetzt, auf das Rack geladen und gestartet
werden kann und dass ihr den Ablauf einmal gesehen habt.

Dafür nutzt ihr das TwinCAT-Projekt, das ihr in der
[Vorbereitung](index.md) angelegt habt. Es enthält schon den kompletten
Code. Es fehlt nur die Verbindung zu den Klemmen eures Racks.

!!! warning "Projekt noch nicht angelegt?"
    Dann holt das jetzt nach, wie in der [Vorbereitung](index.md)
    beschrieben, Schritt 4. Wichtig: in der **32-Bit-Version** von
    TwinCAT, die 64-Bit-Version unterstützt Build 4022 nicht.

**1. Mit dem Rack verbinden.** Öffnet das Projekt, verbindet euren
Laptop per Ethernet mit dem Rack und wählt in der Symbolleiste den IPC
als Zielsystem, wie ihr es aus dem Modul „Industrielle
Steuerungstechnik“ kennt.

**2. Klemmen scannen.** Schaltet in den Konfigurationsmodus. Rechtsklick
auf **E/A → Geräte** → **Scannen**. Übernehmt das gefundene
EtherCAT-Gerät und bestätigt die Frage nach der Suche nach Boxen
(Klemmen) mit **Ja**. Free Run braucht ihr nicht.

**3. Variablen verknüpfen.** Im Projektmappen-Explorer findet ihr unter
**SPS → Prozesssteuerung → Prozesssteuerung Instance** die Ordner
**PlcTask Inputs** und **PlcTask Outputs**. Doppelklick auf eine
Variable, dann die Schaltfläche für die Verknüpfung (*Linked to …*) und das Signal aus der Tabelle
wählen. Die Klemmennummern entsprechen dem Scan eines Demo-Racks. Falls
eure Nummerierung abweicht, richtet euch nach dem Klemmentyp.

| Variable | Bedeutung | Klemme | Signal |
|---|---|---|---|
| `GVL.bS10` | Taster 1 | Klemme 2 (EL1859) | Channel 1 → Input |
| `GVL.bS11` | Taster 2 | Klemme 2 (EL1859) | Channel 2 → Input |
| `GVL.bS12` | Taster 3 | Klemme 2 (EL1859) | Channel 3 → Input |
| `GVL.bS13` | Taster 4 | Klemme 2 (EL1859) | Channel 4 → Input |
| `GVL.bS14` | Schalter 5 (Datenbank) | Klemme 2 (EL1859) | Channel 5 → Input |
| `GVL.bLED10` | LED 1 | Klemme 2 (EL1859) | Channel 9 → Output |
| `GVL.bLED11` | LED 2 | Klemme 2 (EL1859) | Channel 10 → Output |
| `GVL.bLED12` | LED 3 | Klemme 2 (EL1859) | Channel 11 → Output |
| `GVL.bLED13` | LED 4 | Klemme 2 (EL1859) | Channel 12 → Output |
| `GVL.bLED14` | LED 5 (Datenbank) | Klemme 2 (EL1859) | Channel 13 → Output |
| `GVL.nPotiR10` | Poti R10 (Bandgeschwindigkeit) | Klemme 4 (EL3255) | AI Standard Channel 1 → Value |
| `GVL.nWeight` | Gewicht (Rohwert) | Klemme 7 (EL3356) | RMB Value (INT32) → Value |
| `GVL.bSteadyState` | Gewicht stabil | Klemme 7 (EL3356) | RMB Status → Status → Steady state |
| `GVL.bTara` | Waage tarieren | Klemme 7 (EL3356) | RMB Control → Ctrl → Tara |
| `GVL.nHeatingPower` | Heizleistung der Lampe | Klemme 9 (EL2502) | PWM Outputs Channel 1 → PWM output |
| `GVL.bB20` | Sensor B20 (Bandanfang) | Klemme 10 (EL1804) | Channel 1 → Input |
| `GVL.bB21` | Sensor B21 (zwischen Bandanfang und Ofen) | Klemme 10 (EL1804) | Channel 2 → Input |
| `GVL.bB22` | Sensor B22 (Ofen) | Klemme 10 (EL1804) | Channel 3 → Input |
| `GVL.bB23` | Sensor B23 (Bandende) | Klemme 10 (EL1804) | Channel 4 → Input |
| `GVL.nTemperature` | Temperatur | Klemme 12 (EL3204) | RTD Inputs Channel 1 → Value |
| `GVL.bStepperEnable` | Schrittmotor ein | Klemme 18 (EL7037) | STM Control → Control → Enable |
| `GVL.nStepperVelocity` | Geschwindigkeit des Bands | Klemme 18 (EL7037) | STM Velocity → Velocity |

**4. Starten.** Konfiguration aktivieren, einloggen, SPS starten.

**5. Ausprobieren.** Fahrt einen vollständigen Durchlauf und einen mit
Fehler. Die beiden Tabellen unten zeigen, wie es geht.

| Schritt | Was ihr tut | Was die Anlage tut | Anzeige |
|---|---|---|---|
| Start | Taster 1 drücken | Waage wird tariert | Lauflicht, dann LED 1 blinkt langsam |
| 1 Wiegen | Werkstück auf die Waage legen, nach dem Messen wieder abnehmen | Gewicht wird gemessen, sobald es stabil ist | LED 1 blinkt schnell, dann leuchtet sie |
| 2 Zufuhr | Werkstück an den Bandanfang (B20) legen | Band fördert es zum Ofen (B22), Bandgeschwindigkeit über Poti R10 einstellen | LED 2 |
| 3 Heizen | Taster 3 drücken | Lampe heizt, bis die Zieltemperatur erreicht ist (kann über Poti R20 beschleunigt werden) | LED 3 |
| 4 Abtransport | Taster 4 drücken, am Ende das Werkstück abnehmen | Band fördert es zum Ende (B23) | LED 4 |

Schalter 5 und LED 5 sind für die Datenbankverbindung reserviert. Sie
haben im Start-Stand noch keine Funktion.

**Fehler provozieren.** Für die Tests braucht ihr auch abgebrochene
Durchläufe. Jeder Schritt hat eine Zeitgrenze. Wird sie überschritten,
bricht der Durchlauf mit einem Fehlercode ab und alle LEDs blinken
schnell:

| Code | Fehler | So provoziert ihr ihn |
|---|---|---|
| F01 | Wiegen dauert zu lange | Während des Wiegens leicht auf die Waage drücken, sodass der Wert nicht zur Ruhe kommt |
| F02 | Zufuhr dauert zu lange | Poti R10 (Bandgeschwindigkeit) ganz zurückdrehen |
| F03 | Heizen dauert zu lange | Poti R20 (Lampenleistung) weit zurückdrehen |
| F04 | Werkstück während des Heizens entfernt | Werkstück aus dem Ofen nehmen |
| F05 | Abtransport dauert zu lange | Band beim Abtransport aufhalten |

Quittieren: Waage und Band frei machen, dann Taster 1 und Taster 2
gleichzeitig drücken.

---

### Die Anforderungen <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Die Anforderungen" }

Aus diesen beiden Wünschen ergeben sich die folgenden Anforderungen. Sie
sind in der Reihenfolge sortiert, in der ihr sie heute umsetzt.

| Nr. | Anforderung | Schritte | Seite |
|---|---|---|---|
| A1 | Die Daten eines Durchlaufs werden strukturiert erfasst und in einem passenden Datenmodell abgelegt. | 1.1, 1.2 | [Teil 1](block-13-14-teil-1.md) |
| A2 | Die Anlage greift mit einem eigenen Zugang auf die Datenbank zu, nicht mit einem Administrator-Zugang. | 2.1 | [Teil 1](block-13-14-teil-1.md) |
| A3 | Die Verbindung zur Datenbank lässt sich an der Anlage ein- und ausschalten, ihr Zustand ist sichtbar. | 3.1, 3.2 | [Teil 2](block-13-14-teil-2.md) |
| A4 | Jeder Durchlauf wird mit einer eindeutigen Nummer, Zeitstempeln und allen Messwerten gespeichert. | 4.1, 4.2, 4.3 | [Teil 3](block-13-14-teil-3.md) |
| A5 | Ein Durchlauf steht entweder vollständig in der Datenbank oder gar nicht. | 5.1 | [Teil 4](block-13-14-teil-4.md) |
| A6 | Die Anlage kann nur über eine festgelegte Schnittstelle schreiben und hat nur die Rechte, die sie dafür braucht. | 6.1, 6.2 | [Teil 4](block-13-14-teil-4.md) |
| A7 | Kein Teil wird gefertigt, ohne dass sein Datensatz gespeichert werden kann. | 7.1 | [Teil 5](block-13-14-teil-5.md) |
| A8 | Die Einstellungen der Anlage kommen als Parametersätze aus der Datenbank, sind an der Anlage wählbar und für jeden Durchlauf nachvollziehbar. | 8.1 | [Teil 5](block-13-14-teil-5.md) |
| A9 | Bei einem Ausfall der Verbindung gehen keine Daten verloren. | nur Diskussion | [Teil 5](block-13-14-teil-5.md) |

✏️ **In der Gruppe:** Markiert für jede Anforderung, wo sie vor allem
umgesetzt werden muss: in der **SPS**, in der **Datenbank** oder in
**beiden**. Am Ende des Termins schaut ihr noch einmal auf eure
Einschätzung.

??? note "Musterlösung anzeigen"
    | Nr. | Wo? | Kurz begründet |
    |---|---|---|
    | A1 | beide | Die SPS sammelt die Daten in einer Struktur, die Datenbank braucht passende Tabellen. |
    | A2 | Datenbank | Login, Benutzer, Rolle und Rechte werden in SQL Server angelegt. |
    | A3 | beide | Der Database Server wird konfiguriert, die SPS baut die Verbindung auf und zeigt sie an. |
    | A4 | beide | Die SPS liefert Nummer, Zeiten und Werte, die Datenbank speichert sie. |
    | A5 | Datenbank | Die Transaktion sorgt in der Datenbank für „alles oder nichts“, die SPS muss sie nur anfordern. |
    | A6 | Datenbank | Prozedur und Rechte liegen in der Datenbank, die SPS ruft nur noch auf. |
    | A7 | SPS | Ob ein Durchlauf startet, entscheidet die SPS. |
    | A8 | beide | Die Sätze liegen in der Datenbank, die SPS liest und übernimmt sie. |
    | A9 | beide | Puffern müsste die SPS, Duplikate verhindert die Datenbank. |

    Fast keine Anforderung lässt sich auf einer Seite allein erfüllen.
    Genau das ist die Kopplung von SPS und Datenbank: Beide Seiten müssen
    zusammenpassen.

---

### So arbeitet ihr heute <span class="zeitangabe">ca. 2 Min.</span> { data-toc-label="So arbeitet ihr heute" }

Ihr arbeitet in eurer 3er-Gruppe an einem Rack. Die Seiten **Teil 1 bis
Teil 5** führen durch die Schritte. Jeder Schritt läuft gleich ab:

- 👥 **Gemeinsam:** Kurze Erklärung, was im Schritt neu ist und warum.
- ✏️ **In der Gruppe:** Eine kleine Aufgabe zum Verstehen, dann den Code
  einfügen, am Rack testen und in SSMS prüfen, was in der Datenbank
  angekommen ist.

Zu jeder Aufgabe gibt es eine Musterlösung zum Aufklappen. Schaut erst
hinein, wenn ihr selbst eine Antwort habt. Am Anfang und am Ende jedes
Teils treffen sich alle Gruppen wieder. Dazwischen arbeitet ihr in eurem
eigenen Tempo.

**Code einfügen.** Der Code steht in eingeklappten Boxen mit der
Überschrift „Zum Einfügen“. Jede Box nennt das Objekt im TwinCAT-Projekt
und ob es um die **Deklaration** (oberer Teil des Editors) oder die
**Implementierung** (unterer Teil) geht. Fast immer ersetzt ihr den
ganzen Inhalt: In den Editor klicken, <kbd>Strg</kbd>+<kbd>A</kbd>, dann einfügen.
Das ist sicherer, als einzelne Zeilen an der richtigen Stelle
einzubauen. Über das Symbol oben rechts in jedem Codeblock kopiert ihr
den Code mit einem Klick. Zeilen, die sich gegenüber dem vorherigen
Stand geändert haben, sind in der Box farbig hervorgehoben. Was sie
bewirken, erklärt jeweils ein kurzer Ausschnitt davor.

<!-- Rettungsstand vorerst gestrichen
!!! tip "Nicht mitgekommen? Den Stand eines Teils laden"
    Am Anfang jedes Teils steht ein **Rettungsstand**: der komplette
    SPS-Code, wie er am Ende des vorherigen Teils aussieht, als
    PLCopen-XML-Datei. Ihr ladet ihn genauso wie den Start-Stand im
    Abschnitt „Der Demo-Prozess“. Prüft danach zusätzlich im
    Bibliotheksverwalter (References), ob die Bibliotheken eingebunden
    sind, die der Teil nennt.
    .
    Eure Hardware-Konfiguration und die Verknüpfung der Ein- und Ausgänge
    bleiben dabei erhalten. Ersetzt wird nur der Code.
-->

---

[Weiter zu Teil 1: Daten erfassen und Zugang einrichten →](block-13-14-teil-1.md){ .md-button .md-button--primary }
