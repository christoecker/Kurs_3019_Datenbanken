---
typ: theoriephase-termin-uebersicht
termin: 7
datum: "2026-12-15"
thema_termin: "SPS trifft Datenbank: Prozessdaten aus TwinCAT 3 in SQL Server speichern"
workload_minuten: 45
lernziele:
  - "Ihr habt in eurer 3er-Gruppe einen Entwicklungsrechner vorbereitet, auf dem TwinCAT 3 mit Remote Manager für Build 4022 und TF6420 (TwinCAT Database Server) installiert sind."
  - "Ihr könnt in einem neuen TwinCAT-Projekt die Bibliothek Tc3_Database einbinden und das Projekt fehlerfrei übersetzen."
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

Das TwinCAT-Projekt bekommt ihr fertig gestellt, ihr müsst also keinen
Code selbst schreiben. Ihr baut die neuen Code-Teile von der Kurswebseite
an der richtigen Stelle ein, versteht sie, testet sie am Rack und prüft
in SSMS, was tatsächlich in der Datenbank ankommt. Dabei begegnen euch
viele Themen aus den letzten Terminen wieder: ein Datenmodell für
Anlagendaten, ein technischer Datenbanknutzer mit minimalen Rechten
(Termin 4) und Prozeduren (Termin 4).

> Zeitbedarf zur Vorbereitung: ca. 45 Minuten.

## Vorbereitung

### Worum geht es?

Diesmal gibt es nichts zu lesen. Dafür muss vorab der Entwicklungsrechner
eurer Gruppe vorbereitet sein. Die Zeit am Rack ist knapp, und eine
Installation während des Termins kostet schnell eine halbe Stunde. Mit
den Racks habt ihr bereits im Modul „Industrielle Steuerungstechnik“ gearbeitet, die Verbindung über
Ethernet-Kabel und Remote Manager kennt ihr also. Neu ist nur der
TwinCAT Database Server. SSMS habt ihr bereits installiert, ihr braucht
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

**4. Kurz testen.** Legt in TwinCAT ein neues, leeres SPS-Projekt an und
fügt im Bibliotheksverwalter (References → Add library) die Bibliothek
`Tc3_Database` hinzu. Übersetzt das Projekt (Build). Wenn die Bibliothek
gefunden wird und keine Fehler erscheinen, seid ihr startklar. Das
Testprojekt könnt ihr danach löschen.

!!! info "Was ihr zum Termin mitbringt"
    - den vorbereiteten Entwicklungsrechner mit Netzteil und
      Netzwerkadapter (falls euer Rechner keine Ethernet-Buchse hat)
    - SSMS auf mindestens einem Rechner der Gruppe

    Das TwinCAT-Projekt und die Zugangsdaten zur Datenbank auf dem Rack
    bekommt ihr im Termin.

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
