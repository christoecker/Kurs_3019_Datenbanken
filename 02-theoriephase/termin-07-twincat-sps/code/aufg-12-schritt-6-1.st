// Termin 7 - Code-Stand nach Schritt 6.1 (kurs-06-1-prozedur)
// Abschnitte fuer die Kurswebseite; die Marker-Zeilen werden beim Einbinden entfernt.

// --8<-- [start:FB_Datenbank-dekl]
// Datenbankanbindung ueber den TwinCAT Database Server (TF6420).
// Die SPS schreibt nicht direkt in Tabellen, sie ruft nur Prozeduren auf:
// - nach dem Verbinden: hoechste bereits vergebene sps_lfd_nr ueber die
//   Prozedur P_LETZTE_NR lesen (Baustein FB_SQLStoredProcedureEvt)
// - je beendetem Durchlauf die Prozedur P_DURCHLAUF_SPEICHERN aufrufen;
//   sie schreibt Kopf- und Detailzeilen in einer Transaktion. Der Aufruf
//   wird als Text gesendet (EXEC ...), weil die typisierte Uebergabe von
//   BIGINT-, REAL- und Text-Parametern mit dem Database Server scheiterte.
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
	// --- Bausteine des Database Servers ---
	fbSqlDatenbank		: FB_SQLDatabaseEvt(sNetID := '', tTimeout := T#5S);
	fbSqlBefehl			: FB_SQLCommandEvt(sNetID := '', tTimeout := T#5S);		// EXEC-Text senden
	fbSqlErgebnis		: FB_SQLResultEvt(sNetID := '', tTimeout := T#5S);
	fbSpLetzteNr		: FB_SQLStoredProcedureEvt(sNetID := '', tTimeout := T#5S);	// P_LETZTE_NR
	aParamLetzteNr		: ARRAY[0..0] OF ST_SQLSPParameter;	// P_LETZTE_NR hat keine Parameter

	// --- Werte ---
	stMaxNr				: ST_MaxNr;			// Ergebnis von P_LETZTE_NR
	bAuftrag			: BOOL;				// ein Durchlauf wartet aufs Schreiben
	stAuftrag			: ST_Durchlauf;		// Kopie des zu schreibenden Durchlaufs
	nNeueNr				: DINT;

	// --- Aufruftext: laenger als 255 Zeichen, daher Anhaengen statt CONCAT ---
	sSql				: STRING(GVL_Param.N_SQL_LAENGE);
	nSqlLaenge			: UDINT;			// aktuelle Laenge von sSql
	bSqlZuLang			: BOOL;				// TRUE, wenn ein Teil nicht mehr hineinpasste

	// --- Schrittkette ---
	nSchritt			: INT;		// 0 getrennt, 10..14 verbinden und Nummer lesen,
									// 20 verbunden, 21 schreiben, 30..31 trennen,
									// 90 Fehlertext holen, 97..98 aufraeumen, 99 Fehler
	nFehlerQuelle		: INT;		// 1 Datenbank, 2 Befehl, 3 Ergebnis, 4 P_LETZTE_NR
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

	11:	// Befehlsbaustein (fuer den EXEC-Text) an die Verbindung koppeln
		IF fbSqlDatenbank.CreateCmd(ADR(fbSqlBefehl)) THEN
			IF fbSqlDatenbank.bError THEN
				nFehlerQuelle := 1;
				nSchritt := 90;
			ELSE
				nSchritt := 12;
			END_IF
		END_IF

	12:	// Prozedurbaustein fuer P_LETZTE_NR koppeln (Parameterliste leer: Laenge 0)
		IF fbSqlDatenbank.CreateSP('dbo.P_LETZTE_NR', ADR(aParamLetzteNr), 0, ADR(fbSpLetzteNr)) THEN
			IF fbSqlDatenbank.bError THEN
				nFehlerQuelle := 1;
				nSchritt := 90;
			ELSE
				nSchritt := 13;
			END_IF
		END_IF

	13:	// P_LETZTE_NR ausfuehren: hoechste bereits vergebene Nummer abfragen
		IF fbSpLetzteNr.ExecuteDataReturn(pParameterStrc := 0, cbParameterStrc := 0,
		                                  pSQLDBResult := ADR(fbSqlErgebnis)) THEN
			IF fbSpLetzteNr.bError THEN
				nFehlerQuelle := 4;
				nSchritt := 90;
			ELSE
				nSchritt := 14;
			END_IF
		END_IF

	14:	// Ergebniszeile in stMaxNr einlesen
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
			AufrufAufbauen();
			IF bSqlZuLang THEN
				bAuftrag := FALSE;
				nVerworfen := nVerworfen + 1;
				sMeldung := 'Durchlauf verworfen (Aufruftext zu lang)';
			ELSE
				nSchritt := 21;
			END_IF
		END_IF

	21:	// EXEC dbo.P_DURCHLAUF_SPEICHERN ... ausfuehren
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

	30:	// Prozedurbaustein freigeben, dann trennen
		IF fbSpLetzteNr.Release() THEN
			nSchritt := 31;
		END_IF

	31:	// Verbindung trennen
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
			4:		IF fbSpLetzteNr.ipTcResult.RequestEventText(1031, sMeldung, SIZEOF(sMeldung)) THEN
						nSchritt := 99;
					END_IF
		ELSE
			IF fbSqlDatenbank.ipTcResult.RequestEventText(1031, sMeldung, SIZEOF(sMeldung)) THEN
				nSchritt := 99;
			END_IF
		END_CASE

	97:	// nach Fehler aufraeumen: Prozedurbaustein freigeben, Ergebnis egal
		IF fbSpLetzteNr.Release() THEN
			nSchritt := 98;
		END_IF

	98:	// nach Fehler aufraeumen: Verbindung trennen, Ergebnis egal
		IF fbSqlDatenbank.Disconnect() THEN
			sMeldung := 'Getrennt';
			nSchritt := 0;
		END_IF

	99:	// Fehler, quittieren mit bVerbinden = FALSE
		IF NOT bVerbinden THEN
			nSchritt := 97;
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

// --8<-- [start:FB_Datenbank-AufrufAufbauen-dekl]
// Baut aus stAuftrag den Aufruf der Prozedur, z. B.
//   EXEC dbo.P_DURCHLAUF_SPEICHERN @sps_lfd_nr = 21, @start_filetime = ...,
//        ..., @temperaturen = N'[281,283,289]';
// Fehlende Werte: 0 bzw. -1 (die Prozedur macht daraus NULL bzw. legt
// fuer nicht begonnene Schritte keine Zeile an).
METHOD PRIVATE AufrufAufbauen
VAR
	nIndex		: INT;		// laufende Nummer des Temperaturwertes
END_VAR
// --8<-- [end:FB_Datenbank-AufrufAufbauen-dekl]

// --8<-- [start:FB_Datenbank-AufrufAufbauen-impl]
// leeren
sSql := '';
nSqlLaenge := 0;
bSqlZuLang := FALSE;

Anhaengen('EXEC dbo.P_DURCHLAUF_SPEICHERN');

// --- Kopfdaten -------------------------------------------------------
Anhaengen(' @sps_lfd_nr = ');
Anhaengen(DINT_TO_STRING(nNeueNr));
Anhaengen(', @start_filetime = ');
Anhaengen(ULINT_TO_STRING(stAuftrag.nStartUtc));
Anhaengen(', @ende_filetime = ');
Anhaengen(ULINT_TO_STRING(stAuftrag.nEndeUtc));
Anhaengen(', @fehler_code = ');
Anhaengen(INT_TO_STRING(TO_INT(stAuftrag.eFehler)));

// --- Schritt 1: Wiegen (immer begonnen, Gewicht nur bei Erfolg) ------
Anhaengen(', @gewicht_g = ');
IF stAuftrag.bWiegenOk THEN
	Anhaengen(REAL_TO_STRING(stAuftrag.fGewicht));
ELSE
	Anhaengen('-1');
END_IF
Anhaengen(', @wiegen_ms = ');
Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tWiegedauer)));

// --- Schritt 2: Zufuhr (erfolgreich oder Abbruch mit F02) ------------
Anhaengen(', @zufuhr_ms = ');
IF stAuftrag.bZufuhrOk OR (stAuftrag.eFehler = E_Fehlercode.F02_ZUFUHR_ZEIT) THEN
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tZufuhrDauer)));
ELSE
	Anhaengen('-1');
