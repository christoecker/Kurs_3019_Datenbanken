-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 07: Prozessparameter aus der Datenbank
-- Voraussetzung: 05_prozeduren.sql (nach jedem erneuten Ausfuehren von
-- 05 auch 07 wieder ausfuehren, weil 05 die Prozedur ueberschreibt)
--
-- Die SPS liest einen Parametersatz mit einem einfachen SELECT. Welcher
-- Satz gilt, waehlt die Bedienung an der Anlage (Variable
-- GVL_Param.nParametersatzWahl in der SPS). Jeder Durchlauf merkt sich
-- den Satz, mit dem er gefahren wurde (DURCHLAUF.parametersatz_id).
-- Dafuer bekommt P_DURCHLAUF_SPEICHERN den Parameter @parametersatz_id.
-- Das Skript ist wiederholbar.
-- =====================================================================
USE Demonstrator;
GO

-- ---------------------------------------------------------------------
-- P_DURCHLAUF_SPEICHERN erweitern: @parametersatz_id
-- 0 = SPS faehrt mit ihren eingebauten Startwerten -> NULL.
-- Der Standardwert 0 haelt aeltere Aufrufe ohne den Parameter lauffaehig.
-- Rechte bleiben bei CREATE OR ALTER erhalten.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.P_DURCHLAUF_SPEICHERN
    @sps_lfd_nr         INT,
    @start_filetime     BIGINT,
    @ende_filetime      BIGINT,
    @fehler_code        INT,
    @gewicht_g          REAL,
    @wiegen_ms          INT,
    @zufuhr_ms          INT,
    @zufuhr_b21_ms      INT,
    @heizen_ms          INT,
    @starttemperatur_c  REAL,
    @abtransport_ms     INT,
    @abtastung_ms       INT,
    @temperaturen       NVARCHAR(1000),
    @parametersatz_id   INT = 0
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;      -- bei jedem Fehler alles zurueckrollen

    DECLARE @id INT;

    BEGIN TRANSACTION;

    -- Kopfzeile (neu: mit welchem Parametersatz gefahren wurde)
    INSERT INTO dbo.DURCHLAUF (sps_lfd_nr, start_utc, ende_utc, fehler_code, parametersatz_id)
    VALUES (@sps_lfd_nr,
            dbo.F_FILETIME_ZU_DATETIME2(@start_filetime),
            dbo.F_FILETIME_ZU_DATETIME2(@ende_filetime),
            NULLIF(@fehler_code, 0),
            NULLIF(@parametersatz_id, 0));

    SET @id = SCOPE_IDENTITY();

    -- Schritt 1: Wiegung (gibt es in jedem Durchlauf)
    INSERT INTO dbo.WIEGUNG (durchlauf_id, gewicht_g, dauer_ms)
    VALUES (@id, NULLIF(@gewicht_g, -1), @wiegen_ms);

    -- Schritt 2: Zufuhr
    IF @zufuhr_ms >= 0
        INSERT INTO dbo.TRANSPORT (durchlauf_id, art, dauer_ms, zwischenzeit_ms)
        VALUES (@id, 'Z', @zufuhr_ms, NULLIF(@zufuhr_b21_ms, -1));

    -- Schritt 3: Heizvorgang mit Temperaturverlauf
    IF @heizen_ms >= 0
    BEGIN
        INSERT INTO dbo.HEIZVORGANG (durchlauf_id, starttemperatur_c, dauer_ms)
        VALUES (@id, @starttemperatur_c, @heizen_ms);

        -- OPENJSON zerlegt die Liste in Zeilen; [key] ist die Position ab 0
        INSERT INTO dbo.TEMPERATURWERT (durchlauf_id, lfd_nr, zeitversatz_ms, temperatur_c)
        SELECT  @id,
                CAST([key] AS SMALLINT) + 1,
                CAST([key] AS INT) * @abtastung_ms,
                CAST(CAST([value] AS INT) / 10.0 AS DECIMAL(4,1))
        FROM OPENJSON(@temperaturen);
    END;

    -- Schritt 4: Abtransport
    IF @abtransport_ms >= 0
        INSERT INTO dbo.TRANSPORT (durchlauf_id, art, dauer_ms, zwischenzeit_ms)
        VALUES (@id, 'A', @abtransport_ms, NULL);

    COMMIT TRANSACTION;
END;
GO

-- ---------------------------------------------------------------------
-- Zweiter Parametersatz fuer die Vorfuehrung: Zieltemperatur 33 statt 35
-- Grad C. Wird nur angelegt, wenn es noch keinen Satz mit 33 Grad gibt.
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT * FROM dbo.PROZESSPARAMETER WHERE temp_ziel_c = 33.0)
    INSERT INTO dbo.PROZESSPARAMETER (
        gewicht_schwelle_g, temp_freigabe_c, temp_ziel_c,
        timeout_wiegen_ms, timeout_zufuhr_ms, timeout_heizen_ms,
        timeout_abtransport_ms, abtastung_ms)
    VALUES (5.0, 32.0, 33.0, 5000, 10000, 10000, 5000, 200);
GO

SELECT * FROM dbo.PROZESSPARAMETER;

-- ---------------------------------------------------------------------
-- Kontrolle als SPS-Benutzer: genau das SELECT, das die SPS sendet.
-- DECIMAL-Spalten werden in REAL umgewandelt, weil der Database Server
-- DECIMAL nicht direkt in einen SPS-Datentyp abbildet.
-- Spaltenreihenfolge = Reihenfolge der Elemente in ST_Parameter.
-- ---------------------------------------------------------------------
EXECUTE AS USER = 'u_sps';

SELECT parametersatz_id, CAST(gewicht_schwelle_g AS REAL), CAST(temp_freigabe_c AS REAL),
       CAST(temp_ziel_c AS REAL), timeout_wiegen_ms, timeout_zufuhr_ms, timeout_heizen_ms,
       timeout_abtransport_ms, abtastung_ms
FROM dbo.PROZESSPARAMETER WHERE parametersatz_id = 1;      -- eine Zeile

SELECT parametersatz_id, CAST(gewicht_schwelle_g AS REAL), CAST(temp_freigabe_c AS REAL),
       CAST(temp_ziel_c AS REAL), timeout_wiegen_ms, timeout_zufuhr_ms, timeout_heizen_ms,
       timeout_abtransport_ms, abtastung_ms
FROM dbo.PROZESSPARAMETER WHERE parametersatz_id = 999;    -- keine Zeile

REVERT;
GO

-- ---------------------------------------------------------------------
-- Kontrolle der Prozedur (als Admin), wird wieder zurueckgerollt
-- ---------------------------------------------------------------------
BEGIN TRANSACTION;
    EXEC dbo.P_DURCHLAUF_SPEICHERN
        @sps_lfd_nr = 999999, @start_filetime = 133170048000000000,
        @ende_filetime = 133170048125000000, @fehler_code = 0,
        @gewicht_g = 25.0, @wiegen_ms = 1000, @zufuhr_ms = 3000,
        @zufuhr_b21_ms = 1500, @heizen_ms = 400, @starttemperatur_c = 28.1,
        @abtransport_ms = 2000, @abtastung_ms = 200,
        @temperaturen = N'[281,284,291]', @parametersatz_id = 1;
    SELECT sps_lfd_nr, parametersatz_id
    FROM dbo.DURCHLAUF WHERE sps_lfd_nr = 999999;              -- parametersatz_id = 1
ROLLBACK TRANSACTION;
GO
