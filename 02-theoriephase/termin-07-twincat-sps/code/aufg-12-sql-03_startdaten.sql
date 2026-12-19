-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 03: Startdaten (Fehlerkatalog und erster Parametersatz)
-- Voraussetzung: 02_tabellen_anlegen.sql
-- =====================================================================
USE Demonstrator;
GO

-- Fehlerkatalog: Codes identisch mit E_Fehlercode in der SPS
INSERT INTO FEHLERART (fehler_code, kurzbezeichnung, beschreibung, prozessschritt)
VALUES
    (1, 'F01', 'Wiegen: Steady State nicht innerhalb des Zeitlimits erreicht',     1),
    (2, 'F02', 'Zufuhr: B22 nicht innerhalb des Zeitlimits erreicht',              2),
    (3, 'F03', 'Heizen: Zieltemperatur nicht innerhalb des Zeitlimits erreicht',   3),
    (4, 'F04', 'Heizen: Werkstück während des Heizens von B22 entfernt',           3),
    (5, 'F05', 'Abtransport: B23 nicht innerhalb des Zeitlimits erreicht',         4);

-- Erster Parametersatz: entspricht den Startwerten in GVL_Param der SPS
INSERT INTO PROZESSPARAMETER (
    gewicht_schwelle_g, temp_freigabe_c, temp_ziel_c,
    timeout_wiegen_ms, timeout_zufuhr_ms, timeout_heizen_ms,
    timeout_abtransport_ms, abtastung_ms)
VALUES (5.0, 32.0, 35.0, 5000, 10000, 10000, 5000, 200);
GO

SELECT * FROM FEHLERART;
SELECT * FROM PROZESSPARAMETER;
