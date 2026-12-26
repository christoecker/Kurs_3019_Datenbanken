// --8<-- [start:struktur]
{attribute 'FieldName' := 'gewicht_g'}
fGewicht : LREAL;   // g (neu in ST_Heizvorgang)
// --8<-- [end:struktur]

// --8<-- [start:zuweisung]
aVorgang[1].fGewicht := stDurchlauf.fGewicht;
// --8<-- [end:zuweisung]
