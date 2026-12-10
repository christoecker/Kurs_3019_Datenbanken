// Termin 7 - Code-Stand nach Schritt 8.1 (kurs-08-1-parameter)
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
	nParametersatzId		: DINT;		// Parametersatz aus der DB, 0 = eingebaute Startwerte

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

// --8<-- [start:ST_Parameter-dekl]
// Ein Parametersatz aus der Tabelle PROZESSPARAMETER, Ergebniszeile von
//   SELECT parametersatz_id, CAST(gewicht_schwelle_g AS REAL), ...
//   FROM dbo.PROZESSPARAMETER WHERE parametersatz_id = <Wahl>
// Je Spalte ein Element in derselben Reihenfolge, Datentyp passend zur
// Spalte (INT -> DINT, REAL -> REAL). nParametersatzId = 0: kein Satz.
{attribute 'pack_mode' := '1'}
TYPE ST_Parameter :
STRUCT
	nParametersatzId		: DINT;		// parametersatz_id
	fGewichtSchwelle		: REAL;		// gewicht_schwelle_g
	fTempFreigabe			: REAL;		// temp_freigabe_c
	fTempZiel				: REAL;		// temp_ziel_c
	nTimeoutWiegenMs		: DINT;		// timeout_wiegen_ms
	nTimeoutZufuhrMs		: DINT;		// timeout_zufuhr_ms
	nTimeoutHeizenMs		: DINT;		// timeout_heizen_ms
	nTimeoutAbtransportMs	: DINT;		// timeout_abtransport_ms
	nAbtastungMs			: DINT;		// abtastung_ms
END_STRUCT
END_TYPE
// --8<-- [end:ST_Parameter-dekl]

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

// Betriebsart: online umschaltbar, kommt bewusst NICHT aus der Datenbank
VAR_GLOBAL
	bDbPflicht				: BOOL := TRUE;		// TRUE: Durchlauf startet nur mit Datenbankverbindung
	nParametersatzWahl		: DINT := 1;		// gewuenschter Parametersatz (PROZESSPARAMETER.parametersatz_id);
												// unbekannte ID -> zurueck auf den aktiven Satz
END_VAR
// --8<-- [end:GVL_Param-dekl]

// --8<-- [start:FB_Datenbank-dekl]
// Datenbankanbindung ueber den TwinCAT Database Server (TF6420).
// Die SPS schreibt nicht direkt in Tabellen, sie ruft nur Prozeduren auf:
// - nach dem Verbinden: hoechste bereits vergebene sps_lfd_nr ueber die
//   Prozedur P_LETZTE_NR lesen (Baustein FB_SQLStoredProcedureEvt)
// - je beendetem Durchlauf die Prozedur P_DURCHLAUF_SPEICHERN aufrufen;
//   sie schreibt Kopf- und Detailzeilen in einer Transaktion. Der Aufruf
//   wird als Text gesendet (EXEC ...), weil die typisierte Uebergabe von
//   BIGINT-, REAL- und Text-Parametern mit dem Database Server scheiterte.
// - nach dem Verbinden und bei jeder Aenderung von nParametersatzWahl den
//   gewaehlten Parametersatz mit einem einfachen SELECT lesen; gibt es die
//   ID nicht, bleibt der aktive Satz und nParametersatzWahl wird
//   zurueckgesetzt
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
VAR_IN_OUT
	nParametersatzWahl	: DINT;				// gewuenschter Parametersatz (wird bei unbekannter ID zurueckgesetzt)
