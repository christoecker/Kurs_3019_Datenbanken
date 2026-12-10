// Termin 7 - Code-Stand nach Schritt 4.1 (kurs-04-1-lesen)
// Abschnitte fuer die Kurswebseite; die Marker-Zeilen werden beim Einbinden entfernt.

// --8<-- [start:ST_MaxNr-dekl]
// Ergebniszeile der Abfrage
//   SELECT ISNULL(MAX(sps_lfd_nr), 0) AS max_nr FROM V_DURCHLAUF_NR
// Je Spalte des Ergebnisses ein Element in derselben Reihenfolge,
// Datentyp passend zur Spalte (INT -> DINT).
{attribute 'pack_mode' := '1'}
TYPE ST_MaxNr :
STRUCT
	nMaxNr	: DINT;		// max_nr
END_STRUCT
END_TYPE
// --8<-- [end:ST_MaxNr-dekl]

// --8<-- [start:FB_Datenbank-dekl]
// Datenbankanbindung ueber den TwinCAT Database Server (TF6420).
// - Verbindung auf- und abbauen, Status fuer eine LED
// - nach dem Verbinden: hoechste bereits vergebene sps_lfd_nr lesen
// Die Methoden des Database Servers arbeiten asynchron: Sie liefern
// erst nach einigen Zyklen TRUE, danach wird bError ausgewertet.
FUNCTION_BLOCK FB_Datenbank
VAR_INPUT
	bVerbinden			: BOOL;				// TRUE = Verbindung aufbauen/halten, FALSE = trennen
	bBlinkLangsam		: BOOL;				// Blinktakte fuer bLed
	bBlinkSchnell		: BOOL;
END_VAR
VAR_OUTPUT
	bVerbunden			: BOOL;				// TRUE, solange die Verbindung steht
	bLed				: BOOL;				// aus: getrennt | langsam: Auf-/Abbau | an: verbunden | schnell: Fehler
	sMeldung			: STRING(255);		// Status bzw. Fehlertext vom Database Server
	nLetzteNr			: DINT;				// zuletzt vergebene sps_lfd_nr
END_VAR
VAR
	fbSqlDatenbank		: FB_SQLDatabaseEvt(sNetID := '', tTimeout := T#5S);
	fbSqlBefehl			: FB_SQLCommandEvt(sNetID := '', tTimeout := T#5S);
	fbSqlErgebnis		: FB_SQLResultEvt(sNetID := '', tTimeout := T#5S);
	nSchritt			: INT;		// 0 getrennt, 10..13 verbinden und Nummer lesen,
									// 20 verbunden, 30 trennen,
									// 90 Fehlertext holen, 98 aufraeumen, 99 Fehler
	nFehlerQuelle		: INT;		// 1 Datenbank, 2 Befehl, 3 Ergebnis

	stMaxNr				: ST_MaxNr;			// Ergebnis der Abfrage nach der hoechsten Nummer
	sSql				: STRING(255);		// SQL-Text fuer den Database Server
END_VAR
// --8<-- [end:FB_Datenbank-dekl]

// --8<-- [start:FB_Datenbank-impl]
// =====================================================================
// 1. Schrittkette
// =====================================================================
CASE nSchritt OF

	0:	// getrennt, warten auf bVerbinden
		IF bVerbinden THEN
			sMeldung := 'Verbindung wird aufgebaut ...';
			nSchritt := 10;
		END_IF

	10:	// Verbindung aufbauen
		IF fbSqlDatenbank.Connect(hDBID := GVL_Param.N_DB_ID) THEN
			IF fbSqlDatenbank.bError THEN
				nFehlerQuelle := 1;
				nSchritt := 90;
			ELSE
				nSchritt := 11;
			END_IF
		END_IF

	11:	// Befehlsbaustein an die Verbindung koppeln
		IF fbSqlDatenbank.CreateCmd(ADR(fbSqlBefehl)) THEN
			IF fbSqlDatenbank.bError THEN
				nFehlerQuelle := 1;
				nSchritt := 90;
			ELSE
				nSchritt := 12;
			END_IF
		END_IF

	12:	// hoechste bereits vergebene Nummer abfragen
		sSql := 'SELECT ISNULL(MAX(sps_lfd_nr), 0) AS max_nr FROM V_DURCHLAUF_NR';
		IF fbSqlBefehl.ExecuteDataReturn(ADR(sSql), SIZEOF(sSql), ADR(fbSqlErgebnis)) THEN
			IF fbSqlBefehl.bError THEN
				nFehlerQuelle := 2;
				nSchritt := 90;
			ELSE
				nSchritt := 13;
			END_IF
		END_IF

	13:	// Ergebniszeile in stMaxNr einlesen
		IF fbSqlErgebnis.Read(0, 1, ADR(stMaxNr), SIZEOF(stMaxNr), FALSE, TRUE) THEN
			IF fbSqlErgebnis.bError THEN
				nFehlerQuelle := 3;
				nSchritt := 90;
			ELSE
				nLetzteNr := stMaxNr.nMaxNr;
				sMeldung := CONCAT('Verbunden, letzte Nr. ', DINT_TO_STRING(nLetzteNr));
				nSchritt := 20;
			END_IF
		END_IF

	20:	// verbunden, warten bis bVerbinden = FALSE
		IF NOT bVerbinden THEN
			sMeldung := 'Verbindung wird getrennt ...';
			nSchritt := 30;
		END_IF

	30:	// Verbindung trennen
		IF fbSqlDatenbank.Disconnect() THEN
			IF fbSqlDatenbank.bError THEN
				nFehlerQuelle := 1;
				nSchritt := 90;
			ELSE
				sMeldung := 'Getrennt';
				nSchritt := 0;
			END_IF
		END_IF

	90:	// Fehlertext vom Baustein holen, der den Fehler gemeldet hat (1031 = Deutsch)
		CASE nFehlerQuelle OF
			2:		IF fbSqlBefehl.ipTcResult.RequestEventText(1031, sMeldung, SIZEOF(sMeldung)) THEN
						nSchritt := 99;
					END_IF
			3:		IF fbSqlErgebnis.ipTcResult.RequestEventText(1031, sMeldung, SIZEOF(sMeldung)) THEN
						nSchritt := 99;
					END_IF
		ELSE
			IF fbSqlDatenbank.ipTcResult.RequestEventText(1031, sMeldung, SIZEOF(sMeldung)) THEN
				nSchritt := 99;
			END_IF
		END_CASE

	98:	// nach Fehler aufraeumen: Verbindung trennen, Ergebnis egal
		IF fbSqlDatenbank.Disconnect() THEN
			sMeldung := 'Getrennt';
			nSchritt := 0;
		END_IF

	99:	// Fehler, quittieren mit bVerbinden = FALSE
		IF NOT bVerbinden THEN
			nSchritt := 98;
		END_IF

END_CASE

// =====================================================================
// 2. Ausgaenge
// =====================================================================
bVerbunden := (nSchritt = 20);

CASE nSchritt OF
	0:			bLed := FALSE;
	20:			bLed := TRUE;
	90, 99:		bLed := bBlinkSchnell;
ELSE
	bLed := bBlinkLangsam;
END_CASE
// --8<-- [end:FB_Datenbank-impl]

