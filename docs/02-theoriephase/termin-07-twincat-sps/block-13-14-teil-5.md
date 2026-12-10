---
typ: theoriephase-block
termin: 7
block_id: "13-14"
datum: "2026-12-15"
kurztitel: "SPS trifft Datenbank – Teil 5"
thema: "Verriegelung der Anlage über den Verbindungszustand, Verbindungsausfall als Momentaufnahme, Prozessparameter aus der Datenbank"
lernziele:
  - "Ihr könnt erklären, wie der Zustand der Datenbankverbindung den Ablauf auf der SPS beeinflusst, und abwägen zwischen Verfügbarkeit der Anlage und Vollständigkeit der Daten."
  - "Ihr könnt erklären, warum der Zustand „verbunden“ nur eine Momentaufnahme ist."
  - "Ihr könnt erklären, wie die SPS Parametersätze aus der Datenbank liest und warum sie einen neuen Satz erst beim nächsten Durchlauf übernimmt."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-15
---

# Teil 5: Anlage und Datenbank im Zusammenspiel (15.12.2026)

[← Zurück zu Teil 4](block-13-14-teil-4.md){ .md-button }
[Zur Übersicht →](block-13-14.md){ .md-button .md-button--primary }

## Anforderungen A7 und A8 { .modus-miniprojekt }

### Worum geht es?

Bisher läuft die Anlage unabhängig von der Datenbank: Sie fertigt, und
die Datenbank speichert, wenn sie kann. Jetzt wird die Kopplung enger.
Zuerst bestimmt der Zustand der Verbindung, ob die Anlage überhaupt
fertigen darf. Dann bestimmen Daten aus der Datenbank, **wie** sie
fertigt. Dazwischen seht ihr, was bei einem Ausfall der Verbindung mit den
Daten passiert.

!!! abstract "Lernziele"
    - Ihr könnt erklären, wie der Zustand der Datenbankverbindung den
      Ablauf auf der SPS beeinflusst, und abwägen zwischen
      Verfügbarkeit der Anlage und Vollständigkeit der Daten.
    - Ihr könnt erklären, warum der Zustand „verbunden“ nur eine
      Momentaufnahme ist.
    - Ihr könnt erklären, wie die SPS Parametersätze aus der Datenbank
      liest und warum sie einen neuen Satz erst beim nächsten Durchlauf
      übernimmt.

<!-- Rettungsstand vorerst gestrichen
!!! tip "Rettungsstand für Teil 5"
    SPS-Code nach Teil 4 (Schreiben über die Prozedur):
    TODO: Link auf code/aufg-12-stand-teil-5.xml ergänzen, sobald der PLCopen-Export vorliegt
    *Download folgt.* Nötige Bibliotheken: `Tc3_Database`,
    `Tc2_Utilities`. In der Datenbank: Skripte 01 bis 06.
-->

---

### 7 Keine Fertigung ohne Datenbank? <span class="zeitangabe">ca. 12 Min.</span> { data-toc-label="7 Keine Fertigung ohne Datenbank?" }

!!! info "Anforderung A7"
    Kein Teil wird gefertigt, ohne dass sein Datensatz gespeichert
    werden kann.

👥 **Gemeinsam:** Bisher startet ein Durchlauf auch ohne Verbindung, die
Daten werden dann verworfen. Die neue Anforderung verlangt eine
**Verriegelung**: Ein neuer Durchlauf startet nur, wenn die Datenbank
verbunden ist. Dazu bekommt `FB_Prozess` einen Eingang `bFreigabe`, den
`MAIN` aus dem Zustand von `FB_Datenbank` bildet:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a71-main"
```

In `FB_Prozess` prüft der Schritt `WIEGEN_WARTEN` die Freigabe, bevor er
ein Werkstück annimmt:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a71-start"
```

Mit `GVL_Param.bDbPflicht` lässt sich die Verriegelung abschalten, etwa
wenn die Fertigung auch bei einem Ausfall der Datenbank weiterlaufen
muss. Diesen Schalter gibt es bewusst nur in der SPS, nicht in der
Datenbank.

**Code einfügen.** Ersetzt die Deklaration von `GVL_Param`, Deklaration
und Implementierung von `FB_Prozess` und die Implementierung von `MAIN`.

