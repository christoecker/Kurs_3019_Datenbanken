// Termin 7 - Code-Stand nach Schritt 4.3 (kurs-04-3-details)
// Abschnitte fuer die Kurswebseite; die Marker-Zeilen werden beim Einbinden entfernt.

// --8<-- [start:GVL_Param-dekl]
{attribute 'qualified_only'}
VAR_GLOBAL CONSTANT
	// Hardware-Skalierung: am Rack pruefen und ggf. anpassen
	F_GEWICHT_FAKTOR		: REAL := 1.0;		// g je Digit von GVL.nWeight (EL3356)
	F_TEMP_FAKTOR			: REAL := 0.00305183;		// Grad C je Digit von GVL.nTemperature (EL3204)
	F_TEMP_OFFSET			: REAL := -0.0002525;
	N_HEIZLEISTUNG_EIN		: UINT := 32767;	// Ausgabewert Lampe an (EL4002, 10 V)
	N_GESCHW_NENN			: INT  := 10000;	// Bandgeschwindigkeit bei Poti R10 auf Maximum (EL7037)
	N_TEMP_WERTE_MAX		: INT  := 50;		// Groesse des Temperaturpuffers (10 s / 200 ms)

	// Datenbank: ID der Datenbankkonfiguration im TF6420 Configurator
	N_DB_ID					: UDINT := 1;
	N_SQL_LAENGE			: UDINT := 4000;	// max. Laenge eines SQL-Textes (Zeichen)
END_VAR

// Prozessparameter: bewusst als Variablen, damit sie spaeter aus einer
// Datenbanktabelle (Prozessparameter) gelesen werden koennen
VAR_GLOBAL
	fGewichtSchwelle		: REAL := 5.0;		// g, Werkstueck erkannt / entnommen
	fTempFreigabe			: REAL := 32.0;		// Grad C, Heizen nur unterhalb dieser Temperatur freigeben
	fTempZiel				: REAL := 35.0;		// Grad C, Heizen beendet
	tTimeoutWiegen			: TIME := T#5S;
	tTimeoutZufuhr			: TIME := T#10S;
	tTimeoutHeizen			: TIME := T#10S;
	tTimeoutAbtransport		: TIME := T#5S;
	tAbtastung				: TIME := T#200MS;	// Abtastzeit Temperaturverlauf
	tWiegenMin				: TIME := T#300MS;	// Steady State erst nach dieser Zeit auswerten
	tTasterInit				: TIME := T#3S;		// Taster 1 halten in Schritt 1 -> INIT
	tTaraImpuls				: TIME := T#500MS;	// Dauer des Tara-Signals
END_VAR
// --8<-- [end:GVL_Param-dekl]

// --8<-- [start:FB_Datenbank-dekl]
// Datenbankanbindung ueber den TwinCAT Database Server (TF6420).
// - Verbindung auf- und abbauen, Status fuer eine LED
// - nach dem Verbinden: hoechste bereits vergebene sps_lfd_nr lesen
// - je beendetem Durchlauf Kopfzeile (DURCHLAUF) und Detailzeilen
//   (WIEGUNG, TRANSPORT, HEIZVORGANG) in EINER Transaktion schreiben;
//   den SQL-Text baut die Methode SqlAufbauen zusammen
// Endet ein Durchlauf ohne Verbindung, wird er verworfen (nur gezaehlt).
// Die Methoden des Database Servers arbeiten asynchron: Sie liefern
// erst nach einigen Zyklen TRUE, danach wird bError ausgewertet.
FUNCTION_BLOCK FB_Datenbank
VAR_INPUT
	bVerbinden			: BOOL;				// TRUE = Verbindung aufbauen/halten, FALSE = trennen
	bDurchlaufFertig	: BOOL;				// Impuls aus FB_Prozess: Durchlauf beendet
	stDurchlauf			: ST_Durchlauf;		// Daten des beendeten Durchlaufs
	bBlinkLangsam		: BOOL;				// Blinktakte fuer bLed
	bBlinkSchnell		: BOOL;
END_VAR
VAR_OUTPUT
	bVerbunden			: BOOL;				// TRUE, solange die Verbindung steht
	bLed				: BOOL;				// aus: getrennt | langsam: Auf-/Abbau | an: verbunden | schnell: Fehler
	sMeldung			: STRING(255);		// Status bzw. Fehlertext vom Database Server
	nLetzteNr			: DINT;				// zuletzt vergebene sps_lfd_nr
	nGeschrieben		: UDINT;			// erfolgreich geschriebene Durchlaeufe
	nVerworfen			: UDINT;			// Durchlaeufe, die nicht geschrieben werden konnten
