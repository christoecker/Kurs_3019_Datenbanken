// Termin 7 - Code-Stand nach Schritt 4.2 (kurs-04-2-kopfzeile)
// Abschnitte fuer die Kurswebseite; die Marker-Zeilen werden beim Einbinden entfernt.

// --8<-- [start:ST_Durchlauf-dekl]
// Alle Messdaten eines Durchlaufs. Wird waehrend des Prozesses gefuellt und
// am Ende des Durchlaufs (regulaer oder im Fehlerfall) als Ganzes uebergeben.
// Bei einem Abbruch sind nur die bis dahin erfassten Teilwerte gefuellt;
// die Flags bXxxOk zeigen, welche Schritte regulaer abgeschlossen wurden.
TYPE ST_Durchlauf :
STRUCT
	// Zeitstempel (UTC, Windows-FILETIME: 100-ns-Schritte seit 1601, aus F_GetSystemTime)
	nStartUtc				: ULINT;	// Werkstueck auf der Waage erkannt
	nEndeUtc				: ULINT;	// Durchlauf beendet (regulaer oder Fehler)

	// Schritt 1: Wiegen
	fGewicht				: REAL;		// Gewicht in g (bei Steady State)
	tWiegedauer				: TIME;		// Gewicht > Schwelle bis Steady State
	bWiegenOk				: BOOL;

	// Schritt 2: Zufuhr zum Ofen
	tZufuhrZwischenzeit		: TIME;		// B20 -> B21
	tZufuhrDauer			: TIME;		// B20 -> B22
	bZufuhrOk				: BOOL;

	// Schritt 3: Heizen
	fStarttemperatur		: REAL;		// Temperatur in Grad C beim Einschalten der Lampe
	tHeizdauer				: TIME;		// Lampe an bis Zieltemperatur
	aTemperatur				: ARRAY[1..GVL_Param.N_TEMP_WERTE_MAX] OF REAL;	// Temperaturverlauf
	nAnzTemperaturwerte		: INT;		// Anzahl gueltiger Eintraege in aTemperatur
	bHeizenOk				: BOOL;

	// Schritt 4: Abtransport
	tAbtransportDauer		: TIME;		// Taster 4 bis B23
	bAbtransportOk			: BOOL;

	// Abbruch
	eFehler					: E_Fehlercode;	// KEIN = Durchlauf regulaer beendet
END_STRUCT
END_TYPE
// --8<-- [end:ST_Durchlauf-dekl]

// --8<-- [start:FB_Datenbank-dekl]
// Datenbankanbindung ueber den TwinCAT Database Server (TF6420).
// - Verbindung auf- und abbauen, Status fuer eine LED
// - nach dem Verbinden: hoechste bereits vergebene sps_lfd_nr lesen
// - je beendetem Durchlauf eine Kopfzeile in DURCHLAUF schreiben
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
	sSql				: STRING(255);		// SQL-Text fuer den Database Server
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
		END_IF

	21:	// INSERT ausfuehren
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

// --8<-- [start:FB_Prozess-impl]
// =====================================================================
// 1. Eingaenge aufbereiten
// =====================================================================
fGewicht := DINT_TO_REAL(GVL.nWeight) * GVL_Param.F_GEWICHT_FAKTOR;
fTemperatur := INT_TO_REAL(GVL.nTemperature) * GVL_Param.F_TEMP_FAKTOR + GVL_Param.F_TEMP_OFFSET;

// Poti R10 (0 ... 32767) skaliert die Nenngeschwindigkeit des Bandes
nGeschwindigkeit := REAL_TO_INT(INT_TO_REAL(MAX(GVL.nPotiR10, 0)) / 32767.0
                                * INT_TO_REAL(GVL_Param.N_GESCHW_NENN));

rtTaster1(CLK := GVL.bS10);
rtTaster3(CLK := GVL.bS12);
rtTaster4(CLK := GVL.bS13);
fbTaster1Lang(IN := GVL.bS10 AND (eSchritt = E_Schritt.WIEGEN_WARTEN),
              PT := GVL_Param.tTasterInit);