??? example "Zum Einfügen: `GVL_Param` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="32-35"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-7-1.st:GVL_Param-dekl"
    ```

??? example "Zum Einfügen: `FB_Prozess` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="9"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-7-1.st:FB_Prozess-dekl"
    ```

??? example "Zum Einfügen: `FB_Prozess` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="54-55 200"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-7-1.st:FB_Prozess-impl"
    ```

??? example "Zum Einfügen: `MAIN` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="13-14 16"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-7-1.st:MAIN-impl"
    ```

✏️ **In der Gruppe – Vorhersage und Test:**

<quiz>
Schalter 5 ist aus, die Anlage wartet in WIEGEN_WARTEN. Ihr legt ein Werkstück auf die Waage. Was passiert?

- [ ] Der Durchlauf startet, die Daten werden am Ende verworfen.
  > So war es vor diesem Schritt. Jetzt fehlt die Freigabe.
- [ ] Die Anlage meldet einen Fehler und alle LEDs blinken schnell.
  > Eine fehlende Freigabe ist kein Fehler. Die Anlage wartet nur.
- [x] Nichts: Die Anlage wartet. LED 1 ist aus statt langsam zu blinken. Sobald die Verbindung steht, startet der Durchlauf.
- [ ] Die Anlage baut selbst eine Verbindung auf.
  > Die Verbindung schaltet nur Schalter 5. Die Verriegelung liest den Zustand, sie ändert ihn nicht.
</quiz>

Probiert es aus. Schaltet dann online `GVL_Param.bDbPflicht` auf
`FALSE` und wiederholt den Versuch. Setzt den Wert danach wieder auf
`TRUE`.

✏️ **In der Gruppe – „verbunden“ ist eine Momentaufnahme (wenn die Zeit reicht):** Die Verbindung
ist eingeschaltet, LED 5 leuchtet.

1. Meldet euch per Remotedesktop am IPC an und öffnet dort eine
   PowerShell **als Administrator** (Rechtsklick auf das Startmenü →
   *Terminal (Administrator)* bzw. *Windows PowerShell (Administrator)*).
2. Beendet den Dienst des SQL Server:

    ```powershell
    Stop-Service -Name MSSQLSERVER -Force
    ```

3. Fahrt einen Durchlauf und beobachtet LED 5 vor dem Start und nach
   dem Ende des Durchlaufs.
4. Startet den Dienst wieder:

    ```powershell
    Start-Service -Name MSSQLSERVER
    ```

5. Quittiert mit Schalter 5 aus und wieder ein.

Mit `Get-Service -Name MSSQLSERVER` seht ihr jederzeit, ob der Dienst
läuft (`Running`) oder beendet ist (`Stopped`).

??? note "Musterlösung anzeigen"
    LED 5 leuchtet weiter, nachdem der Dienst beendet ist, und der
    Durchlauf startet. Erst beim Speichern am Ende merkt die SPS, dass
    die Datenbank weg ist: LED 5 blinkt schnell, der Durchlauf ist
    verworfen. „Verbunden“ heißt nur: Der Verbindungsaufbau hat
    geklappt, und der letzte Zugriff hat funktioniert. Ob die Datenbank
    gerade jetzt erreichbar ist, weiß die SPS nicht. Die Verriegelung
    verhindert also nicht jeden Verlust. Sie verhindert nur, dass die
    Anlage bei einer bekannten Störung weiterfertigt.

✏️ **In der Gruppe – Abwägen:** Die Verriegelung hält die Anlage an,
sobald die Datenbank fehlt. Wann ist das richtig, wann falsch? Überlegt
je ein Beispiel.

??? note "Musterlösung anzeigen"
    Es ist eine Abwägung zwischen **Verfügbarkeit** der Anlage und
    **Vollständigkeit** der Daten.

    - **Verriegeln ist richtig**, wenn ein Teil ohne Datensatz nicht
      verkauft werden darf, etwa bei Medizinprodukten oder
      sicherheitsrelevanten Bauteilen mit Nachweispflicht. Ein Teil
      ohne Nachweis wäre ohnehin Ausschuss.
    - **Verriegeln ist falsch**, wenn die Daten nur der Optimierung
      dienen. Eine stehende Linie kostet dann viel mehr als ein paar
      fehlende Datensätze.

    Deshalb ist `bDbPflicht` ein Schalter und keine feste Regel. Und
    deshalb liegt er in der SPS: Fällt die Datenbank aus, ließe sich ein
    Schalter in der Datenbank gar nicht mehr lesen.

