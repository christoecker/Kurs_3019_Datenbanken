-- =====================================================================
-- Termin 7 - Schritt 5.1: Was passiert, wenn mitten im Schreiben ein
-- Fehler auftritt? (als sa in SSMS ausfuehren)
-- =====================================================================
USE Demonstrator;
GO

-- --8<-- [start:entziehen]
-- Der SPS das Schreiben in TEMPERATURWERT verbieten.
-- Alle anderen Tabellen darf sie weiterhin beschreiben.
REVOKE INSERT ON dbo.TEMPERATURWERT FROM r_sps;
-- --8<-- [end:entziehen]
GO

-- --8<-- [start:zurueck]
-- Nach dem Versuch: das Recht wieder vergeben
GRANT INSERT ON dbo.TEMPERATURWERT TO r_sps;
-- --8<-- [end:zurueck]
GO
