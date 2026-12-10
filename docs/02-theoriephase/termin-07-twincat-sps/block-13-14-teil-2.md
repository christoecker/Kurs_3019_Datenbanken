---
typ: theoriephase-block
termin: 7
block_id: "13-14"
datum: "2026-12-15"
kurztitel: "SPS trifft Datenbank – Teil 2"
thema: "TwinCAT Database Server konfigurieren, Verbindung aus der SPS auf- und abbauen (asynchrone Kommunikation, Schrittkette)"
lernziele:
  - "Ihr könnt erklären, welche Rolle der TwinCAT Database Server zwischen SPS und SQL Server spielt und wo die Zugangsdaten liegen."
  - "Ihr könnt erklären, warum die SPS auf eine Antwort der Datenbank über mehrere Zyklen warten muss und wie eine Schrittkette dieses Warten organisiert."
  - "Ihr könnt den Verbindungsaufbau Zyklus für Zyklus nachvollziehen und Fehlerzustände an der Anlage erkennen."
fallstudie: "Demonstrator Wiegen-Fördern-Heizen am Rack (eigenes MEA-Szenario)"
ki_einsatz: keine_pflicht
bearbeitungsstatus: entworfen
publish_date: 2026-12-15
---

# Teil 2: Die Verbindung (15.12.2026)

[← Zurück zu Teil 1](block-13-14-teil-1.md){ .md-button }
[Weiter zu Teil 3 →](block-13-14-teil-3.md){ .md-button .md-button--primary }

## Anforderung A3 { .modus-miniprojekt }

### Worum geht es?

Die Datenbank steht, jetzt soll die SPS mit ihr sprechen. Dazwischen
sitzt ein Vermittler: der TwinCAT Database Server (TF6420). Ihr
konfiguriert ihn und baut dann in der SPS den Baustein, der die
Verbindung auf- und abbaut. Dabei lernt ihr das wichtigste Prinzip des
ganzen Termins kennen: Die SPS kann nicht auf die Datenbank warten, sie
kann nur nachfragen.

!!! abstract "Lernziele"
    - Ihr könnt erklären, welche Rolle der TwinCAT Database Server
      zwischen SPS und SQL Server spielt und wo die Zugangsdaten liegen.
    - Ihr könnt erklären, warum die SPS auf eine Antwort der Datenbank
      über mehrere Zyklen warten muss und wie eine Schrittkette dieses
      Warten organisiert.
    - Ihr könnt den Verbindungsaufbau Zyklus für Zyklus nachvollziehen
      und Fehlerzustände an der Anlage erkennen.

!!! tip "Rettungsstand für Teil 2"
    Der SPS-Code hat sich in Teil 1 nicht geändert. Wer hier neu
    einsteigt, braucht den Start-Stand von der Übersichtsseite und die Skripte 01 bis 04 aus
    Teil 1 (in SSMS als `sa` ausführen).

---

### 3.1 Den Database Server konfigurieren <span class="zeitangabe">ca. 10 Min.</span> { data-toc-label="3.1 Den Database Server konfigurieren" }

!!! info "Anforderung A3"
    Die Verbindung zur Datenbank lässt sich an der Anlage ein- und
    ausschalten, ihr Zustand ist sichtbar.

👥 **Gemeinsam:** Die SPS kennt weder SQL Server noch Passwörter. Sie
schickt ihre Aufträge über ADS, das Kommunikationsprotokoll von
TwinCAT, an den Database Server. Der läuft wie der SQL Server auf dem
IPC, übersetzt die Aufträge in SQL und schickt die Antwort zurück.
Welche Datenbank er mit welchem Login anspricht, legt ihr einmal im
**Configurator** fest. Die SPS nennt später nur noch eine Nummer, die
**Datenbank-ID**.

✏️ **In der Gruppe:** Öffnet den Configurator des TwinCAT Database
Server, wählt als Zielsystem den IPC eures Racks und legt eine neue
Datenbankverbindung an:

| Einstellung | Wert |
|---|---|
| Datenbanktyp | Microsoft SQL Server |
| Server | `localhost` |
| Datenbank | `Demonstrator` |
| Authentifizierung | Benutzername und Passwort: `l_sps` mit dem Passwort aus Skript 04 |
| Verschlüsselung | *Encrypt* und *TrustServerCertificate* einschalten |
| Datenbank-ID | `1` |

Aktiviert danach die Konfiguration auf dem Zielsystem (*Activate
Configuration*). Erst die aktivierte Konfiguration gilt.

Zum Test öffnet ihr im Configurator den SQL Query Editor und führt
`SELECT * FROM PROZESSPARAMETER` aus. Erscheint die Zeile mit den
Startwerten, steht die Verbindung.

Die SPS braucht die Datenbank-ID als Konstante. Ersetzt die Deklaration
von `GVL_Param`:

