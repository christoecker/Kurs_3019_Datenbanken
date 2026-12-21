# Glossar

Hier findest du die wichtigsten Fachbegriffe aus dem Kurs kurz erklärt.
Nutze diese Seite zum Nachschlagen, wenn dir ein Begriff aus einem
Arbeitsauftrag oder einer Übung nicht mehr geläufig ist.

## A

**Abhängiger Entity-Typ (schwacher Entity-Typ)**
: Ein Entity-Typ, dessen Objekte in ihrer Existenz von einem anderen
("identifizierenden") Entity-Typ abhängen und keinen eigenen Schlüssel
besitzen — sie werden erst durch die Kombination aus einem lokalen
Attribut und der Beziehung zum identifizierenden Entity-Typ eindeutig
identifizierbar. Ein abhängiger Entity-Typ kann auch von mehreren
Eigentümer-Entity-Typen gleichzeitig abhängen — dann braucht er
entsprechend mehrere identifizierende Beziehungen, und erst die
Kombination aus lokalem Attribut und allen beteiligten
Fremdschlüsseln macht ihn eindeutig identifizierbar.

**ACID**
: Die vier Garantien einer relationalen Transaktion: Atomarität (alles oder nichts), Konsistenz (die Regeln der Datenbank bleiben gewahrt), Isolation (parallele Transaktionen stören sich nicht) und Dauerhaftigkeit (Gespeichertes bleibt erhalten).

**Aggregatfunktion (Gruppenfunktion)**
: Eine Funktion wie `COUNT`, `SUM`, `AVG`, `MIN` oder `MAX`, die viele Zeilen zu einem Wert zusammenfasst. Mit `GROUP BY` wird sie je Gruppe ausgewertet; `NULL`-Werte übergeht sie (außer `COUNT(*)`).

**Alias**
: Ein kurzer Ersatzname für eine Tabelle oder eine Ergebnisspalte innerhalb einer Abfrage (`FROM ma x`, `gehalt * 12 AS jahresgehalt`). Bei Tabellen heißt er im Lehrbrief auch Tupelvariable; er wird u. a. beim Selbstverbund gebraucht, um die beiden Rollen derselben Tabelle zu unterscheiden.

**Amalgamation (SQLite)**
: Die gesamte SQLite-Bibliothek als eine einzige C-Quelldatei (`sqlite3.c`) mit der zugehörigen Header-Datei (`sqlite3.h`). Man legt beide ins eigene Projekt und übersetzt sie zusammen mit dem Programm, ohne etwas zu installieren.

**Anforderungsanalyse**
: Erste Phase des Datenbankentwurfs: informelles Erfassen und
Dokumentieren, welche Daten gespeichert werden müssen und wer wie darauf
zugreifen soll.

**Asynchrone Kommunikation**
: Ein Auftrag wird nur angestoßen, das Ergebnis kommt später. Eine SPS ruft die Methoden des TwinCAT Database Server in jedem Zyklus erneut auf, bis die Antwort da ist, statt im Zyklus zu warten. Eine Schrittkette merkt sich dabei, welcher Auftrag gerade läuft.

**Attribut**
: Eigenschaft eines Entity-Typs oder Beziehungstyps, die für jedes
Entity bzw. jede Beziehung einen konkreten Wert annehmen kann (z. B.
Bezeichnung, Datum).

**Aufbewahrungsfrist (Retention)**
: Die Zeit, nach der eine Zeitreihendatenbank alte Daten automatisch löscht. Oft werden Rohdaten vorher zu Kennwerten verdichtet (Downsampling).

**Authentifizierung**
: Der Nachweis, wer ein Nutzer ist, z. B. durch Login und Passwort. Sie ist die Voraussetzung für die Autorisierung.

**Autorisierung**
: Die Entscheidung, was ein (bereits angemeldeter) Nutzer tun darf. In einer Datenbank wird sie über Rechte geregelt, die an Rollen vergeben werden.

## B

**BASE**
: Gegenstück zu ACID bei vielen NoSQL-Systemen: grundsätzlich verfügbar, ohne feste Zustandsgarantie und nur „irgendwann konsistent“ (Eventual Consistency). Der Preis für Geschwindigkeit und Verteilung auf viele Rechner.

**Batch (GO)**
: Ein zusammengehörender Block von SQL-Anweisungen, der gemeinsam an den Server geschickt wird. In SSMS trennt das Kommando `GO` ein Skript in mehrere Batches; es ist kein SQL-Befehl.

