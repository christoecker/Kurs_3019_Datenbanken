-- =====================================================================
-- Kontrolle der von der SPS geschriebenen Durchläufe (als Admin in SSMS)
-- Je Durchlauf eine Zeile mit Kopf- und Detaildaten.
-- =====================================================================
USE Demonstrator;
GO

SELECT  d.sps_lfd_nr,
        d.start_utc,
        d.ende_utc,
        f.kurzbezeichnung              AS fehler,
        d.parametersatz_id,
        w.gewicht_g,
        w.dauer_ms                     AS wiegen_ms,
        tz.zwischenzeit_ms             AS zufuhr_b21_ms,
        tz.dauer_ms                    AS zufuhr_ms,
        h.starttemperatur_c,
        h.dauer_ms                     AS heizen_ms,
        ta.dauer_ms                    AS abtransport_ms,
        DATEDIFF(ms, d.ende_utc, d.eingang_utc) AS verzoegerung_ms
FROM        DURCHLAUF   d
LEFT JOIN   FEHLERART   f  ON f.fehler_code   = d.fehler_code
LEFT JOIN   WIEGUNG     w  ON w.durchlauf_id  = d.durchlauf_id
LEFT JOIN   TRANSPORT   tz ON tz.durchlauf_id = d.durchlauf_id AND tz.art = 'Z'
LEFT JOIN   HEIZVORGANG h  ON h.durchlauf_id  = d.durchlauf_id
LEFT JOIN   TRANSPORT   ta ON ta.durchlauf_id = d.durchlauf_id AND ta.art = 'A'
ORDER BY d.sps_lfd_nr DESC;

-- ---------------------------------------------------------------------
-- Temperaturwerte je Heizvorgang: Anzahl, Minimum, Maximum
-- ---------------------------------------------------------------------
SELECT  d.sps_lfd_nr,
        COUNT(*)                AS anzahl_werte,
        MIN(t.temperatur_c)     AS min_c,
        MAX(t.temperatur_c)     AS max_c,
        MAX(t.zeitversatz_ms)   AS letzter_wert_ms
FROM        DURCHLAUF      d
JOIN        TEMPERATURWERT t ON t.durchlauf_id = d.durchlauf_id
GROUP BY d.sps_lfd_nr
ORDER BY d.sps_lfd_nr DESC;

-- ---------------------------------------------------------------------
-- Temperaturverlauf des letzten Durchlaufs mit Heizvorgang
-- ---------------------------------------------------------------------
SELECT  t.lfd_nr, t.zeitversatz_ms, t.temperatur_c
FROM    TEMPERATURWERT t
WHERE   t.durchlauf_id = (SELECT MAX(durchlauf_id) FROM TEMPERATURWERT)
ORDER BY t.lfd_nr;