END_VAR
VAR_OUTPUT
	stParameter			: ST_Parameter;		// aktiver Parametersatz aus der DB (ID 0 = noch keiner)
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
	stParameterGelesen	: ST_Parameter;		// Ergebnis des SELECT (ID 0 = keine Zeile)
	stParameterLeer		: ST_Parameter;		// wird nie beschrieben, dient zum Leeren
	nParameterAngefragt	: DINT;				// ID, nach der gerade gefragt wird

	// --- Aufruftext: laenger als 255 Zeichen, daher Anhaengen statt CONCAT ---
	sSql				: STRING(GVL_Param.N_SQL_LAENGE);
	nSqlLaenge			: UDINT;			// aktuelle Laenge von sSql
	bSqlZuLang			: BOOL;				// TRUE, wenn ein Teil nicht mehr hineinpasste

	// --- Schrittkette ---
	nSchritt			: INT;		// 0 getrennt, 10..14 verbinden und Nummer lesen,
									// 15..16 Parametersatz lesen,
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
	IF ((nSchritt = 20) OR (nSchritt = 15) OR (nSchritt = 16)) AND NOT bAuftrag THEN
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
				ParameterAbfrageAufbauen();
				nSchritt := 15;
			END_IF
		END_IF

	15:	// SELECT ... FROM dbo.PROZESSPARAMETER WHERE parametersatz_id = ... senden
		IF fbSqlBefehl.ExecuteDataReturn(ADR(sSql), SIZEOF(sSql), ADR(fbSqlErgebnis)) THEN
			IF fbSqlBefehl.bError THEN
				nFehlerQuelle := 2;
				nSchritt := 90;
			ELSE
				stParameterGelesen := stParameterLeer;		// ID 0, falls keine Zeile kommt
				nSchritt := 16;
			END_IF
		END_IF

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

	20:	// verbunden: schreiben, sobald ein Durchlauf vorliegt;
		// sonst neuen Parametersatz lesen, wenn eine andere ID gewaehlt wurde
		IF NOT bVerbinden THEN
			sMeldung := 'Verbindung wird getrennt ...';
			nSchritt := 30;
		ELSIF NOT bAuftrag AND (nParametersatzWahl <> stParameter.nParametersatzId) THEN
			ParameterAbfrageAufbauen();
			nSchritt := 15;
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
	15, 16,
	20, 21:		bLed := TRUE;
	90, 99:		bLed := bBlinkSchnell;
ELSE
	bLed := bBlinkLangsam;
END_CASE
// --8<-- [end:FB_Datenbank-impl]

// --8<-- [start:FB_Datenbank-ParameterAbfrageAufbauen-dekl]
// Baut das SELECT fuer den gewaehlten Parametersatz, z. B.
//   SELECT parametersatz_id, CAST(gewicht_schwelle_g AS REAL), ...
//   FROM dbo.PROZESSPARAMETER WHERE parametersatz_id = 2;
// Spaltenreihenfolge = Reihenfolge der Elemente in ST_Parameter.
// DECIMAL-Spalten werden in REAL umgewandelt. Eingesetzt wird nur eine
// Zahl aus der SPS, daher kein Risiko durch SQL-Injection.
METHOD PRIVATE ParameterAbfrageAufbauen
// --8<-- [end:FB_Datenbank-ParameterAbfrageAufbauen-dekl]

// --8<-- [start:FB_Datenbank-ParameterAbfrageAufbauen-impl]
nParameterAngefragt := nParametersatzWahl;

sSql := '';
nSqlLaenge := 0;
bSqlZuLang := FALSE;

Anhaengen('SELECT parametersatz_id, CAST(gewicht_schwelle_g AS REAL), CAST(temp_freigabe_c AS REAL), ');
Anhaengen('CAST(temp_ziel_c AS REAL), timeout_wiegen_ms, timeout_zufuhr_ms, timeout_heizen_ms, ');
Anhaengen('timeout_abtransport_ms, abtastung_ms FROM dbo.PROZESSPARAMETER WHERE parametersatz_id = ');
Anhaengen(DINT_TO_STRING(nParameterAngefragt));
Anhaengen(';');
// --8<-- [end:FB_Datenbank-ParameterAbfrageAufbauen-impl]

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
Anhaengen(', @parametersatz_id = ');
Anhaengen(DINT_TO_STRING(stAuftrag.nParametersatzId));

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

// --8<-- [start:FB_Prozess-dekl]
// Prozesssteuerung des Demonstrators: Wiegen -> Zufuhr -> Heizen -> Abtransport.
// Liest die Eingaenge und schreibt die Ausgaenge direkt ueber GVL.
// Die Messdaten eines Durchlaufs werden in stDurchlauf gesammelt; am Ende
// eines Durchlaufs (regulaer oder Fehler) steht eine Kopie in
// stLetzterDurchlauf und bDurchlaufFertig ist fuer genau einen Zyklus TRUE.
// Diese beiden Ausgaenge sind die Schnittstelle zur Datenbank.
FUNCTION_BLOCK FB_Prozess
VAR_INPUT
	bFreigabe				: BOOL;				// neuer Durchlauf darf starten (z. B. Datenbank verbunden)
	stParameter				: ST_Parameter;		// Parametersatz aus der DB (ID 0 = eingebaute Startwerte behalten)
	bBlinkLangsam			: BOOL;				// Blinktakte fuer die LEDs (aus MAIN)
	bBlinkSchnell			: BOOL;