END_VAR
VAR
	fbSqlDatenbank		: FB_SQLDatabaseEvt(sNetID := '', tTimeout := T#5S);
	fbSqlBefehl			: FB_SQLCommandEvt(sNetID := '', tTimeout := T#5S);
	fbSqlErgebnis		: FB_SQLResultEvt(sNetID := '', tTimeout := T#5S);
	nSchritt			: INT;		// 0 getrennt, 10..13 verbinden und Nummer lesen,
									// 20 verbunden, 21 schreiben, 30 trennen,
									// 90 Fehlertext holen, 98 aufraeumen, 99 Fehler
	nFehlerQuelle		: INT;		// 1 Datenbank, 2 Befehl, 3 Ergebnis

	stMaxNr				: ST_MaxNr;			// Ergebnis der Abfrage nach der hoechsten Nummer
	bAuftrag			: BOOL;				// ein Durchlauf wartet aufs Schreiben
	stAuftrag			: ST_Durchlauf;		// Kopie des zu schreibenden Durchlaufs
	nNeueNr				: DINT;
	// SQL-Text: laenger als 255 Zeichen, daher eigene Methode Anhaengen statt CONCAT
	sSql				: STRING(GVL_Param.N_SQL_LAENGE);
	nSqlLaenge			: UDINT;			// aktuelle Laenge von sSql
	bSqlZuLang			: BOOL;				// TRUE, wenn ein Teil nicht mehr hineinpasste
END_VAR
// --8<-- [end:FB_Datenbank-dekl]

// --8<-- [start:FB_Datenbank-impl]
// =====================================================================
// 1. Beendeten Durchlauf uebernehmen
// =====================================================================
IF bDurchlaufFertig THEN
	IF (nSchritt = 20) AND NOT bAuftrag THEN
		stAuftrag := stDurchlauf;
		bAuftrag := TRUE;
	ELSE
		nVerworfen := nVerworfen + 1;
		sMeldung := 'Durchlauf verworfen (keine Verbindung)';
	END_IF
END_IF

// =====================================================================
// 2. Schrittkette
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

	20:	// verbunden: schreiben, sobald ein Durchlauf vorliegt
		IF NOT bVerbinden THEN
			sMeldung := 'Verbindung wird getrennt ...';
			nSchritt := 30;
		ELSIF bAuftrag THEN
			nNeueNr := nLetzteNr + 1;
			SqlAufbauen();
			IF bSqlZuLang THEN
				bAuftrag := FALSE;
				nVerworfen := nVerworfen + 1;
				sMeldung := 'Durchlauf verworfen (SQL-Text zu lang)';
			ELSE
				nSchritt := 21;
			END_IF
		END_IF

	21:	// SQL-Text (alle INSERTs) ausfuehren
		IF fbSqlBefehl.Execute(ADR(sSql), SIZEOF(sSql)) THEN
			bAuftrag := FALSE;
			IF fbSqlBefehl.bError THEN
				nVerworfen := nVerworfen + 1;
				nFehlerQuelle := 2;
				nSchritt := 90;
			ELSE
				nLetzteNr := nNeueNr;
				nGeschrieben := nGeschrieben + 1;
				sMeldung := CONCAT('Geschrieben: Nr. ', DINT_TO_STRING(nLetzteNr));
				nSchritt := 20;
			END_IF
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
// 3. Ausgaenge
// =====================================================================
bVerbunden := (nSchritt = 20) OR (nSchritt = 21);

CASE nSchritt OF
	0:			bLed := FALSE;
	20, 21:		bLed := TRUE;
	90, 99:		bLed := bBlinkSchnell;
ELSE
	bLed := bBlinkLangsam;
END_CASE
// --8<-- [end:FB_Datenbank-impl]

// --8<-- [start:FB_Datenbank-Anhaengen-dekl]
// Haengt sTeil an sSql an. CONCAT kann nur bis 255 Zeichen, deshalb wird
// hier direkt in den Speicher von sSql kopiert (inkl. abschliessender 0).
// Passt der Teil nicht mehr hinein, wird bSqlZuLang gesetzt.
METHOD PRIVATE Anhaengen
VAR_INPUT
	sTeil		: STRING(255);
END_VAR
VAR
	nTeilLaenge	: UDINT;
END_VAR
// --8<-- [end:FB_Datenbank-Anhaengen-dekl]

// --8<-- [start:FB_Datenbank-Anhaengen-impl]
nTeilLaenge := INT_TO_UDINT(LEN(sTeil));
IF nSqlLaenge + nTeilLaenge > GVL_Param.N_SQL_LAENGE THEN
	bSqlZuLang := TRUE;
	RETURN;
END_IF

MEMCPY(destAddr := ADR(sSql) + nSqlLaenge, srcAddr := ADR(sTeil), n := nTeilLaenge + 1);
nSqlLaenge := nSqlLaenge + nTeilLaenge;
// --8<-- [end:FB_Datenbank-Anhaengen-impl]

// --8<-- [start:FB_Datenbank-SqlAufbauen-dekl]
// Baut aus stAuftrag den SQL-Text fuer einen Durchlauf:
// die Kopfzeile und die Detailzeilen, alles in einem Text.
// Detailzeilen nur fuer Schritte, die begonnen wurden.
METHOD PRIVATE SqlAufbauen
VAR
	nIndex		: INT;		// laufende Nummer des Temperaturwertes
END_VAR
// --8<-- [end:FB_Datenbank-SqlAufbauen-dekl]

// --8<-- [start:FB_Datenbank-SqlAufbauen-impl]
// leeren
sSql := '';
nSqlLaenge := 0;
bSqlZuLang := FALSE;

// NOCOUNT: keine Meldungen "n Zeilen betroffen" an die SPS zuruecksenden
Anhaengen('SET NOCOUNT ON; ');

// --- Kopfzeile ------------------------------------------------------
Anhaengen('INSERT INTO DURCHLAUF (sps_lfd_nr, start_utc, ende_utc, fehler_code) VALUES (');
Anhaengen(DINT_TO_STRING(nNeueNr));
Anhaengen(', ');
Anhaengen(F_SqlZeit(stAuftrag.nStartUtc));
Anhaengen(', ');
Anhaengen(F_SqlZeit(stAuftrag.nEndeUtc));
Anhaengen(', ');
IF stAuftrag.eFehler = E_Fehlercode.KEIN THEN
	Anhaengen('NULL');
ELSE
	Anhaengen(INT_TO_STRING(TO_INT(stAuftrag.eFehler)));
END_IF
Anhaengen('); ');

// von der DB vergebene durchlauf_id fuer die Detailzeilen merken
Anhaengen('DECLARE @id INT = SCOPE_IDENTITY(); ');

// --- Schritt 1: Wiegung (immer, Gewicht nur bei Erfolg) -------------
Anhaengen('INSERT INTO WIEGUNG (durchlauf_id, gewicht_g, dauer_ms) VALUES (@id, ');
IF stAuftrag.bWiegenOk THEN
	Anhaengen(REAL_TO_STRING(stAuftrag.fGewicht));
ELSE
	Anhaengen('NULL');
END_IF
Anhaengen(', ');
Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tWiegedauer)));
Anhaengen('); ');