**Benutzer (Datenbank-Benutzer)**
: Ein Konto innerhalb einer Datenbank, das mit einem Login des Servers verknüpft ist. Erst als Benutzer kann man in der Datenbank Rechte besitzen, direkt oder über Rollen.

**Besitzverkettung (Ownership Chaining)**
: Gehören eine Prozedur und die Tabellen, die sie verwendet, demselben Besitzer, prüft SQL Server beim Ausführen nur das Recht auf die Prozedur. Ein Nutzer mit `EXECUTE` kann so über die Prozedur schreiben, ohne selbst Rechte auf die Tabellen zu haben.

**Beziehungsattribut**
: Ein Attribut, das nicht zu einem Entity-Typ, sondern zu einem
Beziehungstyp selbst gehört, weil die Information nur im Kontext der
Beziehung sinnvoll ist.

**Beziehungstyp**
: Die Menge aller gleichartigen Beziehungen (Relationships) zwischen
Objekten zweier — oder desselben — Entity-Typen; im ER-Diagramm als
Raute dargestellt.

## C

**CAP-Theorem**
: Aussage zu verteilten Datenbanken: Fällt die Verbindung zwischen den Rechnern aus, kann das System nicht zugleich Konsistenz (alle sehen denselben Stand) und Verfügbarkeit (jede Anfrage wird beantwortet) garantieren.

**CHECK-Constraint**
: Ein Constraint, der festlegt, welche Werte eine Spalte annehmen darf (z. B. ein Wertebereich oder eine Liste erlaubter Texte); die Datenbank lehnt jeden Wert außerhalb ab.

**Chen-Notation**
: Grafische Notation für ER-Diagramme (nach Peter Chen), bei der
Kardinalitäten nur als Obergrenze (1, N, M) angegeben werden, nicht als
Untergrenze.

**Condition Monitoring**
: Zustandsüberwachung einer Anlage anhand von Messdaten, mit dem Ziel, vor einem Ausfall zu warnen. Im Kurs: Alarm auf das gleitende Mittel der Heizdauer statt auf den Einzelwert.

