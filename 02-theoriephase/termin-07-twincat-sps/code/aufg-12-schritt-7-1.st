// Termin 7 - Code-Stand nach Schritt 7.1 (kurs-07-1-verriegelung)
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

// Betriebsart: online umschaltbar, kommt bewusst NICHT aus der Datenbank
VAR_GLOBAL
	bDbPflicht				: BOOL := TRUE;		// TRUE: Durchlauf startet nur mit Datenbankverbindung
END_VAR
// --8<-- [end:GVL_Param-dekl]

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

