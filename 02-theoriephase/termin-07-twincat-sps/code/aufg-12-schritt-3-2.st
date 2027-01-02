// Termin 7 - Code-Stand nach Schritt 3.2 (kurs-03-2-verbindung)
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
// Bisher: Verbindung auf- und abbauen, Status fuer eine LED.
// Wird spaeter um Schreiben, Lesen und Pufferung erweitert.
// Die Methoden des Database Servers arbeiten asynchron: Sie liefern
// erst nach einigen Zyklen TRUE, danach wird bError ausgewertet.
FUNCTION_BLOCK FB_Datenbank
VAR_INPUT
	bVerbinden		: BOOL;		// TRUE = Verbindung aufbauen/halten, FALSE = trennen
	bBlinkLangsam	: BOOL;		// Blinktakte fuer bLed
	bBlinkSchnell	: BOOL;
END_VAR
VAR_OUTPUT
	bVerbunden		: BOOL;		// TRUE, solange die Verbindung steht
	bLed			: BOOL;		// aus: getrennt | langsam: Auf-/Abbau | an: verbunden | schnell: Fehler
	sMeldung		: STRING(255);	// Status bzw. Fehlertext vom Database Server
END_VAR
VAR
	fbSqlDatenbank	: FB_SQLDatabaseEvt(sNetID := '', tTimeout := T#5S);
	nSchritt		: INT;		// 0 getrennt, 10 verbinden, 20 verbunden,
								// 30 trennen, 90 Fehlertext holen, 99 Fehler
END_VAR
// --8<-- [end:FB_Datenbank-dekl]

// --8<-- [start:FB_Datenbank-impl]
CASE nSchritt OF

	0:	// getrennt, warten auf bVerbinden
		IF bVerbinden THEN
			sMeldung := 'Verbindung wird aufgebaut ...';
			nSchritt := 10;
		END_IF

	10:	// Verbindung aufbauen
		IF fbSqlDatenbank.Connect(hDBID := GVL_Param.N_DB_ID) THEN
			IF fbSqlDatenbank.bError THEN
				nSchritt := 90;
			ELSE
				sMeldung := 'Verbunden';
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
				nSchritt := 90;
			ELSE
				sMeldung := 'Getrennt';
				nSchritt := 0;
			END_IF
		END_IF

	90:	// Fehlertext vom Database Server holen (1031 = Deutsch)
		IF fbSqlDatenbank.ipTcResult.RequestEventText(1031, sMeldung, SIZEOF(sMeldung)) THEN
			nSchritt := 99;
		END_IF

	99:	// Fehler, quittieren mit bVerbinden = FALSE
		IF NOT bVerbinden THEN
			nSchritt := 0;
		END_IF

END_CASE

bVerbunden := (nSchritt = 20);

CASE nSchritt OF
	0:			bLed := FALSE;
	20:			bLed := TRUE;
	90, 99:		bLed := bBlinkSchnell;
ELSE
	bLed := bBlinkLangsam;
END_CASE
// --8<-- [end:FB_Datenbank-impl]

// --8<-- [start:MAIN-dekl]
// Hauptprogramm des Demonstrators: erzeugt die gemeinsamen Blinktakte und
// verbindet die Prozesssteuerung (FB_Prozess) mit der Datenbankanbindung
// (FB_Datenbank).
PROGRAM MAIN
VAR
	// --- Blinktakte fuer alle LED-Anzeigen ---
	fbTaktLangsam	: TON;
	fbTaktSchnell	: TON;
	bBlinkLangsam	: BOOL;
	bBlinkSchnell	: BOOL;

	// --- Bausteine ---
	fbProzess		: FB_Prozess;
	fbDatenbank		: FB_Datenbank;
END_VAR
// --8<-- [end:MAIN-dekl]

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

// Datenbank: Schalter 5 schaltet die Verbindung, LED 5 zeigt den Status
fbDatenbank(
	bVerbinden    := GVL.bS14,
	bBlinkLangsam := bBlinkLangsam,
	bBlinkSchnell := bBlinkSchnell);
GVL.bLED14 := fbDatenbank.bLed;
// --8<-- [end:MAIN-impl]