END_VAR
VAR_OUTPUT
	eSchritt				: E_Schritt := E_Schritt.INIT;	// aktueller Schritt
	bDurchlaufFertig		: BOOL;				// TRUE fuer einen Zyklus nach Ende eines Durchlaufs
	stLetzterDurchlauf		: ST_Durchlauf;		// Daten des zuletzt beendeten Durchlaufs
	nAnzahlDurchlaeufe		: UDINT;			// beendete Durchlaeufe seit Programmstart
END_VAR
VAR
	// --- Schrittkette ---
	eSchrittVorher			: E_Schritt := E_Schritt.INIT;
	bSchrittWechsel			: BOOL;		// TRUE im ersten Zyklus nach einem Schrittwechsel
	fbSchrittzeit			: TON;		// Zeit seit Eintritt in den aktuellen Schritt (ET)

	// --- aufbereitete Eingaenge ---
	fGewicht				: REAL;		// g
	fTemperatur				: REAL;		// Grad C
	nGeschwindigkeit		: INT;		// Sollgeschwindigkeit Band aus Poti R10
	rtTaster1				: R_TRIG;
	rtTaster3				: R_TRIG;
	rtTaster4				: R_TRIG;
	fbTaster1Lang			: TON;		// Taster 1 lange gedrueckt -> INIT

	// --- Lauflicht im Schritt INIT ---
	fbTaktLauflicht			: TON;
	nLauflicht				: INT := 1;
	aLed					: ARRAY[1..4] OF BOOL;

	// --- Messdaten ---
	stDurchlauf				: ST_Durchlauf;		// laufender Durchlauf
	stDurchlaufLeer			: ST_Durchlauf;		// wird nie beschrieben, dient zum Leeren
	nTempIndex				: INT;

	// --- Hilfsvariablen ---
	eNeuerFehler			: E_Fehlercode;
	bDurchlaufAbschliessen	: BOOL;
	i						: INT;
END_VAR
// --8<-- [end:FB_Prozess-dekl]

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
		ELSIF bFreigabe AND (fGewicht > GVL_Param.fGewichtSchwelle) THEN
			// Verriegelung: ohne Freigabe startet kein neuer Durchlauf
			stDurchlauf := stDurchlaufLeer;		// neuer Durchlauf beginnt
			stDurchlauf.nStartUtc := F_GetSystemTime();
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
	E_Schritt.WIEGEN_WARTEN:		aLed[1] := bBlinkLangsam AND bFreigabe;	// aus = keine Freigabe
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
// Verriegelung: ein neuer Durchlauf startet nur, wenn die Datenbank
// verbunden ist (Wert aus dem letzten Zyklus) - abschaltbar ueber bDbPflicht
fbProzess(
	bFreigabe     := fbDatenbank.bVerbunden OR NOT GVL_Param.bDbPflicht,
	stParameter   := fbDatenbank.stParameter,
	bBlinkLangsam := bBlinkLangsam,
	bBlinkSchnell := bBlinkSchnell);

// Datenbank: Schalter 5 schaltet die Verbindung, LED 5 zeigt den Status.
// Jeder beendete Durchlauf wird an die Datenbankanbindung uebergeben.
fbDatenbank(
	bVerbinden       := GVL.bS14,
	bDurchlaufFertig := fbProzess.bDurchlaufFertig,
	stDurchlauf      := fbProzess.stLetzterDurchlauf,
	nParametersatzWahl := GVL_Param.nParametersatzWahl,
	bBlinkLangsam    := bBlinkLangsam,
	bBlinkSchnell := bBlinkSchnell);
GVL.bLED14 := fbDatenbank.bLed;
// --8<-- [end:MAIN-impl]

