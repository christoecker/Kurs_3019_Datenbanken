---
typ: theoriephase-termin-uebersicht
termin: 7
datum: "2026-12-15"
thema_termin: "SPS trifft Datenbank: Prozessdaten aus TwinCAT 3 in SQL Server speichern"
workload_minuten: 60
lernziele:
  - "Ihr habt in eurer 3er-Gruppe einen Entwicklungsrechner vorbereitet, auf dem TwinCAT 3 mit Remote Manager für Build 4022 und TF6420 (TwinCAT Database Server) installiert sind."
  - "Ihr habt mit der 32-Bit-Version von TwinCAT für Build 4022 das Projekt für den Termin angelegt, den Start-Stand importiert, die Bibliothek Tc3_Database eingebunden und das Projekt fehlerfrei übersetzt."
bearbeitungsstatus: entworfen
publish_date: 2026-12-01
---

# Termin 7 (15.12.2026) — SPS trifft Datenbank

Heute kommen zwei Module zusammen: das Modul „Industrielle Steuerungstechnik“ aus dem letzten Semester
und dieser Kurs. An einem Demonstrator auf eurem Rack läuft ein kleiner
Prozess. Ein Werkstück wird gewogen, über das Förderband zum „Ofen“
gebracht, erwärmt und wieder abtransportiert. Bei jedem Durchlauf
entstehen Messdaten: Gewicht, Zeiten, ein Temperaturverlauf und
gegebenenfalls ein Fehlercode. Die SPS schreibt diese Daten über den
TwinCAT Database Server (TF6420) in eine SQL-Server-Datenbank und liest
auch Daten von dort zurück. Ihr arbeitet in 3er-Gruppen an je einem Rack.

Den Code des TwinCAT-Projekts bekommt ihr fertig gestellt, ihr müsst also
keinen Code selbst schreiben. Ihr baut die neuen Code-Teile von der Kurswebseite
an der richtigen Stelle ein, versteht sie, testet sie am Rack und prüft
in SSMS, was tatsächlich in der Datenbank ankommt. Dabei begegnen euch
viele Themen aus den letzten Terminen wieder: ein Datenmodell für
Anlagendaten, ein technischer Datenbanknutzer mit minimalen Rechten
(Termin 4) und Prozeduren (Termin 4).

Ablauf im Termin: [SPS trifft Datenbank](block-13-14.md). Von dort geht es
in fünf Teilen Schritt für Schritt durch die Kopplung von SPS und Datenbank.

> Zeitbedarf zur Vorbereitung: ca. 60 Minuten.

## Vorbereitung

### Worum geht es?

Diesmal gibt es nichts zu lesen. Dafür muss vorab der Entwicklungsrechner
eurer Gruppe vorbereitet sein. Die Zeit am Rack ist knapp, und eine
Installation während des Termins kostet schnell eine halbe Stunde. Mit
den Racks habt ihr bereits im Modul „Industrielle Steuerungstechnik“ gearbeitet, die Verbindung über
Ethernet-Kabel und Remote Manager kennt ihr also. Neu ist nur der
TwinCAT Database Server. Außerdem legt ihr das TwinCAT-Projekt für den
Termin schon vorab an, damit im Termin nur noch die Klemmen gescannt
und verknüpft werden müssen. SSMS habt ihr bereits installiert, ihr braucht
es im Termin, um euch mit dem SQL Server auf dem Rack-IPC zu verbinden.

### Zu bearbeiten: Entwicklungsrechner der Gruppe vorbereiten

**1. Gruppe und Rechner festlegen.** Findet euch zu dritt zusammen und
legt fest, auf welchem Rechner ihr im Termin arbeitet. Diesen Rechner
bereitet ihr wie unten beschrieben vor. Es schadet nicht, wenn ein
zweites Gruppenmitglied seinen Rechner ebenfalls vorbereitet, falls am
Termin etwas nicht funktioniert.

**2. TwinCAT prüfen.** Auf dem Rechner muss TwinCAT 3 XAE installiert
sein (typischerweise Build 4026) und im Remote Manager zusätzlich Build
4022, denn mit diesem Build laufen die IPCs der Racks. Beides kennt ihr
aus dem Modul „Industrielle Steuerungstechnik“. Prüft kurz, ob noch alles startet.

