-- =====================================================================
-- Termin 7 - Demonstrator Messwerterfassung
-- 02: Tabellen anlegen
--
-- Achtung: Das Skript loescht vorhandene Tabellen samt Inhalt und legt
-- sie neu an (wiederholbar fuer Tests).
-- Zeitpunkte: immer UTC, DATETIME2(3) (Millisekunden).
-- Dauern: INT in Millisekunden (wie TIME in TwinCAT).
-- =====================================================================
USE Demonstrator;
GO

-- Reihenfolge: zuerst die Tabellen, die auf andere verweisen
DROP TABLE IF EXISTS TEMPERATURWERT, HEIZVORGANG, TRANSPORT, WIEGUNG,
                     DURCHLAUF, PROZESSPARAMETER, FEHLERART;
GO

-- ---------------------------------------------------------------------
-- Stammdaten: Fehlerkatalog (Codes identisch mit E_Fehlercode in der SPS)
-- ---------------------------------------------------------------------
CREATE TABLE FEHLERART (
    fehler_code      TINYINT       NOT NULL,
    kurzbezeichnung  VARCHAR(10)   NOT NULL,
    beschreibung     VARCHAR(200)  NOT NULL,
    prozessschritt   TINYINT       NOT NULL,
    CONSTRAINT PK_FEHLERART PRIMARY KEY (fehler_code),
    CONSTRAINT UQ_FEHLERART_kurzbezeichnung UNIQUE (kurzbezeichnung),
    CONSTRAINT CK_FEHLERART_prozessschritt CHECK (prozessschritt BETWEEN 1 AND 4)
);

-- ---------------------------------------------------------------------
-- Prozessparameter: ein Parametersatz = eine Zeile, die SPS liest den
-- neuesten (gueltig_ab_utc). Alte Saetze bleiben als Historie erhalten.
-- ---------------------------------------------------------------------
CREATE TABLE PROZESSPARAMETER (
    parametersatz_id        INT IDENTITY(1,1)  NOT NULL,
    gueltig_ab_utc          DATETIME2(3)       NOT NULL
        CONSTRAINT DF_PROZESSPARAMETER_gueltig_ab DEFAULT SYSUTCDATETIME(),
    gewicht_schwelle_g      DECIMAL(6,1)       NOT NULL,
    temp_freigabe_c         DECIMAL(4,1)       NOT NULL,
    temp_ziel_c             DECIMAL(4,1)       NOT NULL,
    timeout_wiegen_ms       INT                NOT NULL,
    timeout_zufuhr_ms       INT                NOT NULL,
    timeout_heizen_ms       INT                NOT NULL,
    timeout_abtransport_ms  INT                NOT NULL,
    abtastung_ms            INT                NOT NULL,
    CONSTRAINT PK_PROZESSPARAMETER PRIMARY KEY (parametersatz_id),
    CONSTRAINT CK_PROZESSPARAMETER_temperatur CHECK (temp_freigabe_c < temp_ziel_c),
    CONSTRAINT CK_PROZESSPARAMETER_zeiten CHECK (
        timeout_wiegen_ms > 0 AND timeout_zufuhr_ms > 0 AND timeout_heizen_ms > 0
        AND timeout_abtransport_ms > 0 AND abtastung_ms > 0)
);

-- ---------------------------------------------------------------------
-- Durchlauf: Kopf eines Durchlaufs
--   durchlauf_id     vergibt die Datenbank
--   sps_lfd_nr       vergibt die SPS; UNIQUE verhindert Duplikate, wenn
--                    ein Datensatz aus dem Puffer erneut gesendet wird
--   fehler_code      NULL = regulaer beendet; der Fehlerzeitpunkt ist
--                    ende_utc, weil ein Fehler den Durchlauf sofort beendet
--   parametersatz_id NULL, solange die SPS ihre eingebauten Parameter nutzt
--   eingang_utc      Zeitpunkt, an dem der Datensatz in der DB ankam
-- ---------------------------------------------------------------------
CREATE TABLE DURCHLAUF (
    durchlauf_id      INT IDENTITY(1,1)  NOT NULL,
    sps_lfd_nr        INT                NOT NULL,
    start_utc         DATETIME2(3)       NOT NULL,
    ende_utc          DATETIME2(3)       NOT NULL,
    fehler_code       TINYINT            NULL,
    parametersatz_id  INT                NULL,
    eingang_utc       DATETIME2(3)       NOT NULL
        CONSTRAINT DF_DURCHLAUF_eingang DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_DURCHLAUF PRIMARY KEY (durchlauf_id),
    CONSTRAINT UQ_DURCHLAUF_sps_lfd_nr UNIQUE (sps_lfd_nr),
    CONSTRAINT FK_DURCHLAUF_FEHLERART FOREIGN KEY (fehler_code)
        REFERENCES FEHLERART (fehler_code),
    CONSTRAINT FK_DURCHLAUF_PROZESSPARAMETER FOREIGN KEY (parametersatz_id)
        REFERENCES PROZESSPARAMETER (parametersatz_id),
    CONSTRAINT CK_DURCHLAUF_zeit CHECK (ende_utc >= start_utc)
);

