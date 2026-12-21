// --8<-- [start:struktur]
TYPE ST_Heizvorgang :
STRUCT
    {attribute 'TagName' := 'anlage'}
    sAnlage          : STRING(255) := 'Testzelle';
    {attribute 'TagName' := 'quelle'}
    sQuelle          : STRING(255) := 'sps';
    {attribute 'FieldName' := 'heizdauer_s'}
    fHeizdauer       : LREAL;   // s
    {attribute 'FieldName' := 'starttemperatur'}
    fStarttemperatur : LREAL;   // Grad C
END_STRUCT
END_TYPE
// --8<-- [end:struktur]

// --8<-- [start:befuellen]
aVorgang[1].fHeizdauer       := TIME_TO_LREAL(stDurchlauf.tHeizdauer) / 1000.0;
aVorgang[1].fStarttemperatur := stDurchlauf.fStarttemperatur;
// --8<-- [end:befuellen]