// =====================================================================
// 2. Lauflicht (Blinktakte kommen als Eingaenge aus MAIN)
// =====================================================================
fbTaktLauflicht(IN := NOT fbTaktLauflicht.Q, PT := T#250MS);
IF fbTaktLauflicht.Q THEN
	nLauflicht := (nLauflicht MOD 4) + 1;
END_IF

// =====================================================================
// 3. Schrittzeit: startet bei jedem Schrittwechsel neu bei 0
// =====================================================================
bSchrittWechsel := (eSchritt <> eSchrittVorher);
eSchrittVorher := eSchritt;
fbSchrittzeit(IN := NOT bSchrittWechsel, PT := T#24H);

// =====================================================================
// 4. Schrittkette
// =====================================================================
eNeuerFehler := E_Fehlercode.KEIN;

CASE eSchritt OF

	// ----- INIT: Lauflicht, Tara mit Taster 1 -----------------------
	E_Schritt.INIT:
		IF rtTaster1.Q THEN
			eSchritt := E_Schritt.TARA;
		END_IF

	E_Schritt.TARA:
		IF fbSchrittzeit.ET >= GVL_Param.tTaraImpuls THEN
			eSchritt := E_Schritt.WIEGEN_WARTEN;
		END_IF

	// ----- Schritt 1: Wiegen ----------------------------------------
	E_Schritt.WIEGEN_WARTEN:
		IF fbTaster1Lang.Q THEN
			eSchritt := E_Schritt.INIT;
		ELSIF fGewicht > GVL_Param.fGewichtSchwelle THEN
			stDurchlauf := stDurchlaufLeer;		// neuer Durchlauf beginnt
			stDurchlauf.nStartUtc := F_GetSystemTime();
			eSchritt := E_Schritt.WIEGEN_AKTIV;
		END_IF

	E_Schritt.WIEGEN_AKTIV:
		IF fGewicht < GVL_Param.fGewichtSchwelle THEN
			// Werkstueck vor Messende wieder entfernt: kein Durchlauf
			eSchritt := E_Schritt.WIEGEN_WARTEN;
		ELSIF GVL.bSteadyState AND (fbSchrittzeit.ET >= GVL_Param.tWiegenMin) THEN
			stDurchlauf.fGewicht := fGewicht;
			stDurchlauf.tWiegedauer := fbSchrittzeit.ET;
			stDurchlauf.bWiegenOk := TRUE;
			eSchritt := E_Schritt.WIEGEN_ENTNAHME;
		ELSIF fbSchrittzeit.ET >= GVL_Param.tTimeoutWiegen THEN
			stDurchlauf.tWiegedauer := fbSchrittzeit.ET;
			eNeuerFehler := E_Fehlercode.F01_WIEGEN_ZEIT;
		END_IF

	E_Schritt.WIEGEN_ENTNAHME:
		IF fGewicht < GVL_Param.fGewichtSchwelle THEN
			eSchritt := E_Schritt.ZUFUHR_WARTEN;
		END_IF

	// ----- Schritt 2: Zufuhr zum Ofen -------------------------------
	E_Schritt.ZUFUHR_WARTEN:
		IF GVL.bB20 THEN
			eSchritt := E_Schritt.ZUFUHR_AKTIV;	// Band startet automatisch
		END_IF

	E_Schritt.ZUFUHR_AKTIV:
		IF GVL.bB21 AND (stDurchlauf.tZufuhrZwischenzeit = T#0S) THEN
			stDurchlauf.tZufuhrZwischenzeit := fbSchrittzeit.ET;
		END_IF
		IF GVL.bB22 THEN
			stDurchlauf.tZufuhrDauer := fbSchrittzeit.ET;
			stDurchlauf.bZufuhrOk := TRUE;
			eSchritt := E_Schritt.HEIZEN_WARTEN;
		ELSIF fbSchrittzeit.ET >= GVL_Param.tTimeoutZufuhr THEN
			stDurchlauf.tZufuhrDauer := fbSchrittzeit.ET;
			eNeuerFehler := E_Fehlercode.F02_ZUFUHR_ZEIT;
		END_IF

	// ----- Schritt 3: Heizen ----------------------------------------
	E_Schritt.HEIZEN_WARTEN:
		IF rtTaster3.Q AND GVL.bB22 AND (fTemperatur < GVL_Param.fTempFreigabe) THEN
			stDurchlauf.fStarttemperatur := fTemperatur;
			eSchritt := E_Schritt.HEIZEN_AKTIV;
		END_IF

	E_Schritt.HEIZEN_AKTIV:
		// Temperaturverlauf abtasten: Index aus der vergangenen Zeit,
		// erster Wert bei t = 0
		nTempIndex := UDINT_TO_INT(TIME_TO_UDINT(fbSchrittzeit.ET)
		                           / TIME_TO_UDINT(GVL_Param.tAbtastung)) + 1;
		IF (nTempIndex > stDurchlauf.nAnzTemperaturwerte)
		   AND (nTempIndex <= GVL_Param.N_TEMP_WERTE_MAX) THEN
			stDurchlauf.aTemperatur[nTempIndex] := fTemperatur;
			stDurchlauf.nAnzTemperaturwerte := nTempIndex;
		END_IF

		IF NOT GVL.bB22 THEN
			stDurchlauf.tHeizdauer := fbSchrittzeit.ET;
			eNeuerFehler := E_Fehlercode.F04_WERKSTUECK_ENTFERNT;
		ELSIF fTemperatur > GVL_Param.fTempZiel THEN
			stDurchlauf.tHeizdauer := fbSchrittzeit.ET;
			stDurchlauf.bHeizenOk := TRUE;
			eSchritt := E_Schritt.ABTRANSPORT_WARTEN;
		ELSIF fbSchrittzeit.ET >= GVL_Param.tTimeoutHeizen THEN
			stDurchlauf.tHeizdauer := fbSchrittzeit.ET;
			eNeuerFehler := E_Fehlercode.F03_HEIZEN_ZEIT;
		END_IF

	// ----- Schritt 4: Abtransport -----------------------------------
	E_Schritt.ABTRANSPORT_WARTEN:
		IF rtTaster4.Q THEN
			eSchritt := E_Schritt.ABTRANSPORT_AKTIV;
		END_IF

	E_Schritt.ABTRANSPORT_AKTIV:
		IF GVL.bB23 THEN
			stDurchlauf.tAbtransportDauer := fbSchrittzeit.ET;
			stDurchlauf.bAbtransportOk := TRUE;
			eSchritt := E_Schritt.ABTRANSPORT_ENTNAHME;
		ELSIF fbSchrittzeit.ET >= GVL_Param.tTimeoutAbtransport THEN
			stDurchlauf.tAbtransportDauer := fbSchrittzeit.ET;
			eNeuerFehler := E_Fehlercode.F05_ABTRANSPORT_ZEIT;
		END_IF

	E_Schritt.ABTRANSPORT_ENTNAHME:
		IF NOT GVL.bB23 THEN
			bDurchlaufAbschliessen := TRUE;		// regulaeres Ende
			eSchritt := E_Schritt.WIEGEN_WARTEN;
		END_IF

	// ----- Fehlerzustand --------------------------------------------
	E_Schritt.FEHLER:
		// Quittieren: Waage leer, B20/B22/B23 frei, Taster 1 und 2 gleichzeitig
		IF (fGewicht < GVL_Param.fGewichtSchwelle)
		   AND NOT GVL.bB20 AND NOT GVL.bB22 AND NOT GVL.bB23
		   AND GVL.bS10 AND GVL.bS11 THEN
			eSchritt := E_Schritt.WIEGEN_WARTEN;
		END_IF

END_CASE

// =====================================================================
// 5. Fehler und Ende des Durchlaufs
// =====================================================================
IF eNeuerFehler <> E_Fehlercode.KEIN THEN
	stDurchlauf.eFehler := eNeuerFehler;
	bDurchlaufAbschliessen := TRUE;		// Abbruch: Teilwerte bleiben erhalten
	eSchritt := E_Schritt.FEHLER;
END_IF

bDurchlaufFertig := FALSE;
IF bDurchlaufAbschliessen THEN
	stDurchlauf.nEndeUtc := F_GetSystemTime();
	stLetzterDurchlauf := stDurchlauf;
	stDurchlauf := stDurchlaufLeer;
	nAnzahlDurchlaeufe := nAnzahlDurchlaeufe + 1;
	bDurchlaufFertig := TRUE;
	bDurchlaufAbschliessen := FALSE;
END_IF

// =====================================================================
// 6. Ausgaenge
// =====================================================================
// LEDs: abgeschlossene Schritte des laufenden Durchlaufs leuchten dauerhaft,
// der aktuelle Schritt blinkt langsam (wartet) bzw. schnell (aktiv)
aLed[1] := stDurchlauf.bWiegenOk;
aLed[2] := stDurchlauf.bZufuhrOk;
aLed[3] := stDurchlauf.bHeizenOk;
aLed[4] := stDurchlauf.bAbtransportOk;

CASE eSchritt OF
	E_Schritt.INIT:
		FOR i := 1 TO 4 DO
			aLed[i] := (i = nLauflicht);
		END_FOR
	E_Schritt.TARA:
		FOR i := 1 TO 4 DO
			aLed[i] := TRUE;
		END_FOR
	E_Schritt.WIEGEN_WARTEN:		aLed[1] := bBlinkLangsam;
	E_Schritt.WIEGEN_AKTIV:			aLed[1] := bBlinkSchnell;
	E_Schritt.ZUFUHR_WARTEN:		aLed[2] := bBlinkLangsam;
	E_Schritt.ZUFUHR_AKTIV:			aLed[2] := bBlinkSchnell;
	E_Schritt.HEIZEN_WARTEN:		aLed[3] := bBlinkLangsam;
	E_Schritt.HEIZEN_AKTIV:			aLed[3] := bBlinkSchnell;
	E_Schritt.ABTRANSPORT_WARTEN:	aLed[4] := bBlinkLangsam;
	E_Schritt.ABTRANSPORT_AKTIV:	aLed[4] := bBlinkSchnell;
	E_Schritt.FEHLER:
		FOR i := 1 TO 4 DO
			aLed[i] := bBlinkSchnell;
		END_FOR
END_CASE

GVL.bLED10 := aLed[1];
GVL.bLED11 := aLed[2];
GVL.bLED12 := aLed[3];
GVL.bLED13 := aLed[4];

// Aktoren nur in den aktiven Schritten, damit sind sie im Fehlerzustand
// und in allen anderen Schritten automatisch aus
GVL.bStepperEnable := (eSchritt = E_Schritt.ZUFUHR_AKTIV)
                      OR (eSchritt = E_Schritt.ABTRANSPORT_AKTIV);
IF GVL.bStepperEnable THEN
	GVL.nStepperVelocity := nGeschwindigkeit;
ELSE
	GVL.nStepperVelocity := 0;
END_IF

IF eSchritt = E_Schritt.HEIZEN_AKTIV THEN
	GVL.nHeatingPower := GVL_Param.N_HEIZLEISTUNG_EIN;
ELSE
	GVL.nHeatingPower := 0;
END_IF

GVL.bTara := (eSchritt = E_Schritt.TARA);
// --8<-- [end:FB_Prozess-impl]

// --8<-- [start:F_SqlZeit-dekl]
// Wandelt einen Zeitstempel aus F_GetSystemTime (UTC, Windows-FILETIME)
// in ein SQL-Literal fuer DATETIME2(3) um, z. B. '2026-12-15 09:41:07.250'
// (einschliesslich der Hochkommas). Ein leerer Zeitstempel (0) ergibt NULL.
FUNCTION F_SqlZeit : STRING(31)
VAR_INPUT
	nFiletime	: ULINT;
END_VAR
VAR
	stFiletime	: T_FILETIME;	// Tc2_Utilities: FILETIME als zwei DWORDs
	stZeit		: TIMESTRUCT;	// Jahr, Monat, Tag, Stunde, ... Millisekunde
	strTime		: STRING(31);
END_VAR
// --8<-- [end:F_SqlZeit-dekl]

// --8<-- [start:F_SqlZeit-impl]
IF nFiletime = 0 THEN
	F_SqlZeit := 'NULL';
	RETURN;
END_IF

stFiletime.dwLowDateTime  := ULINT_TO_DWORD(nFiletime);
stFiletime.dwHighDateTime := ULINT_TO_DWORD(SHR(nFiletime, 32));
stZeit := FILETIME_TO_SYSTEMTIME(stFiletime);

// Format JJJJ-MM-TT hh:mm:ss.mmm, Monat/Tag/... mit fuehrender Null
strTime := CONCAT('$'', WORD_TO_STRING(stZeit.wYear));
strTime := CONCAT(strTime, '-');
strTime := CONCAT(strTime, RIGHT(CONCAT('0', WORD_TO_STRING(stZeit.wMonth)), 2));
strTime := CONCAT(strTime, '-');
strTime := CONCAT(strTime, RIGHT(CONCAT('0', WORD_TO_STRING(stZeit.wDay)), 2));
strTime := CONCAT(strTime, ' ');
strTime := CONCAT(strTime, RIGHT(CONCAT('0', WORD_TO_STRING(stZeit.wHour)), 2));
strTime := CONCAT(strTime, ':');
strTime := CONCAT(strTime, RIGHT(CONCAT('0', WORD_TO_STRING(stZeit.wMinute)), 2));
strTime := CONCAT(strTime, ':');
strTime := CONCAT(strTime, RIGHT(CONCAT('0', WORD_TO_STRING(stZeit.wSecond)), 2));
strTime := CONCAT(strTime, '.');
strTime := CONCAT(strTime, RIGHT(CONCAT('00', WORD_TO_STRING(stZeit.wMilliseconds)), 3));
F_SqlZeit := CONCAT(strTime, '$'');
// --8<-- [end:F_SqlZeit-impl]

// --8<-- [start:MAIN-impl]
// Blinktakte: langsam 1 Hz, schnell 4 Hz
fbTaktLangsam(IN := NOT fbTaktLangsam.Q, PT := T#500MS);
IF fbTaktLangsam.Q THEN
	bBlinkLangsam := NOT bBlinkLangsam;
END_IF

fbTaktSchnell(IN := NOT fbTaktSchnell.Q, PT := T#125MS);
IF fbTaktSchnell.Q THEN
	bBlinkSchnell := NOT bBlinkSchnell;
END_IF

// Prozess: Wiegen -> Zufuhr -> Heizen -> Abtransport
fbProzess(
	bBlinkLangsam := bBlinkLangsam,
	bBlinkSchnell := bBlinkSchnell);

// Datenbank: Schalter 5 schaltet die Verbindung, LED 5 zeigt den Status.
// Jeder beendete Durchlauf wird an die Datenbankanbindung uebergeben.
fbDatenbank(
	bVerbinden       := GVL.bS14,
	bDurchlaufFertig := fbProzess.bDurchlaufFertig,
	stDurchlauf      := fbProzess.stLetzterDurchlauf,
	bBlinkLangsam    := bBlinkLangsam,
	bBlinkSchnell := bBlinkSchnell);
GVL.bLED14 := fbDatenbank.bLed;
// --8<-- [end:MAIN-impl]