**Constraint**
: Eine vom Datenbanksystem durchgesetzte Regel für die gespeicherten Daten, z. B. `NOT NULL`, `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `CHECK` oder `DEFAULT`. Constraints lehnen regelwidrige Datenänderungen selbstständig ab, unabhängig davon, welches Programm sie auslöst.

## D

**Denormalisierung (bewusster Verzicht auf Normalform)**
: Die bewusste Entscheidung, eine Relation trotz erkannter Redundanz
nicht (vollständig) zu normalisieren bzw. zusätzlich abgeleitete
(aus anderen Daten berechenbare) Werte zu speichern — meist aus
pragmatischen Gründen wie Lese-Performance. Anders als eine
Normalform-Verletzung ist das eine begründete Entwurfsentscheidung,
kein handwerklicher Fehler.

**Dateiansatz**
: Verwaltung von Massendaten direkt in einzelnen Dateien ohne DBMS;
Ausgangspunkt für die Motivation, warum Datenbanksysteme benötigt
werden.

**Datenbank**
: Eine logisch zusammenhängende Sammlung von Daten, die einen Ausschnitt
der realen Welt beschreibt und von einer Gruppe von Nutzern für einen
bestimmten Zweck verwendet wird — der fachliche/konzeptionelle Begriff,
im Alltag oft synonym mit "Datenbanksystem" verwendet.

**Datenbankmanagementsystem (DBMS)**
: Die Software, die den kontrollierten, koordinierten Zugriff mehrerer
Nutzer auf die Datenbasis ermöglicht.

**Datenbanksystem**
: Die technische Realisierung einer Datenbank, bestehend aus der
Datenbasis und dem Datenbankmanagementsystem (DBMS).

**Datenbasis**
: Die eigentlich gespeicherten Daten innerhalb eines Datenbanksystems,
ohne die verwaltende Software.

**Datendefinition**
: Letzte Phase des Datenbankentwurfs: die konkrete Umsetzung des
logischen Schemas in Datenstrukturen einer Datenbanksprache (z. B. SQL).

**Datensatz**
: Eine einzelne Zeile einer Relation; repräsentiert ein konkretes
Objekt der Anwendungswelt mit einem Wert für jedes Attribut der
Relation.

**Datentyp**
: Legt in SQL fest, welche Art von Werten eine Spalte aufnimmt (z. B. Ganzzahl, Dezimalzahl mit festen Stellen, Text bis zu einer Maximallänge, Datum); er ist die konkrete Umsetzung des Wertebereichs aus dem Relationenschema.

**Datenunabhängigkeit**
: Eigenschaft der Drei-Ebenen-Schema-Architektur: Eine Ebene (z. B. die
physische Speicherung) lässt sich ändern, ohne die anderen Ebenen (z. B.
Anwendungen) anpassen zu müssen.

**DCL (Data Control Language)**
: Der Teil von SQL, der Zugriffsrechte vergibt und entzieht (`GRANT`, `DENY`, `REVOKE`).

**DDL (Data Definition Language)**
: Der Teil von SQL, mit dem Strukturen angelegt, verändert und gelöscht werden (`CREATE`, `ALTER`, `DROP`) — im Unterschied zu Anweisungen, die Daten abfragen oder ändern.

**DEFAULT-Wert**
: Ein Wert, den die Datenbank automatisch einträgt, wenn beim Einfügen eines Datensatzes für eine Spalte nichts angegeben wird.

**DENY**
: SQL-Anweisung, die ein Recht ausdrücklich verbietet. Ein `DENY` ist stärker als jedes `GRANT`, auch wenn dieses über eine andere Rolle kommt.

**DISTINCT**
: Schlüsselwort in der `SELECT`-Zeile, das doppelte Zeilen aus dem Ergebnis entfernt. Es bezieht sich immer auf die gesamte Ergebniszeile, nicht nur auf die erste Spalte.

**DML (Data Manipulation Language)**
: Der Teil von SQL, mit dem Daten geändert werden: `INSERT` (einfügen), `UPDATE` (ändern) und `DELETE` (löschen). Jede Anweisung wirkt auf genau eine Tabelle.

**Dokumentdatenbank**
: NoSQL-Datenbank, die zusammengehörige Daten als verschachteltes Dokument (meist JSON) ablegt. Geeignet für Daten mit wechselndem Aufbau, ein `JOIN` entfällt.

**Drei-Ebenen-Schema-Architektur**
: Aufteilung eines Datenbanksystems in externe Ebene (Sichten je
Nutzergruppe), logische Ebene (ein Schema für alle gespeicherten Daten)
und interne Ebene (physische Speicherung), um Datenunabhängigkeit zu
erreichen.

## E

**Eingebettete Datenbank**
: Eine Datenbank, die kein eigener Server ist, sondern als Bibliothek in dem Programm läuft, das sie benutzt (z. B. SQLite). Das Programm greift direkt auf die Datenbankdatei zu; es gibt keine Anmeldung und keine Verbindung über das Netzwerk.

**Entity**
: Ein einzelnes, konkretes Objekt der Anwendungswelt, über das Daten
gespeichert werden (z. B. eine bestimmte Maschine).

**Entity-/Schlüsselintegrität**
: Die vom Datenbanksystem überwachte Eigenschaft, dass keine zwei
Datensätze einer Relation in den Werten ihres Primärschlüssels
übereinstimmen dürfen.

**Entity-Typ**
: Die Schablone bzw. Menge aller gleichartigen Entities mit denselben
Attributen; im ER-Diagramm als Rechteck dargestellt.

**ER-Diagramm**
: Das grafische Ergebnis der konzeptuellen Datenmodellierung: eine
Darstellung aller relevanten Entity-Typen, Beziehungstypen und Attribute
einer Anwendungswelt.

**Erhaltung der Informationskapazität**
: Eigenschaft einer Schema-Transformation, bei der das logische
(relationale) Schema genau dieselben Datenbankzustände zulässt wie das
konzeptuelle (ER-)Schema — nicht mehr und nicht weniger. Bei den
Standard-Transformationsregeln ist dies nicht immer der Fall, da
Untergrenzen (Mindestteilnahmen) dabei verloren gehen können.

**ER-Modell (Entity-Relationship-Modell, ERM)**
: Ein grafischer, technikferner Formalismus für den konzeptuellen
Datenbankentwurf mit den Grundkonzepten Entity, Relationship und
Attribut.

## F

**Fehlerbild**
: Ein typisches Muster, nach dem eine syntaktisch korrekte Abfrage trotzdem ein falsches Ergebnis liefert (z. B. fehlende Verknüpfungsbedingung, Duplikate durch den Verbund, `AND`/`OR` ohne Klammern). Die gesammelten Fehlerbilder stehen im Fehlerbildkatalog auf der Info-Seite.

**Feld (Zeitreihe)**
: Der eigentliche Messwert eines Datenpunkts in InfluxDB, zum Beispiel `heizdauer_s=4.12`. Felder sind nicht indiziert und haben einen festen Datentyp.

**Flux**
: Abfragesprache von InfluxDB 2. Eine Auswertung ist eine Kette von Schritten, die mit `|>` verbunden sind, zum Beispiel `filter`, `tail` und `movingAverage`.

**Fremdschlüssel (FK)**
: Ein Attribut (oder eine Attributkombination) einer Relation, das den
Schlüssel einer anderen — oder derselben — Relation referenziert und
damit eine Beziehung zwischen Datensätzen abbildet.

**Fremdschlüsselintegrität**
: Die vom Datenbanksystem überwachte Eigenschaft, dass zu jedem
Fremdschlüsselwert ein passender Datensatz mit demselben Schlüsselwert
in der referenzierten Relation existieren muss.

**Funktionale Abhängigkeit**
: Ein Zusammenhang zwischen zwei Attributen einer Relation, bei dem der
Wert des einen Attributs den Wert des anderen eindeutig festlegt — zwei
Datensätze mit gleichem Wert im ersten Attribut müssen dann auch im
zweiten Attribut übereinstimmen.

## G

**Generalisierung**
: Die Sichtweise, bei der aus mehreren speziellen Entity-Typen ein
gemeinsamer, allgemeinerer Entity-Typ (Supertyp) gebildet wird — die
gedanklich umgekehrte Blickrichtung zur Spezialisierung, beschreibt aber
dieselbe Struktur.

**Gespeicherte Prozedur (Stored Procedure)**
: Ein Programm, das mit Namen in der Datenbank liegt und mehrere Schritte ausführt. Man übergibt ihm Werte (Parameter) und ruft es ausdrücklich auf, in SQL Server mit `EXEC`. Mit dem Recht `EXECUTE` kann man Nutzern erlauben, nur die Prozedur aufzurufen, statt direkt auf die Tabellen zuzugreifen.

**Gleitendes Mittel**
: Mittelwert über die jeweils letzten n Werte einer Reihe. Glättet Ausreißer und zeigt Trends. In SQL Server als Fensterfunktion `AVG() OVER (…)`, in Flux als `movingAverage()`.

**GRANT**
: SQL-Anweisung, die einem Benutzer oder einer Rolle ein Recht erteilt, z. B. `GRANT SELECT ON abt TO r_controlling`.

**GROUP BY**
: SQL-Klausel, die Zeilen mit gleichen Werten in den angegebenen Spalten zu Gruppen zusammenfasst, damit eine Gruppenfunktion je Gruppe ausgewertet werden kann. In SQL Server müssen alle nicht aggregierten Spalten der Auswahlliste auch dort stehen.

## H

**HAVING**
: SQL-Klausel, die nach dem Gruppieren Gruppen auswählt (im Gegensatz zu `WHERE`, das einzelne Zeilen vor dem Gruppieren auswählt). Sie darf Gruppenfunktionen enthalten.

## I

**Identifizierende Beziehung**
: Die Beziehung zwischen einem abhängigen Entity-Typ und dem Entity-Typ,
über den er eindeutig identifiziert wird; im ER-Diagramm durch
Unterstreichen gekennzeichnet. Ein abhängiger Entity-Typ kann auch
mehrere identifizierende Beziehungen zu unterschiedlichen
Eigentümer-Entity-Typen gleichzeitig haben.

**IDENTITY**
: Eigenschaft einer Spalte in SQL Server, bei der das Datenbanksystem die Werte (meist aufsteigende Ganzzahlen) beim Einfügen selbst vergibt; typische Umsetzung eines Surrogatschlüssels.

**InfluxDB**
: Zeitreihendatenbank, die Messwerte mit Zeitstempel speichert, mit eigener Abfragesprache (Flux), Dashboards und Aufgaben, die regelmäßig laufen. Im Kurs mit dem Demonstrator verwendet.

**Informationssystem**
: Ein Softwaresystem zur Erfassung, Verarbeitung, Speicherung,
Auswertung und Anzeige von Informationen, i. d. R. mit
Benutzeroberfläche (z. B. ein Warenwirtschaftssystem).

**Inkonsistenz**
: Widersprüchliche Datenstände, die entstehen, wenn redundant
gespeicherte Daten bei einer Änderung nicht überall synchron
aktualisiert werden.

**Instanz (Datenbankinstanz)**
: Eine einzelne, eigenständig laufende Kopie eines
Datenbankmanagementsystems auf einem Rechner, die ihre eigenen
Datenbanken (z. B. die Systemdatenbanken) verwaltet und über einen
eigenen Namen ansprechbar ist; ein Rechner kann mehrere Instanzen
parallel betreiben.

## K

**Kardinalität**
: Angabe, in welchem zahlenmäßigen Verhältnis (z. B. 1:N, N:M, 1:1)
Objekte zweier Entity-Typen an einem Beziehungstyp teilnehmen dürfen.

**Konzeptueller Datenbankentwurf**
: Zweite Phase des Datenbankentwurfs: Erstellung eines technikfernen,
grafischen Modells (i. d. R. ein ER-Modell) als Diskussionsgrundlage mit
dem Anwender.

## L

**Kreuzprodukt**
: Die Kombination jeder Zeile einer Tabelle mit jeder Zeile einer anderen. Es entsteht, wenn im `FROM`-Teil mehrere Tabellen stehen und keine Verknüpfungsbedingung angegeben ist; die Ergebnismenge ist dann meist unsinnig groß.

**LEFT JOIN (äußerer Verbund)**
: Ein Verbund, der alle Zeilen der linken Tabelle behält, auch wenn es in der rechten Tabelle keinen passenden Partner gibt. Die Spalten der rechten Tabelle enthalten dann `NULL`. So erscheint z. B. eine Lektion ohne Vokabeln trotzdem in der Liste, bei `COUNT(spalte)` mit dem Wert 0.

**Line Protocol**
: Textformat, in dem InfluxDB Daten entgegennimmt: eine Zeile je Datenpunkt aus Messung, Tags, Feldern und Zeitstempel.

**Login**
: Eine Anmeldung auf Serverebene (Name und Passwort bzw. Windows-Konto). Ein Login wird in einer Datenbank mit einem Benutzer verknüpft.

**Logischer Datenbankentwurf** 
: Dritte Phase des Datenbankentwurfs: Überführung des konzeptuellen
Schemas in ein logisches Schema, i. d. R. das Relationenmodell.

## M

**Mehrbenutzerbetrieb**
: Gleichzeitiger Zugriff mehrerer Nutzer auf denselben Datenbestand; ein
Datenbanksystem koordiniert diesen Zugriff, ein reiner Dateiansatz kann
das kaum.

**Messung (Zeitreihe)**
: In InfluxDB die Art der Daten, vergleichbar mit einem Tabellennamen, zum Beispiel `heizvorgang`.

**Minimale Rechte (Prinzip)**
: Jeder Nutzer bekommt nur die Rechte, die er für seine Aufgabe braucht. Das begrenzt den Schaden bei Fehlern oder gestohlenen Zugangsdaten.

## N

**Nichtschlüsselattribut**
: Ein Attribut einer Relation, das nicht Teil eines Schlüsselkandidaten
ist.

**Normalform**
: Eines von mehreren aufeinander aufbauenden, prüfbaren Kriterien für
die Qualität eines Relationenschemas. Die erste Normalform verlangt
atomare Wertebereiche, die zweite verlangt, dass kein Nichtschlüsselattribut 
nur von einem Teil eines zusammengesetzten Schlüssels abhängt,
und die dritte verlangt, dass kein Nichtschlüsselattribut nur indirekt
(transitiv) über ein anderes Nichtschlüsselattribut vom Schlüssel
abhängt.

**Normalisierung**
: Die schrittweise Prüfung eines Relationenschemas auf Verletzung der
Normalformen und die Beseitigung gefundener Verletzungen durch
Zerlegung in mehrere Relationen, mit dem Ziel, unerwünschte Redundanz
zu vermeiden.

**NoSQL**
: Sammelbegriff für Datenbanken, die nicht dem relationalen Modell folgen (Key-Value, Dokument, Spalten, Graph, Zeitreihe). Es gibt keinen einheitlichen Standard und keine gemeinsame Abfragesprache.

**NULL-Wert**
: Kennzeichnet im Relationenmodell, dass ein optionales Attribut für
einen bestimmten Datensatz keinen Wert hat.

## P

**Platzhalter (Wildcard)**
: Zeichen in einem `LIKE`-Muster, das für unbekannte Zeichen steht: `_` für genau ein beliebiges Zeichen, `%` für beliebig viele (auch null) Zeichen.

**PLCopen XML**
: Herstellerübergreifendes Austauschformat für SPS-Programme. In TwinCAT lassen sich damit Bausteine, Strukturen und Variablenlisten exportieren und in ein anderes Projekt importieren.

**Polyglot Persistence**
: Mehrere Speicherformen nebeneinander, je Datenart die passende, zum Beispiel Aufträge in SQL Server und Messreihen in einer Zeitreihendatenbank.

**PRAGMA**
: Ein SQLite-Befehl, der Einstellungen der Datenbankverbindung abfragt oder ändert, z. B. `PRAGMA foreign_keys = ON;`. Die Einstellung gilt nur für die aktuelle Verbindung und muss nach jedem Öffnen neu gesetzt werden.

**Prepared Statement (vorbereitete Anweisung, Parameterbindung)**
: Ein SQL-Text, der einmal an die Datenbank übergeben (vorbereitet) wird und Platzhalter `?` für Werte enthält. Die Werte werden danach getrennt gebunden (in SQLite mit `sqlite3_bind_*`) und nie als SQL gelesen. Das verhindert Fehler bei Sonderzeichen wie dem Apostroph und schützt vor SQL-Injection.

**Primärschlüssel (PK)**
: Der aus den Schlüsselkandidaten einer Relation für die Implementierung
ausgewählte Schlüssel; darf keine optionalen Attribute enthalten und
wird in der Notation mit PK gekennzeichnet.

**Pseudotabellen `inserted` und `deleted`**
: Zwei Tabellen, die SQL Server einem Trigger zur Verfügung stellt. `inserted` enthält die neuen Zustände der betroffenen Zeilen, `deleted` die alten. Bei `UPDATE` sind beide gefüllt, bei `INSERT` nur `inserted`, bei `DELETE` nur `deleted`.

**Pufferung**
: Zwischenspeichern von Daten, die gerade nicht an ihr Ziel gelangen, etwa bei einem Ausfall der Datenbankverbindung. Die Daten werden nachgeliefert, sobald das Ziel wieder erreichbar ist. Eine eindeutige Nummer je Datensatz verhindert dabei Duplikate.

**Punkt-Befehl (SQLite-Konsole)**
: Ein Befehl der Konsole `sqlite3`, der mit einem Punkt beginnt und kein Semikolon braucht, z. B. `.tables`, `.schema` oder `.quit`. Er gehört zur Konsole und ist kein SQL; ein Programm kann ihn nicht verwenden.

## R

**Projektion**
: Das Auswählen bestimmter Spalten einer Tabelle für das Ergebnis einer Abfrage. In SQL steht sie in der Auswahlliste hinter `SELECT`.

**Redundanz**
: Mehrfache, getrennte Speicherung derselben Information; typische
Ursache für Inkonsistenz.

**Rekursive Beziehung**
: Ein Beziehungstyp, bei dem beide beteiligten Seiten vom selben
Entity-Typ sind.

**Relation**
: Im Relationenmodell die formale Bezeichnung für eine Tabelle; stellt
eine konkrete Menge von Objekten der Anwendungswelt dar und wird durch
ein Relationenschema beschrieben.

**Relationale Datenbank**
: Eine Menge von Relationen, deren Konsistenz (u. a. Entity-/Schlüssel-
und Fremdschlüsselintegrität) von einem relationalen Datenbanksystem
überwacht wird.

**Relationenmodell**
: Das Datenmodell, in das ein konzeptuelles Schema beim logischen
Datenbankentwurf überführt wird — Standard zur Implementierung von
Datenbanken, da dem ER-Modell eine Sprachkomponente für Anfragen und
Änderungen fehlt.

**Relationenschema**
: Die Struktur-Beschreibung einer Relation: ein Name sowie eine Liste
von Attributen, jeweils mit Wertebereich und Angabe, ob das Attribut
optional ist.

**Relationship**
: Eine konkrete Beziehung zwischen zwei (oder mehr) Objekten der
Anwendungswelt; die Ausprägung eines Beziehungstyps.

**REVOKE**
: SQL-Anweisung, die eine frühere Vergabe zurücknimmt, ein `GRANT` ebenso wie ein `DENY`. Danach gilt weder Erlaubnis noch Verbot.

**Rollback (ROLLBACK)**
: SQL-Anweisung, die alle Änderungen einer offenen Transaktion zurücknimmt. In Tests sorgt sie dafür, dass die Daten nach dem Test wieder so sind wie vorher.

**Rolle (Datenbankrolle)**
: Ein Bündel von Rechten. Benutzer werden in eine Rolle aufgenommen und erhalten damit deren Rechte; ändert sich ein Recht, genügt eine Änderung an der Rolle.

**Rollenname**
: Optionale Beschriftung an der Verbindungslinie zwischen Entity-Typ und
Beziehungstyp, die die Rolle des Entity-Typs in dieser Beziehung
benennt; besonders hilfreich bei rekursiven Beziehungen.

**Rückgabecode (SQLite)**
: Jede Funktion der C-Schnittstelle von SQLite liefert eine Zahl, die über Erfolg oder Fehler Auskunft gibt. `SQLITE_OK` bedeutet Erfolg. Ein Programm muss den Code prüfen und bei einem Fehler mit `sqlite3_errmsg` den Klartext abfragen.

## S

**Schema-on-read**
: Die Datenbank speichert, was ankommt, und die Anwendung deutet die Daten erst beim Lesen. Flexibel, aber fehleranfälliger als Schema-on-write, bei dem die Datenbank beim Schreiben prüft.

**Schlüsselattribut**
: Ein Attribut (oder eine Kombination von Attributen) eines
Entity-Typs, dessen Wert(e) jedes Entity eindeutig identifizieren.

**Schlüsselkandidat**
: Eine minimale Menge von Attributen einer Relation, die jeden
Datensatz eindeutig identifiziert; eine Relation kann mehrere
Schlüsselkandidaten besitzen.

**Selbstverbund**
: Ein Verbund, bei dem eine Tabelle mit sich selbst verknüpft wird, z. B. Mitarbeiter mit ihren Vorgesetzten. Dafür steht die Tabelle zweimal im `FROM`-Teil, mit zwei verschiedenen Aliasen.

**Selektion**
: Das Auswählen bestimmter Zeilen einer Tabelle anhand einer Bedingung. In SQL steht sie im `WHERE`-Teil.

**Sicht (View)**
: Eine gespeicherte Abfrage, die sich wie eine Tabelle verwenden lässt. Sichten zeigen nur ausgewählte Spalten oder Zeilen und eignen sich, um sensible Daten gezielt freizugeben.

**Spezialisierung**
: Die Ableitung eines neuen, spezielleren Entity-Typs (Subtyp) aus einem
bereits bestehenden Entity-Typ (Supertyp); der Subtyp besitzt alle
Attribute und Beziehungen des Supertyps zusätzlich zu seinen eigenen.

**SQL (Structured Query Language)**
: Die standardisierte, mengenorientierte und deskriptive
Datenbanksprache zur Definition, Abfrage und Änderung von Daten in
relationalen Datenbanken.

**SQL Server Management Studio (SSMS)**
: Das grafische Administrations- und Abfragewerkzeug von Microsoft für
den SQL Server; wird getrennt vom Datenbankmanagementsystem selbst
installiert und dient u. a. dazu, sich mit einer Instanz zu verbinden
und SQL-Skripte auszuführen.

**SQLite**
: Eine eingebettete relationale Datenbank, die aus einer einzigen Datei besteht und als Bibliothek in Programme eingebunden wird. Sie kennt keine Benutzer und Rechte und keine gespeicherten Prozeduren und prüft Fremdschlüssel nur nach ausdrücklicher Aktivierung.

**STRICT-Tabelle (SQLite)**
: Eine mit `STRICT` angelegte SQLite-Tabelle, die den deklarierten Spaltentyp erzwingt (erlaubt sind `INTEGER`, `REAL`, `TEXT`, `BLOB` und `ANY`). Falsche Werte werden mit einem Fehler abgelehnt.

**Subtyp**
: Der speziellere Entity-Typ innerhalb einer Spezialisierung; jedes
seiner Objekte ist automatisch auch ein Objekt des zugehörigen
Supertyps, zusätzlich zu seinen eigenen Attributen.

**Supertyp**
: Der allgemeinere Entity-Typ innerhalb einer Spezialisierung, von dem
ein oder mehrere Subtypen abgeleitet werden.

**Surrogatschlüssel (künstlicher Schlüssel)**
: Ein eigens für die Implementierung ergänztes, meist numerisches
Schlüsselattribut einer Relation, das anstelle eines aus mehreren
Attributen zusammengesetzten Schlüssels zum Primärschlüssel erklärt
wird; der ursprüngliche Schlüssel bleibt dabei als Unique Key erhalten.

**Systemdatenbank**
: Eine der vom Datenbankmanagementsystem selbst zur Verwaltung
benötigten Datenbanken (bei SQL Server z. B. `master`, `tempdb`,
`model`, `msdb`), die bereits direkt nach der Installation vorhanden
sind, unabhängig von eigenen Anwendungsdatenbanken.

## T

**Tag (Zeitreihe)**
: Beschreibende Angabe an einem Datenpunkt in InfluxDB, immer Text, zum Beispiel `anlage=Testzelle`. Tags sind indiziert und eignen sich zum schnellen Filtern und Gruppieren.

**Testfall**
: Eine kleine, wiederholbare Prüfung: Sie bereitet etwas vor, führt eine Aktion aus und vergleicht das Ergebnis mit der Erwartung (bestanden oder fehlgeschlagen). Gute Testfälle prüfen auch Fehlerfälle, also dass etwas abgelehnt wird.

**Transaktion**
: Folge von Anweisungen, die als Einheit behandelt wird: Entweder werden alle Änderungen wirksam (`COMMIT`) oder keine (`ROLLBACK`). In SQL Server beginnt sie mit `BEGIN TRANSACTION`; mit `SET XACT_ABORT ON` wird sie bei jedem Fehler automatisch komplett zurückgerollt.

**Trigger**
: Ein Programm in der Datenbank, das automatisch ausgeführt wird, wenn sich Daten einer Tabelle durch `INSERT`, `UPDATE` oder `DELETE` ändern. In SQL Server läuft er einmal pro Anweisung für alle betroffenen Zeilen und kennt `AFTER` und `INSTEAD OF`. In SQLite läuft ein Trigger dagegen einmal pro betroffener Zeile und liest alte und neue Werte aus `OLD` und `NEW`.

**TwinCAT Database Server (TF6420)**
: Zusatzfunktion von Beckhoff, über die eine TwinCAT-SPS mit Datenbanken wie SQL Server arbeitet. Der Server läuft auf dem Steuerungsrechner und vermittelt zwischen SPS und Datenbank; die Verbindungsdaten werden mit einem eigenen Konfigurationswerkzeug hinterlegt. In der SPS stehen dafür Bausteine der Bibliothek `Tc3_Database` bereit, deren Aufrufe asynchron über mehrere Zyklen laufen.

**Typaffinität (SQLite)**
: Die Eigenschaft einer SQLite-Spalte, Werte in den vorgeschlagenen Typ umzuwandeln, wenn das möglich ist, und sie sonst unverändert zu speichern. Der angegebene Typ ist dadurch nur eine Empfehlung und kein Zwang.

## U

**UML-Notation**
: Eine an das ER-Modell angelehnte grafische Notation, die zusätzlich zu
Obergrenzen auch Untergrenzen für Kardinalitäten (Multiplizitäten)
ausdrücken kann.

**Unique Key (UK)**
: Ein Schlüsselkandidat einer Relation, der nicht als Primärschlüssel
gewählt wurde; kann im Gegensatz zum Primärschlüssel auch optionale
Attribute enthalten.

**Unteranfrage**
: Eine SELECT-Abfrage innerhalb einer anderen Abfrage, meist im `WHERE`- oder `HAVING`-Teil. Sie liefert einen einzelnen Wert oder eine Liste, mit der die äußere Abfrage vergleicht (z. B. mit `>` oder `IN`).

## V

**Verbund (Join)**
: Das Zusammenführen von Zeilen aus mehreren Tabellen anhand einer Verknüpfungsbedingung, meist Fremdschlüssel = Primärschlüssel. In SQL entweder mit mehreren Tabellen im `FROM`-Teil und der Bedingung im `WHERE`, oder mit `INNER JOIN … ON`.

**Verriegelung**
: Bedingung in der Steuerung, die einen Ablauf nur zulässt, wenn eine Voraussetzung erfüllt ist. Beispiel: Ein neuer Durchlauf startet nur, wenn die Datenbankverbindung steht.

## W

**Wertebereich (Domäne)**
: Die Menge der für ein Attribut zulässigen Werte. Im Relationenmodell
sind nur atomare Wertebereiche zulässig (z. B. Zahlen, Zeichenketten,
Datumswerte) — Wertebereiche für Mengen oder Listen sind nicht erlaubt.

**Werteausdruck**
: Eine Berechnung mit Spalten, Konstanten und Funktionen, z. B. `gehalt * 12`, die in der Auswahlliste oder in einer Bedingung stehen darf. Das Ergebnis wird nicht in der Tabelle gespeichert.

**Windows-Authentifizierung**
: Ein Anmeldeverfahren, bei dem sich Nutzer mit ihrem bereits
bestehenden Windows-Benutzerkonto bei einer Datenbankinstanz anmelden,
ohne einen separaten Datenbank-Benutzernamen und ein eigenes Passwort
einzugeben.

## Z

**Zeitreihendatenbank**
: Datenbank, die auf Messwerte mit Zeitstempel spezialisiert ist: schnelles Anhängen, komprimierte Ablage, Funktionen für Zeitfenster und Trends, automatisches Löschen oder Verdichten alter Daten.
