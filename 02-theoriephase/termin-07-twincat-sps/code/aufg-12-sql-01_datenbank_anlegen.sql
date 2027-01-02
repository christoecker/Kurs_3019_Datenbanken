-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 01: Datenbank anlegen
--
-- Alternative: Die Datenbank kann auch im TwinCAT Database Server
-- Configurator angelegt werden. Dann dieses Skript ueberspringen.
-- =====================================================================
USE master;
GO

IF DB_ID(N'Demonstrator') IS NULL
    CREATE DATABASE Demonstrator;
GO
