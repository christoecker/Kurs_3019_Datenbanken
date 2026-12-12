-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 06: Rechte der SPS auf die Prozeduren beschraenken
-- Voraussetzung: 04_nutzer_und_rechte.sql, 05_prozeduren.sql
-- Erst ausfuehren, wenn die SPS nur noch ueber Prozeduren schreibt.
--
-- Danach darf die SPS keine Tabelle mehr direkt beschreiben oder die
-- Sicht V_DURCHLAUF_NR lesen. Sie darf nur noch:
--   - P_LETZTE_NR und P_DURCHLAUF_SPEICHERN ausfuehren (EXECUTE)
--   - die Prozessparameter lesen (SELECT auf PROZESSPARAMETER)
-- =====================================================================
USE Demonstrator;
GO

REVOKE INSERT ON dbo.DURCHLAUF      FROM r_sps;
REVOKE INSERT ON dbo.WIEGUNG        FROM r_sps;
REVOKE INSERT ON dbo.TRANSPORT      FROM r_sps;
REVOKE INSERT ON dbo.HEIZVORGANG    FROM r_sps;
REVOKE INSERT ON dbo.TEMPERATURWERT FROM r_sps;
REVOKE SELECT ON dbo.V_DURCHLAUF_NR FROM r_sps;
GO

-- ---------------------------------------------------------------------
-- Kontrolle: verbleibende Rechte der Rolle r_sps
-- erwartet: EXECUTE auf beide Prozeduren, SELECT auf PROZESSPARAMETER
-- ---------------------------------------------------------------------
SELECT  pr.name               AS rolle,
        pe.permission_name    AS recht,
        OBJECT_NAME(pe.major_id) AS objekt
FROM    sys.database_permissions pe
JOIN    sys.database_principals  pr ON pr.principal_id = pe.grantee_principal_id
WHERE   pr.name = N'r_sps'
ORDER BY objekt, recht;

-- ---------------------------------------------------------------------
-- Gegenprobe als u_sps (wird zurueckgerollt)
-- ---------------------------------------------------------------------
EXECUTE AS USER = N'u_sps';
    EXEC dbo.P_LETZTE_NR;                                   -- erlaubt
    BEGIN TRY
        INSERT INTO dbo.DURCHLAUF (sps_lfd_nr) VALUES (999999);
    END TRY
    BEGIN CATCH
        SELECT ERROR_NUMBER() AS fehler, ERROR_MESSAGE() AS meldung;  -- 229: verweigert
    END CATCH;
REVERT;
GO
