-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 05: Prozeduren fuer die SPS
-- Voraussetzung: 02_tabellen_anlegen.sql, 04_nutzer_und_rechte.sql
-- (nach jedem erneuten Ausfuehren von 04 auch 05 wieder ausfuehren,
-- weil 04 die Rolle r_sps neu anlegt)
--
-- Die SPS ruft nur noch Prozeduren auf, statt INSERTs zu senden:
--   P_LETZTE_NR            hoechste bereits vergebene sps_lfd_nr
--   P_DURCHLAUF_SPEICHERN  einen kompletten Durchlauf in einer
--                          Transaktion speichern
-- Die Rolle r_sps bekommt dafuer EXECUTE. Die Prozeduren gehoeren wie die
-- Tabellen dem Schema dbo; deshalb braucht r_sps keine eigenen Rechte auf
-- die Tabellen (Besitzverkettung, engl. ownership chaining).
-- Das Skript ist wiederholbar (CREATE OR ALTER).
-- =====================================================================
USE Demonstrator;
GO

-- ---------------------------------------------------------------------
-- Hilfsfunktion: Windows-FILETIME (100-ns-Schritte seit 01.01.1601, so
-- liefert sie die SPS mit F_GetSystemTime) in DATETIME2(3) umrechnen.
-- 0 ergibt NULL. DATEADD kann nur INT-Werte addieren, deshalb erst die
-- ganzen Tage, dann die Millisekunden des Tages.
-- ---------------------------------------------------------------------
CREATE OR ALTER FUNCTION dbo.F_FILETIME_ZU_DATETIME2 (@filetime BIGINT)
RETURNS DATETIME2(3)
AS
BEGIN
    IF @filetime IS NULL OR @filetime <= 0
        RETURN NULL;
    RETURN DATEADD(MILLISECOND, CAST((@filetime / 10000) % 86400000 AS INT),
           DATEADD(DAY, CAST(@filetime / 864000000000 AS INT),
                   CAST('1601-01-01' AS DATETIME2(3))));
END;
GO

-- ---------------------------------------------------------------------
-- P_LETZTE_NR: hoechste sps_lfd_nr (0, wenn noch kein Durchlauf da ist)
-- Ergebnis: eine Zeile mit einer Spalte max_nr (INT)
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.P_LETZTE_NR
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ISNULL(MAX(sps_lfd_nr), 0) AS max_nr
    FROM dbo.DURCHLAUF;
END;
GO

-- ---------------------------------------------------------------------
-- P_DURCHLAUF_SPEICHERN: Kopfzeile und Detailzeilen eines Durchlaufs
--
-- Die SPS ruft die Prozedur als Text auf:
--   EXEC dbo.P_DURCHLAUF_SPEICHERN @sps_lfd_nr = 21, ...
-- (Die typisierte Parameteruebergabe mit FB_SQLStoredProcedureEvt ist
-- am Rack an "Ungueltige Parametergroesse" gescheitert, sobald ein
-- Parameter nicht INT war.)
--
-- Fuer fehlende Werte sendet die SPS feste Ersatzwerte:
--   @fehler_code    0  = kein Fehler                    -> NULL
--   @gewicht_g     -1  = kein gueltiges Gewicht (F01)   -> NULL
--   @..._ms        -1  = Schritt nicht begonnen         -> keine Zeile
--   @zufuhr_b21_ms -1  = B21 nicht erreicht             -> NULL
-- @temperaturen: JSON-Liste der Messwerte in Zehntelgrad, z. B. '[281,283,289]'
-- (erster Wert bei Zeitversatz 0, danach im Abstand @abtastung_ms)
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
    @temperaturen       NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;      -- bei jedem Fehler alles zurueckrollen

    DECLARE @id INT;

    BEGIN TRANSACTION;

    -- Kopfzeile
    INSERT INTO dbo.DURCHLAUF (sps_lfd_nr, start_utc, ende_utc, fehler_code)
    VALUES (@sps_lfd_nr,
            dbo.F_FILETIME_ZU_DATETIME2(@start_filetime),
            dbo.F_FILETIME_ZU_DATETIME2(@ende_filetime),
            NULLIF(@fehler_code, 0));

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
-- Rechte: die SPS darf beide Prozeduren ausfuehren
-- (die bisherigen INSERT-Rechte entzieht spaeter 06_rechte_nur_execute.sql)
-- ---------------------------------------------------------------------
GRANT EXECUTE ON dbo.P_LETZTE_NR TO r_sps;
GRANT EXECUTE ON dbo.P_DURCHLAUF_SPEICHERN TO r_sps;
GO

-- ---------------------------------------------------------------------
-- Kontrolle (als Admin): Aufruf ohne SPS, wird wieder zurueckgerollt
-- ---------------------------------------------------------------------
EXEC dbo.P_LETZTE_NR;

BEGIN TRANSACTION;
    -- 133170048000000000 = 2023-01-01 00:00:00 UTC
    EXEC dbo.P_DURCHLAUF_SPEICHERN
        @sps_lfd_nr = 999999, @start_filetime = 133170048000000000,
        @ende_filetime = 133170048125000000, @fehler_code = 0,
        @gewicht_g = 25.0, @wiegen_ms = 1000, @zufuhr_ms = 3000,
        @zufuhr_b21_ms = 1500, @heizen_ms = 400, @starttemperatur_c = 28.1,
        @abtransport_ms = 2000, @abtastung_ms = 200,
        @temperaturen = N'[281,284,291]';
    SELECT * FROM dbo.DURCHLAUF WHERE sps_lfd_nr = 999999;    -- ende 00:00:12.500
    SELECT t.* FROM dbo.TEMPERATURWERT t
    JOIN dbo.DURCHLAUF d ON d.durchlauf_id = t.durchlauf_id
    WHERE d.sps_lfd_nr = 999999;                               -- 3 Werte, 0/200/400 ms
ROLLBACK TRANSACTION;
GO
