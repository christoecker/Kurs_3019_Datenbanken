// Termin 7 - kurze Ausschnitte aus den Code-Staenden zum Erklaeren

// --8<-- [start:a32-verbinden]
10:	// Verbindung aufbauen
	IF fbSqlDatenbank.Connect(hDBID := GVL_Param.N_DB_ID) THEN
		IF fbSqlDatenbank.bError THEN
			nSchritt := 90;
		ELSE
			sMeldung := 'Verbunden';
			nSchritt := 20;
		END_IF
	END_IF
// --8<-- [end:a32-verbinden]

// --8<-- [start:a41-lesen]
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
// --8<-- [end:a41-lesen]

// --8<-- [start:a42-insert]
ELSIF bAuftrag THEN
	nNeueNr := nLetzteNr + 1;
	sSql := 'INSERT INTO DURCHLAUF (sps_lfd_nr, start_utc, ende_utc, fehler_code) VALUES (';
	sSql := CONCAT(sSql, DINT_TO_STRING(nNeueNr));
	sSql := CONCAT(sSql, ', ');
	sSql := CONCAT(sSql, F_SqlZeit(stAuftrag.nStartUtc));
	sSql := CONCAT(sSql, ', ');
	sSql := CONCAT(sSql, F_SqlZeit(stAuftrag.nEndeUtc));
	sSql := CONCAT(sSql, ', ');
	IF stAuftrag.eFehler = E_Fehlercode.KEIN THEN
		sSql := CONCAT(sSql, 'NULL');
	ELSE
		sSql := CONCAT(sSql, INT_TO_STRING(TO_INT(stAuftrag.eFehler)));
	END_IF
	sSql := CONCAT(sSql, ')');
	nSchritt := 21;
// --8<-- [end:a42-insert]

// --8<-- [start:a42-zeitstempel-start]
stDurchlauf := stDurchlaufLeer;		// neuer Durchlauf beginnt
stDurchlauf.nStartUtc := F_GetSystemTime();
// --8<-- [end:a42-zeitstempel-start]

// --8<-- [start:a42-zeitstempel-ende]
IF bDurchlaufAbschliessen THEN
	stDurchlauf.nEndeUtc := F_GetSystemTime();
// --8<-- [end:a42-zeitstempel-ende]

// --8<-- [start:a43-temperaturen]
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
// --8<-- [end:a43-temperaturen]

// --8<-- [start:a43-anfang]
// NOCOUNT: keine Meldungen "n Zeilen betroffen" an die SPS zuruecksenden
Anhaengen('SET NOCOUNT ON; ');
// --8<-- [end:a43-anfang]

// --8<-- [start:a51-anfang]
// Transaktion: alles oder nichts (XACT_ABORT: bei Fehler komplett zurueckrollen)
Anhaengen('SET NOCOUNT ON; SET XACT_ABORT ON; BEGIN TRANSACTION; ');
// --8<-- [end:a51-anfang]

// --8<-- [start:a51-ende]
Anhaengen('COMMIT TRANSACTION;');
// --8<-- [end:a51-ende]

// --8<-- [start:a61-kopf]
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
// --8<-- [end:a61-kopf]

// --8<-- [start:a61-letzte-nr]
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
// --8<-- [end:a61-letzte-nr]

// --8<-- [start:a71-start]
ELSIF bFreigabe AND (fGewicht > GVL_Param.fGewichtSchwelle) THEN
	// Verriegelung: ohne Freigabe startet kein neuer Durchlauf
	stDurchlauf := stDurchlaufLeer;		// neuer Durchlauf beginnt
// --8<-- [end:a71-start]

// --8<-- [start:a71-main]
// Verriegelung: ein neuer Durchlauf startet nur, wenn die Datenbank
// verbunden ist (Wert aus dem letzten Zyklus) - abschaltbar ueber bDbPflicht
fbProzess(
	bFreigabe     := fbDatenbank.bVerbunden OR NOT GVL_Param.bDbPflicht,
// --8<-- [end:a71-main]

// --8<-- [start:a81-uebernahme]
// Parametersatz nur hier uebernehmen, damit er waehrend eines
// Durchlaufs nicht wechselt
IF stParameter.nParametersatzId > 0 THEN
	GVL_Param.fGewichtSchwelle    := stParameter.fGewichtSchwelle;
	GVL_Param.fTempFreigabe       := stParameter.fTempFreigabe;
	GVL_Param.fTempZiel           := stParameter.fTempZiel;
	GVL_Param.tTimeoutWiegen      := DINT_TO_TIME(stParameter.nTimeoutWiegenMs);
	GVL_Param.tTimeoutZufuhr      := DINT_TO_TIME(stParameter.nTimeoutZufuhrMs);
	GVL_Param.tTimeoutHeizen      := DINT_TO_TIME(stParameter.nTimeoutHeizenMs);
	GVL_Param.tTimeoutAbtransport := DINT_TO_TIME(stParameter.nTimeoutAbtransportMs);
	GVL_Param.tAbtastung          := DINT_TO_TIME(stParameter.nAbtastungMs);
END_IF
stDurchlauf.nParametersatzId := stParameter.nParametersatzId;
// --8<-- [end:a81-uebernahme]

// --8<-- [start:a81-lesen]
16:	// Ergebniszeile lesen; keine Zeile = ID unbekannt -> aktiven Satz behalten
	IF fbSqlErgebnis.Read(0, 1, ADR(stParameterGelesen), SIZEOF(stParameterGelesen), FALSE, TRUE) THEN
		IF fbSqlErgebnis.bError OR (stParameterGelesen.nParametersatzId <> nParameterAngefragt) THEN
			sMeldung := CONCAT(CONCAT('Parametersatz ', DINT_TO_STRING(nParameterAngefragt)),
			                   ' nicht gefunden, Satz bleibt aktiv');
			nParametersatzWahl := stParameter.nParametersatzId;
		ELSE
			stParameter := stParameterGelesen;
			sMeldung := CONCAT('Parametersatz geladen: ', DINT_TO_STRING(stParameter.nParametersatzId));
		END_IF
		nSchritt := 20;
	END_IF
// --8<-- [end:a81-lesen]

// --8<-- [start:a81-wechsel]
ELSIF NOT bAuftrag AND (nParametersatzWahl <> stParameter.nParametersatzId) THEN
	ParameterAbfrageAufbauen();
	nSchritt := 15;
// --8<-- [end:a81-wechsel]

// --8<-- [start:a41-dekl]
VAR
	fbSqlDatenbank		: FB_SQLDatabaseEvt(sNetID := '', tTimeout := T#5S);
	fbSqlBefehl			: FB_SQLCommandEvt(sNetID := '', tTimeout := T#5S);
	fbSqlErgebnis		: FB_SQLResultEvt(sNetID := '', tTimeout := T#5S);

	stMaxNr				: ST_MaxNr;			// Ergebnis der Abfrage nach der hoechsten Nummer
	sSql				: STRING(255);		// SQL-Text fuer den Database Server
END_VAR
// --8<-- [end:a41-dekl]