END_IF
Anhaengen(', @zufuhr_b21_ms = ');
IF stAuftrag.tZufuhrZwischenzeit > T#0S THEN
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tZufuhrZwischenzeit)));
ELSE
	Anhaengen('-1');
END_IF

// --- Schritt 3: Heizen (erfolgreich oder Abbruch mit F03/F04) --------
Anhaengen(', @heizen_ms = ');
IF stAuftrag.bHeizenOk
   OR (stAuftrag.eFehler = E_Fehlercode.F03_HEIZEN_ZEIT)
   OR (stAuftrag.eFehler = E_Fehlercode.F04_WERKSTUECK_ENTFERNT) THEN
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tHeizdauer)));
ELSE
	Anhaengen('-1');
END_IF
Anhaengen(', @starttemperatur_c = ');
Anhaengen(REAL_TO_STRING(stAuftrag.fStarttemperatur));

// --- Schritt 4: Abtransport (erfolgreich oder Abbruch mit F05) -------
Anhaengen(', @abtransport_ms = ');
IF stAuftrag.bAbtransportOk OR (stAuftrag.eFehler = E_Fehlercode.F05_ABTRANSPORT_ZEIT) THEN
	Anhaengen(DINT_TO_STRING(TIME_TO_DINT(stAuftrag.tAbtransportDauer)));
ELSE
	Anhaengen('-1');
END_IF

// --- Temperaturverlauf als JSON-Liste in Zehntelgrad -----------------
Anhaengen(', @abtastung_ms = ');
Anhaengen(DINT_TO_STRING(TIME_TO_DINT(GVL_Param.tAbtastung)));
Anhaengen(', @temperaturen = N$'[');
FOR nIndex := 1 TO stAuftrag.nAnzTemperaturwerte DO
	IF nIndex > 1 THEN
		Anhaengen(',');
	END_IF
	Anhaengen(INT_TO_STRING(REAL_TO_INT(stAuftrag.aTemperatur[nIndex] * 10.0)));
END_FOR
Anhaengen(']$';');
// --8<-- [end:FB_Datenbank-AufrufAufbauen-impl]

// entfallen: FB_Datenbank.SqlAufbauen-dekl, FB_Datenbank.SqlAufbauen-impl