<!--
??? question "Diskussion zu A9: Was wäre, wenn die SPS puffert?"
    Anforderung A9 setzt ihr heute nicht um, ihr diskutiert sie nur.
    Die Idee: Die SPS verwirft einen Durchlauf nicht, sondern legt ihn
    in einen **Puffer**, zum Beispiel ein Array von `ST_Durchlauf`.
    Steht die Verbindung wieder, schreibt sie den Puffer nach und nach in
    die Datenbank. Überlegt in der Gruppe:

    1\. Wie groß darf der Puffer werden, und was passiert, wenn er voll
    ist?

    2\. Die SPS schreibt einen Durchlauf, die Datenbank speichert ihn,
    aber die Bestätigung geht unterwegs verloren. Die SPS schickt den
    Durchlauf deshalb noch einmal. Was verhindert eine doppelte Zeile?

    3\. Was geschieht mit dem Puffer, wenn die SPS neu startet?

    4\. Woran erkennt man später in der Datenbank, dass ein Durchlauf
    nachgetragen wurde?

??? note "Musterlösung zur Diskussion anzeigen"
    1\. Der Speicher der SPS ist begrenzt und wird beim Übersetzen fest
    vergeben. Ist der Puffer voll, muss man entscheiden: die ältesten
    Durchläufe überschreiben, die neuesten verwerfen oder die Anlage
    anhalten (also doch verriegeln, nur später).

    2\. Die `UNIQUE`-Bedingung auf `sps_lfd_nr`. Der zweite Versuch
    scheitert an ihr, und die SPS kann diesen Fehler als „schon
    gespeichert“ werten. Deshalb vergibt die SPS ihre eigene Nummer und
    verlässt sich nicht auf die `durchlauf_id` der Datenbank.

    3\. Normale Variablen sind nach einem Neustart leer. Der Puffer
    müsste remanent sein (`VAR PERSISTENT`) oder auf die Festplatte des
    IPC geschrieben werden.

    4\. An `eingang_utc`: Bei gepufferten Durchläufen liegt die
    Eingangszeit Minuten oder Stunden nach `ende_utc` statt wenige
    Millisekunden. Deshalb speichert das Datenmodell beide Zeiten.

    In der Praxis übernehmen diese Aufgabe oft Zwischenschichten, etwa
    ein Edge-Gerät mit eigener kleiner Datenbank oder ein Nachrichten-
    dienst, der Daten zwischenspeichert, bis der Empfänger wieder da
    ist.
-->
---

### 8 Parametersätze aus der Datenbank <span class="zeitangabe">ca. 15 Min.</span> { data-toc-label="8 Parametersätze aus der Datenbank" }

!!! info "Anforderung A8"
    Die Einstellungen der Anlage kommen als Parametersätze aus der
    Datenbank, sind an der Anlage wählbar und für jeden Durchlauf
    nachvollziehbar.

👥 **Gemeinsam:** Jetzt dreht sich die Richtung um: Die Datenbank liefert
der SPS Daten, und diese Daten verändern den Ablauf. Die Tabelle
`PROZESSPARAMETER` enthält Parametersätze. Jeder Satz ist eine Zeile mit
Zieltemperatur, Zeitgrenzen und Abtastzeit. An der Anlage wird über
`GVL_Param.nParametersatzWahl` die ID eines Satzes gewählt. Die SPS
liest ihn per SELECT in die Struktur `ST_Parameter`. Weil die SPS keinen
Datentyp für `DECIMAL` kennt, wandelt die Abfrage diese Spalten mit
`CAST(… AS REAL)` um.

Drei Regeln bestimmen das Verhalten:

1. Nach dem Verbinden und bei jeder Änderung der Wahl liest die SPS den
   gewählten Satz.
2. Gibt es die gewählte ID nicht, bleibt der aktive Satz, und die Wahl
   springt auf ihn zurück.
3. `FB_Prozess` übernimmt den Satz nur beim Start eines Durchlaufs und
   merkt sich seine ID im Durchlauf. Die Prozedur speichert sie in
   `DURCHLAUF.parametersatz_id`.