**3. TF6420 installieren.** Der TwinCAT Database Server ist eine
Zusatzfunktion (Function) von Beckhoff mit der Bezeichnung **TF6420**.
Das Setup installiert auf eurem Rechner den Database Server, ein
Konfigurationswerkzeug (den *Configurator*) und die SPS-Bibliothek
`Tc3_Database`. Installiert die aktuelle Version (Stand Dezember 2026:
v34.38.2) über den TwinCAT Package Manager: Sucht dort nach TF6420 und
installiert das Paket.

Eine Lizenz braucht ihr auf eurem Rechner nicht. Der Database Server
läuft im Termin auf dem IPC des Racks, die Lizenz dort ist schon
vorbereitet.

**4. Projekt für den Termin anlegen.** Dieses Projekt verwendet ihr im
ganzen Termin. Den Code bringt es schon mit, nur die Verknüpfung mit
den Klemmen des Racks fehlt noch.

!!! warning "Unbedingt die 32-Bit-Version von TwinCAT verwenden"
    TwinCAT 3 installiert zwei Varianten der Entwicklungsumgebung: eine
    32-Bit- und eine 64-Bit-Version. Startet für dieses Projekt die
    **32-Bit-Version** (*TwinCAT XAE Shell*, **nicht** *TwinCAT XAE
    Shell 64 Bit*). Die 64-Bit-Version unterstützt Build 4022 nicht, mit
    dem die IPCs der Racks laufen. Ein dort angelegtes Projekt lässt
    sich nicht auf das Rack laden.

1. Startet die 32-Bit-Version von TwinCAT und legt über **Datei → Neu →
   Projekt** ein neues **TwinCAT XAE Project** an.
2. Wählt in der Symbolleiste im **Remote Manager** die Version
   **4022**.
3. Rechtsklick auf **SPS** → **Neues Element hinzufügen …** →
   **Standard PLC Project**. Nennt es genau **`Prozesssteuerung`**,
   denn auf diesen Namen beziehen sich alle Anleitungen im Termin.
4. Ladet den Start-Stand herunter:
   [⬇ Start-Stand als PLCopen-XML](PLCopen_XML/stand-00-start.xml){ download="stand-00-start.xml" }
5. Rechtsklick auf das SPS-Projekt `Prozesssteuerung` →
   **PLCopenXML importieren …**, die Datei wählen, im folgenden Dialog
   alle Objekte markieren und vorhandene Objekte (zum Beispiel `MAIN`)
   **überschreiben** lassen.
6. Fügt im Bibliotheksverwalter (References → Add library) die
   Bibliothek `Tc3_Database` hinzu. Ihr braucht sie erst später im
   Termin, so seht ihr aber schon jetzt, ob TF6420 richtig installiert
   ist.
7. Übersetzt das Projekt (**Erstellen → Projektmappe erstellen**). Es
   muss ohne Fehler durchlaufen.
8. Speichert das Projekt und bringt es auf dem Rechner zum Termin mit.

!!! info "Was ihr zum Termin mitbringt"
    - den vorbereiteten Entwicklungsrechner mit Netzteil und
      Netzwerkadapter (falls euer Rechner keine Ethernet-Buchse hat)
    - SSMS auf mindestens einem Rechner der Gruppe
    - das in Schritt 4 angelegte TwinCAT-Projekt

    Die Zugangsdaten zur Datenbank auf dem Rack bekommt ihr im Termin.

### Zur Auffrischung

Freiwillig, falls ihr vorab noch etwas Zeit investieren wollt:

**Aus dem Modul „Industrielle Steuerungstechnik“:** Funktionsbausteine (FB) mit Ein- und
Ausgängen, Schrittketten mit `CASE`, Strukturen (`STRUCT`) und
Aufzählungstypen. Im Termin seht ihr eine Schrittkette, die über mehrere
SPS-Zyklen auf die Antwort der Datenbank wartet.

**Aus Termin 4:** Login, Datenbankbenutzer, Rolle und `GRANT` aus dem
Teil zu [Zugriffsrechten](../termin-04/block-07.md). Die SPS greift über
einen eigenen technischen Nutzer zu, der nur genau das darf, was er
braucht. Außerdem Prozeduren aus dem Teil zu
[Prozeduren und Triggern](../termin-04/block-08.md).

**Aus Termin 6:** Was unterscheidet eine eingebettete Datenbank wie
SQLite von einem Datenbankserver wie SQL Server? Mit dieser Frage
steigen wir in den Termin ein: Wo sollen die Daten einer Anlage
gespeichert werden?
