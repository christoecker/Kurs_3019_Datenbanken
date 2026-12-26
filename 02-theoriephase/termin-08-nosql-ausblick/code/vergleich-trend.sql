-- Gleitendes Mittel der letzten 10 Heizvorgänge in T-SQL (SQL Server)
SELECT TOP (1)
       Zeitpunkt,
       AVG(Heizdauer_s) OVER (ORDER BY Zeitpunkt
                              ROWS BETWEEN 9 PRECEDING AND CURRENT ROW) AS Mittel_s  -- (1)!
FROM   HEIZVORGANG
ORDER  BY Zeitpunkt DESC;