Führt in SSMS (als `sa`) das Skript 07 aus. Es erweitert
`P_DURCHLAUF_SPEICHERN` um den Parameter `@parametersatz_id` und legt
einen zweiten Parametersatz mit einer Zieltemperatur von 33 °C an.
Notiert euch die IDs beider Sätze aus der Ausgabe am Ende.

[⬇ 07_parameter.sql](code/aufg-12-sql-07_parameter.sql)

??? example "Skript 07 ansehen"

    ```sql
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-sql-07_parameter.sql"
    ```

✏️ **In der Gruppe – Code lesen:** So verarbeitet `FB_Datenbank` das
Ergebnis der Abfrage:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a81-lesen"
```

<quiz>
Ihr setzt die Wahl auf eine ID, die es nicht gibt (zum Beispiel 99). Wie erkennt der Code, dass die ID unbekannt ist?

- [ ] `fbSqlErgebnis.bError` ist immer `TRUE`, wenn keine Zeile gefunden wird.
  > Eine Abfrage ohne Ergebnis ist kein Fehler. Die Datenbank liefert einfach null Zeilen.
- [ ] Die Datenbank meldet beim SELECT einen Fehler, und die SPS springt in Schritt 90.
  > Dann ginge die Verbindung in den Fehlerzustand. Das soll gerade nicht passieren.
- [x] `Read` liefert keine Zeile, `stParameterGelesen` behält deshalb den Leerwert mit der ID 0. Die gelesene ID passt nicht zur angefragten.
- [ ] Gar nicht, die SPS übernimmt einen leeren Parametersatz.
  > Genau das verhindert der Vergleich der IDs. Ein leerer Satz hätte Zieltemperatur 0 °C.
</quiz>

??? note "Musterlösung anzeigen"
    Vor dem Lesen wird `stParameterGelesen` mit einem leeren Satz (ID 0)
    gefüllt. Liefert die Abfrage keine Zeile, bleibt er leer, und
    `stParameterGelesen.nParametersatzId <> nParameterAngefragt` ist
    wahr. Dann bleibt der aktive Satz, `nParametersatzWahl` springt auf
    dessen ID zurück, und `sMeldung` sagt, was passiert ist. Die
    Verbindung bleibt dabei stehen. Ein Bedienfehler ist kein
    Datenbankfehler.

**Code einfügen.**

1. Legt im Ordner DUTs die neue Struktur `ST_Parameter` an.
2. Ersetzt die Deklarationen von `ST_Durchlauf` und `GVL_Param`.
3. Ersetzt Deklaration und Implementierung von `FB_Datenbank` und die
   Implementierung der Methode `AufrufAufbauen`.
4. Legt die neue Methode `ParameterAbfrageAufbauen` in `FB_Datenbank`
   an.
5. Ersetzt Deklaration und Implementierung von `FB_Prozess` und die
   Implementierung von `MAIN`.

??? example "Zum Einfügen: `ST_Parameter`"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:ST_Parameter-dekl"
    ```

??? example "Zum Einfügen: `ST_Durchlauf` (alles ersetzen)"

    ```pascal hl_lines="10"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:ST_Durchlauf-dekl"
    ```

??? example "Zum Einfügen: `GVL_Param` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="35-36"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:GVL_Param-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="9-12 24-26 28 49-51 60"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Datenbank-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="5 74-75 79-88 90-101 103-104 108-110 196"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Datenbank-impl"
    ```

??? example "Zum Einfügen: Methode `AufrufAufbauen` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="17-18"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Datenbank-AufrufAufbauen-impl"
    ```

??? example "Zum Einfügen: Methode `ParameterAbfrageAufbauen` – Deklaration"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Datenbank-ParameterAbfrageAufbauen-dekl"
    ```

??? example "Zum Einfügen: Methode `ParameterAbfrageAufbauen` – Implementierung"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Datenbank-ParameterAbfrageAufbauen-impl"
    ```

??? example "Zum Einfügen: `FB_Prozess` – Deklaration (alles ersetzen)"

    ```pascal hl_lines="10"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Prozess-dekl"
    ```

