// Termin 8 - Kennwerte der Heizvorgänge von der SPS, eine Zeile je
// Zeitstempel (Data Explorer, Darstellung "Table").
import "math"

from(bucket: "demonstrator")
  |> range(start: -1h, stop: 1h)
  |> filter(fn: (r) => r._measurement == "heizvorgang" and r.quelle == "sps")
  |> pivot(rowKey: ["_time"], columnKey: ["_field"], valueColumn: "_value")
  |> drop(columns: ["_start", "_stop", "_measurement", "anlage", "quelle"])
  |> map(fn: (r) => ({r with starttemperatur: math.round(x: r.starttemperatur * 100.0) / 100.0}))
  |> group()
  |> sort(columns: ["_time"])
