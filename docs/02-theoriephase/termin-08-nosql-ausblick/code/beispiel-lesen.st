// --8<-- [start:abfrage]
// Die Abfrage steht als Text in der SPS. Das Präfix sagt dem
// Database Server, dass es Flux ist.
sAbfrage : STRING(500) := 'IXDB2_FLUX#from(bucket: "demonstrator") |> range(start: -35d, stop: 2h) |> filter(fn: (r) => r._measurement == "heizvorgang" and r._field == "heizdauer_s") |> group() |> sort(columns: ["_time"]) |> tail(n: 10) |> movingAverage(n: 10) |> keep(columns: ["_time", "_value"]) |> rename(columns: {_value: "mittel_s"})';
// --8<-- [end:abfrage]

// --8<-- [start:struktur]
// Die Antwort: je Spalte ein Element, in derselben Reihenfolge
TYPE ST_Trend :
STRUCT
	{attribute 'FieldName' := '_time'}
	nZeit	: ULINT;	// Zeitstempel
	{attribute 'FieldName' := 'mittel_s'}
	fMittel	: LREAL;	// s, Mittel der letzten 10 Heizdauern
END_STRUCT
END_TYPE
// --8<-- [end:struktur]

// --8<-- [start:auswerten]
// Nach dem Abfragen und Einlesen (beides dauert mehrere Zyklen)
fMittel := stTrend.fMittel;
bAlarm  := fMittel > GVL_Param.fTrendSchwelle;	// 6,0 s
// --8<-- [end:auswerten]