// --- Schritt 2: Zufuhr (erfolgreich oder Abbruch mit F02) -----------
IF stAuftrag.bZufuhrOk OR (stAuftrag.eFehler = E_Fehlercode.F02_ZUFUHR_ZEIT) THEN
	Anhaengen('INSERT INTO TRANSPORT (durchlauf_id, art, dauer_ms, zwischenzeit_ms) VALUES (@id, $'Z$', ');
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tZufuhrDauer)));
	Anhaengen(', ');
	IF stAuftrag.tZufuhrZwischenzeit > T#0S THEN
		Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tZufuhrZwischenzeit)));
	ELSE
		Anhaengen('NULL');		// B21 nicht erreicht
	END_IF
	Anhaengen('); ');
END_IF

// --- Schritt 3: Heizvorgang (erfolgreich oder Abbruch mit F03/F04) --
IF stAuftrag.bHeizenOk
   OR (stAuftrag.eFehler = E_Fehlercode.F03_HEIZEN_ZEIT)
   OR (stAuftrag.eFehler = E_Fehlercode.F04_WERKSTUECK_ENTFERNT) THEN
	Anhaengen('INSERT INTO HEIZVORGANG (durchlauf_id, starttemperatur_c, dauer_ms) VALUES (@id, ');
	Anhaengen(REAL_TO_STRING(stAuftrag.fStarttemperatur));
	Anhaengen(', ');
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tHeizdauer)));
	Anhaengen('); ');

	// --- Temperaturverlauf: alle Werte in EINEM INSERT (mehrere Zeilen) ---
	IF stAuftrag.nAnzTemperaturwerte > 0 THEN
		Anhaengen('INSERT INTO TEMPERATURWERT (durchlauf_id, lfd_nr, zeitversatz_ms, temperatur_c) VALUES ');
		FOR nIndex := 1 TO stAuftrag.nAnzTemperaturwerte DO
			IF nIndex > 1 THEN
				Anhaengen(', ');
			END_IF
			Anhaengen('(@id, ');
			Anhaengen(INT_TO_STRING(nIndex));
			Anhaengen(', ');
			Anhaengen(DINT_TO_STRING(INT_TO_DINT(nIndex - 1) * TIME_TO_DINT(GVL_Param.tAbtastung)));
			Anhaengen(', ');
			Anhaengen(REAL_TO_STRING(stAuftrag.aTemperatur[nIndex]));
			Anhaengen(')');
		END_FOR
		Anhaengen('; ');
	END_IF
END_IF

// --- Schritt 4: Abtransport (erfolgreich oder Abbruch mit F05) ------
IF stAuftrag.bAbtransportOk OR (stAuftrag.eFehler = E_Fehlercode.F05_ABTRANSPORT_ZEIT) THEN
	Anhaengen('INSERT INTO TRANSPORT (durchlauf_id, art, dauer_ms, zwischenzeit_ms) VALUES (@id, $'A$', ');
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tAbtransportDauer)));
	Anhaengen(', NULL); ');
END_IF
// --8<-- [end:FB_Datenbank-SqlAufbauen-impl]