-- ---------------------------------------------------------------------
-- Schritt 1: Wiegung (1:1 zum Durchlauf, jeder Durchlauf beginnt mit Wiegen)
-- ---------------------------------------------------------------------
CREATE TABLE WIEGUNG (
    durchlauf_id  INT           NOT NULL,
    gewicht_g     DECIMAL(6,1)  NULL,       -- NULL bei Fehler F01
    dauer_ms      INT           NOT NULL,
    CONSTRAINT PK_WIEGUNG PRIMARY KEY (durchlauf_id),
    CONSTRAINT FK_WIEGUNG_DURCHLAUF FOREIGN KEY (durchlauf_id)
        REFERENCES DURCHLAUF (durchlauf_id) ON DELETE CASCADE,
    CONSTRAINT CK_WIEGUNG_dauer CHECK (dauer_ms >= 0)
);

-- ---------------------------------------------------------------------
-- Schritte 2 und 4: Transport (bis zu zwei Zeilen je Durchlauf)
--   art: 'Z' = Zufuhr zum Ofen (B20 -> B22), 'A' = Abtransport (-> B23)
--   zwischenzeit_ms: nur bei der Zufuhr (B20 -> B21)
-- ---------------------------------------------------------------------
CREATE TABLE TRANSPORT (
    durchlauf_id     INT      NOT NULL,
    art              CHAR(1)  NOT NULL,
    dauer_ms         INT      NOT NULL,
    zwischenzeit_ms  INT      NULL,
    CONSTRAINT PK_TRANSPORT PRIMARY KEY (durchlauf_id, art),
    CONSTRAINT FK_TRANSPORT_DURCHLAUF FOREIGN KEY (durchlauf_id)
        REFERENCES DURCHLAUF (durchlauf_id) ON DELETE CASCADE,
    CONSTRAINT CK_TRANSPORT_art CHECK (art IN ('Z', 'A')),
    CONSTRAINT CK_TRANSPORT_zwischenzeit CHECK (zwischenzeit_ms IS NULL OR art = 'Z'),
    CONSTRAINT CK_TRANSPORT_dauer CHECK (dauer_ms >= 0)
);

-- ---------------------------------------------------------------------
-- Schritt 3: Heizvorgang (0..1 je Durchlauf, nur wenn die Lampe an war)
-- ---------------------------------------------------------------------
CREATE TABLE HEIZVORGANG (
    durchlauf_id       INT           NOT NULL,
    starttemperatur_c  DECIMAL(4,1)  NOT NULL,
    dauer_ms           INT           NOT NULL,
    CONSTRAINT PK_HEIZVORGANG PRIMARY KEY (durchlauf_id),
    CONSTRAINT FK_HEIZVORGANG_DURCHLAUF FOREIGN KEY (durchlauf_id)
        REFERENCES DURCHLAUF (durchlauf_id) ON DELETE CASCADE,
    CONSTRAINT CK_HEIZVORGANG_dauer CHECK (dauer_ms >= 0)
);

-- ---------------------------------------------------------------------
-- Temperaturverlauf zum Heizvorgang
--   zeitversatz_ms: ab "Lampe an"; bewusst gespeichert, obwohl er sich aus
--   lfd_nr und Abtastzeit berechnen liesse - die Abtastzeit ist ein
--   aenderbarer Prozessparameter.
-- ---------------------------------------------------------------------
CREATE TABLE TEMPERATURWERT (
    durchlauf_id    INT           NOT NULL,
    lfd_nr          SMALLINT      NOT NULL,
    zeitversatz_ms  INT           NOT NULL,
    temperatur_c    DECIMAL(4,1)  NOT NULL,
    CONSTRAINT PK_TEMPERATURWERT PRIMARY KEY (durchlauf_id, lfd_nr),
    CONSTRAINT FK_TEMPERATURWERT_HEIZVORGANG FOREIGN KEY (durchlauf_id)
        REFERENCES HEIZVORGANG (durchlauf_id) ON DELETE CASCADE,
    CONSTRAINT CK_TEMPERATURWERT_lfd_nr CHECK (lfd_nr >= 1),
    CONSTRAINT CK_TEMPERATURWERT_zeitversatz CHECK (zeitversatz_ms >= 0)
);
GO