??? example "Zum Einfügen: `GVL_Param` – Deklaration (alles ersetzen)"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-3-2.st:GVL_Param-dekl"
    ```

✏️ **In der Gruppe:** Ordnet zu, wer was weiß und wer was tut.

<quiz>
Ordnet jeder Aussage den passenden Beteiligten zu (Nummer eintragen):

1. das SPS-Programm
2. der TwinCAT Database Server
3. der SQL Server
4. der Configurator

- [[3]] speichert die Tabellen und prüft Login und Rechte
- [[1]] kennt nur die Datenbank-ID, aber weder Server noch Passwort
- [[4]] legt fest, mit welchem Server, welcher Datenbank und welchem Login verbunden wird
- [[2]] nimmt die Aufträge der SPS über ADS an und gibt sie als SQL an den Server weiter

---
Das Passwort liegt nur in der Konfiguration des Database Server auf dem IPC, nicht im SPS-Programm.
</quiz>

Und noch eine Frage: In SSMS habt ihr als Server die IP-Adresse des
IPC eingetragen, im Configurator `localhost`. Warum?

??? note "Musterlösung anzeigen"
    SSMS läuft auf eurem Laptop und muss den IPC über das Netzwerk
    erreichen, dafür braucht es dessen Adresse. Der Database Server
    läuft dagegen auf dem IPC selbst, also auf demselben Rechner wie der
    SQL Server. Für ihn ist der Server `localhost`. Das hat noch einen
    Vorteil: Ändert sich die IP-Adresse des IPC, funktioniert die
    Konfiguration weiter.

    Der Weg eines Auftrags:

    ```mermaid
    graph LR
    SPS["SPS-Programm<br/>(kennt nur die Datenbank-ID)"] -- "ADS" --> DBS["TwinCAT Database Server<br/>(Konfiguration mit Login)"]
    DBS -- "SQL" --> SQL["SQL Server<br/>(Datenbank Demonstrator)"]
    ```

---

### 3.2 Die Verbindung aus der SPS <span class="zeitangabe">ca. 15 Min.</span> { data-toc-label="3.2 Die Verbindung aus der SPS" }

👥 **Gemeinsam:** Eine SPS arbeitet in festen Zyklen, am Rack alle
10 ms: Eingänge lesen, Programm einmal durchlaufen, Ausgänge schreiben.
Ein Zyklus darf nie auf etwas warten, sonst steht die ganze Anlage. Ein
Verbindungsaufbau zur Datenbank dauert aber deutlich länger als 10 ms.

Die Bausteine des Database Server lösen das so: Ruft die SPS eine
Methode wie `Connect` auf, **stößt** sie den Auftrag nur an. Die Methode
liefert `FALSE` zurück, solange der Auftrag läuft. Die SPS ruft dieselbe
Methode in den folgenden Zyklen immer wieder auf und **fragt damit
nach**. Erst wenn die Antwort da ist, liefert die Methode `TRUE`. Dann
zeigt `bError`, ob es geklappt hat. Man nennt so etwas **asynchrone
Kommunikation**.

```mermaid
sequenceDiagram
    participant SPS as SPS (Zyklus 10 ms)
    participant DBS as Database Server
    SPS->>DBS: Zyklus 1: Connect() stößt an
    Note over SPS: Connect() = FALSE
    SPS->>DBS: Zyklus 2: Connect() fragt nach
    Note over SPS: Connect() = FALSE
    DBS-->>SPS: Antwort ist da
    SPS->>DBS: Zyklus 3: Connect() fragt nach
    Note over SPS: Connect() = TRUE, bError auswerten
