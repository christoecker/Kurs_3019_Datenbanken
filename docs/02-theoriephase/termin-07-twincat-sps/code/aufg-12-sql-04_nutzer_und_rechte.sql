-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 04: Technischer Nutzer fuer die SPS mit minimalen Rechten
-- Voraussetzung: 02_tabellen_anlegen.sql
--
-- Die SPS meldet sich ueber den TwinCAT Database Server mit diesem
-- Login an. Sie darf nur das, was der Prozess braucht:
--   - Messdaten einfuegen (INSERT), aber nichts aendern oder loeschen
--   - die ID eines Durchlaufs und die hoechste sps_lfd_nr lesen
--     (ueber die Sicht V_DURCHLAUF_NR, nicht ueber die Tabelle)
--   - die Prozessparameter lesen
-- Alle Rechte haengen an der Rolle r_sps, nicht am Benutzer selbst.
-- Das Skript ist wiederholbar (vorhandene Objekte werden entfernt).
-- =====================================================================

-- ---------------------------------------------------------------------
-- Aufraeumen (fuer wiederholtes Ausfuehren)
-- ---------------------------------------------------------------------
USE Demonstrator;
GO
DROP USER IF EXISTS u_sps;
DROP ROLE IF EXISTS r_sps;
GO
USE master;
GO
-- Offene Sitzungen von l_sps beenden (z. B. vom TwinCAT Database Server),
-- sonst scheitert DROP LOGIN. Der Database Server verbindet sich bei
-- Bedarf von selbst neu.
DECLARE @sql NVARCHAR(MAX) = N'';
SELECT @sql += N'KILL ' + CAST(session_id AS NVARCHAR(10)) + N'; '
FROM sys.dm_exec_sessions
WHERE login_name = N'l_sps';
EXEC (@sql);
GO
IF SUSER_ID(N'l_sps') IS NOT NULL
    DROP LOGIN l_sps;
GO

-- ---------------------------------------------------------------------
-- Schritt 1: Login auf dem Server
-- ---------------------------------------------------------------------
CREATE LOGIN l_sps WITH PASSWORD = '<Passwort aus dem Termin>',
                        DEFAULT_DATABASE = Demonstrator;
GO

-- ---------------------------------------------------------------------
-- Schritt 2: Benutzer in der Datenbank und Rolle
-- ---------------------------------------------------------------------
USE Demonstrator;
GO
CREATE USER u_sps FOR LOGIN l_sps;
CREATE ROLE r_sps;
ALTER ROLE r_sps ADD MEMBER u_sps;
GO

-- ---------------------------------------------------------------------
-- Schritt 3: Sicht mit genau den Spalten, die die SPS lesen muss
--   durchlauf_id: von der DB vergebene ID (fuer die Detailzeilen)
--   sps_lfd_nr:   hoechste Nummer = Startwert nach einem Neustart
-- Warum keine Spaltenrechte auf DURCHLAUF? In SSMS funktionieren sie,
-- ueber den TwinCAT Database Server aber nicht: Er liest beim Abfragen
-- die Struktur der ganzen Tabelle und scheitert an den gesperrten
-- Spalten. Die Sicht enthaelt nur die erlaubten Spalten.
-- ---------------------------------------------------------------------
CREATE OR ALTER VIEW V_DURCHLAUF_NR AS
    SELECT durchlauf_id, sps_lfd_nr
    FROM DURCHLAUF;
GO

-- ---------------------------------------------------------------------
-- Schritt 4: Rechte der Rolle
-- ---------------------------------------------------------------------
-- Messdaten schreiben
GRANT INSERT ON DURCHLAUF      TO r_sps;
GRANT INSERT ON WIEGUNG        TO r_sps;
GRANT INSERT ON TRANSPORT      TO r_sps;
GRANT INSERT ON HEIZVORGANG    TO r_sps;
GRANT INSERT ON TEMPERATURWERT TO r_sps;

-- ID und Nummer der Durchlaeufe lesen - nur ueber die Sicht
GRANT SELECT ON V_DURCHLAUF_NR TO r_sps;

-- Prozessparameter lesen
GRANT SELECT ON PROZESSPARAMETER TO r_sps;

-- Bewusst NICHT vergeben: UPDATE, DELETE, Schreiben in FEHLERART und
-- PROZESSPARAMETER, Lesen der Tabelle DURCHLAUF und der Messwerte,
-- Aendern der Tabellenstruktur.
GO

-- Kontrolle: welche Rechte hat die Rolle?
SELECT pr.name AS rolle, pe.permission_name AS recht,
       OBJECT_NAME(pe.major_id) AS tabelle,
       COL_NAME(pe.major_id, pe.minor_id) AS spalte
FROM sys.database_permissions pe
JOIN sys.database_principals pr ON pr.principal_id = pe.grantee_principal_id
WHERE pr.name = 'r_sps'
ORDER BY tabelle, recht, spalte;