??? example "Zum Einfügen: `FB_Prozess` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="58-70"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:FB_Prozess-impl"
    ```

??? example "Zum Einfügen: `MAIN` – Implementierung (alles ersetzen)"

    ```pascal hl_lines="17 27"
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-8-1.st:MAIN-impl"
    ```

✏️ **In der Gruppe – Testen:**

1. Verbindet. `sMeldung` zeigt, welcher Parametersatz geladen ist.
2. Schreibt online in `GVL_Param.nParametersatzWahl` die ID des Satzes
   mit 33 °C und fahrt einen Durchlauf. Das Heizen endet jetzt früher.
3. Schreibt eine ID, die es nicht gibt, und beobachtet `sMeldung` und
   `nParametersatzWahl`.
4. Wechselt den Satz **während** eines Durchlaufs, kurz nach dem Wiegen.
   Mit welcher Zieltemperatur wird dieser Durchlauf beheizt?
5. Prüft mit Skript 92, welcher Durchlauf mit welchem Satz lief
   (Spalte `parametersatz_id`).

Warum übernimmt `FB_Prozess` einen neuen Satz erst beim nächsten Start?

??? note "Musterlösung anzeigen"
    Ein laufender Durchlauf behält den Satz, mit dem er gestartet ist.
    Der neue Satz gilt ab dem nächsten Durchlauf.

    Würde der Satz mitten im Durchlauf wechseln, liefe ein Teil mit zwei
    verschiedenen Einstellungen: etwa Wiegen mit der alten Schwelle und
    Heizen mit der neuen Zieltemperatur. Dann stimmt auch die
    gespeicherte `parametersatz_id` nicht mehr, und der Durchlauf ist
    nicht nachvollziehbar. Deshalb übernimmt die SPS den Satz an einer
    klar definierten Stelle, beim Start, und speichert genau diesen
    Satz mit dem Durchlauf.

    Was die Datenbank jetzt bewirkt: Eine Zeile in `PROZESSPARAMETER`
    entscheidet, wie lange die Lampe heizt. Wer diese Tabelle ändern
    darf, steuert die Anlage mit. Deshalb darf die SPS sie nur lesen,
    und deshalb gehören Änderungen an Parametersätzen in einen
    geregelten Ablauf mit Freigabe.

---

### Rückblick <span class="zeitangabe">ca. 5 Min.</span> { data-toc-label="Rückblick" }

👥 **Gemeinsam:** Schaut noch einmal auf eure Einschätzung zur
Anforderungstabelle auf der [Übersichtsseite](block-13-14.md): Wo musste
welche Anforderung umgesetzt werden? Lagt ihr richtig?

✏️ **In der Gruppe:** Beantwortet zum Abschluss kurz:

**1.** Warum braucht jeder Zugriff der SPS auf die Datenbank eine
Schrittkette?

??? note "Musterlösung anzeigen"
    Die SPS darf in einem Zyklus nicht warten. Jeder Auftrag an die
    Datenbank wird deshalb angestoßen und in den folgenden Zyklen
    abgefragt, bis die Antwort da ist. Die Schrittkette merkt sich,
    welcher Auftrag gerade läuft und was danach kommt.

**2.** Welche Arbeit hat die Datenbank im Lauf des Termins von der SPS
übernommen?

??? note "Musterlösung anzeigen"
    Die Vergabe der `durchlauf_id` (`SCOPE_IDENTITY`), das „ganz oder gar
    nicht“ beim Speichern (Transaktion), das Wissen über Tabellen und
    Spalten (Prozedur) und die Prüfung, was die Anlage darf (Rechte).
    Die SPS liefert nur noch ihre Messwerte und ruft eine Schnittstelle
    auf.

**3.** Welche Eigenschaften einer Datenbank waren heute für die
Automatisierung besonders wichtig, und welche fehlten?

??? note "Musterlösung anzeigen"
    Wichtig waren Konsistenz (Transaktionen, Schlüssel, `UNIQUE`),
    Rechteverwaltung und die Möglichkeit, Daten mit SQL auszuwerten.
    Gefehlt hat eine eingebaute Pufferung bei Verbindungsausfall, und
    für sehr viele Messwerte mit hoher Abtastrate ist eine relationale
    Tabelle nicht die effizienteste Speicherform. Welche anderen
    Speicherformen es dafür gibt und wann man welche wählt, ist Thema
    von Termin 8.

---

[← Zurück zu Teil 4](block-13-14-teil-4.md){ .md-button }
[Zur Übersicht →](block-13-14.md){ .md-button .md-button--primary }