```

Weil die SPS sich merken muss, worauf sie gerade wartet, steckt jeder
Zugriff auf die Datenbank in einer **Schrittkette**: eine Variable
`nSchritt` und ein `CASE`, wie ihr es aus der Prozesssteuerung kennt. Der
Schritt zum Verbinden sieht so aus:

```pascal
--8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-auszuege.st:a32-verbinden"
```

✏️ **In der Gruppe – Zyklus für Zyklus:** Schalter 5 (`bVerbinden`)
wird in Zyklus 1 eingeschaltet. `Connect` liefert in den Zyklen 2 und 3
`FALSE` und in Zyklus 4 `TRUE` ohne Fehler. Welchen Wert hat `nSchritt`
jeweils am Ende des Zyklus, und was zeigt LED 5? Die Regeln für die LED
stehen am Ende des Codes unten: aus bei Schritt 0, an bei Schritt 20,
schnelles Blinken bei 90 und 99, sonst langsames Blinken.

| Zyklus | Was passiert? | `nSchritt` am Ende | LED 5 |
|---|---|---|---|
| 0 | Schalter 5 aus | 0 | |
| 1 | Schalter 5 wird eingeschaltet | | |
| 2 | `Connect` = `FALSE` | | |
| 3 | `Connect` = `FALSE` | | |
| 4 | `Connect` = `TRUE`, `bError` = `FALSE` | | |

??? note "Musterlösung anzeigen"
    | Zyklus | Was passiert? | `nSchritt` am Ende | LED 5 |
    |---|---|---|---|
    | 0 | Schalter 5 aus | 0 | aus |
    | 1 | Schritt 0 erkennt `bVerbinden`, Meldung „Verbindung wird aufgebaut“ | 10 | blinkt langsam |
    | 2 | Schritt 10 ruft `Connect` zum ersten Mal auf, der Auftrag startet | 10 | blinkt langsam |
    | 3 | Schritt 10 fragt nach, noch keine Antwort | 10 | blinkt langsam |
    | 4 | Antwort da, kein Fehler: Meldung „Verbunden“ | 20 | an |

    Die SPS läuft in jedem dieser Zyklen ganz normal weiter. Der Prozess
    merkt vom Verbindungsaufbau nichts.

**Code einfügen.**

1. Prüft im Bibliotheksverwalter (References), ob die Bibliothek
   `Tc3_Database` eingebunden ist. Das habt ihr in der Vorbereitung
   erledigt. Falls nicht: References → Add library.
2. Legt im Ordner POUs einen neuen Funktionsbaustein `FB_Datenbank` an
   (Sprache ST) und ersetzt Deklaration und Implementierung.
3. Ersetzt in `MAIN` Deklaration und Implementierung. Neu ist dort nur
   der Aufruf von `FB_Datenbank` mit Schalter 5 und LED 5.

??? example "Zum Einfügen: `FB_Datenbank` – Deklaration"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-3-2.st:FB_Datenbank-dekl"
    ```

??? example "Zum Einfügen: `FB_Datenbank` – Implementierung"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-3-2.st:FB_Datenbank-impl"
    ```

??? example "Zum Einfügen: `MAIN` – Deklaration (alles ersetzen)"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-3-2.st:MAIN-dekl"
    ```

??? example "Zum Einfügen: `MAIN` – Implementierung (alles ersetzen)"

    ```pascal
    --8<-- "02-theoriephase/termin-07-twincat-sps/code/aufg-12-schritt-3-2.st:MAIN-impl"
    ```

**Testen.** Übersetzen, aktivieren, einloggen, starten. Schaltet
Schalter 5 ein und aus und beobachtet LED 5 und online
`fbDatenbank.sMeldung` in `MAIN`.

✏️ **In der Gruppe – Fehler provozieren:** Tragt im Configurator ein
falsches Passwort ein und aktiviert die Konfiguration. Was erwartet ihr,
wenn ihr jetzt Schalter 5 einschaltet? Entscheidet euch, bevor ihr es
ausprobiert.

<quiz>
Schalter 5 wird mit falschem Passwort in der Konfiguration eingeschaltet. Was passiert?

- [ ] LED 5 bleibt aus, weil die SPS das Passwort vorher prüft.
  > Die SPS kennt das Passwort gar nicht, sie kann es nicht prüfen.
- [ ] LED 5 leuchtet, die Verbindung scheitert erst beim ersten Zugriff auf eine Tabelle.
  > Der Login wird schon beim Verbindungsaufbau geprüft.
- [x] LED 5 blinkt erst langsam, dann schnell, und `sMeldung` enthält den Fehlertext des Database Server.
- [ ] Die SPS geht in Stopp, weil die Methode einen Fehler meldet.
  > Ein Fehler der Datenbank hält die SPS nie an. Der Baustein meldet ihn nur über `bError`.
</quiz>

Quittiert den Fehler mit Schalter 5 aus, stellt das richtige Passwort
wieder ein und aktiviert die Konfiguration erneut. Prüft, dass die
Verbindung wieder steht.

??? note "Was im Code bei einem Fehler passiert"
    Schritt 10 springt bei `bError` in Schritt 90. Dort holt
    `ipTcResult.RequestEventText` den Fehlertext vom Database Server,
    auf Deutsch (1031 ist der Sprachcode). Auch das ist ein
    asynchroner Auftrag, deshalb ein eigener Schritt. In Schritt 99
    wartet der Baustein, bis jemand den Fehler mit Schalter 5 aus
    quittiert. Umlaute im Fehlertext erscheinen dabei verstümmelt: Der
    Text kommt als UTF-8 an, ein `STRING` in TwinCAT erwartet aber eine
    andere Zeichenkodierung.

---

[← Zurück zu Teil 1](block-13-14-teil-1.md){ .md-button }
[Weiter zu Teil 3: Lesen und Schreiben →](block-13-14-teil-3.md){ .md-button .md-button--primary }
