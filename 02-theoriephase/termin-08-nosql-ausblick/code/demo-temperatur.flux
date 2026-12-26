// Termin 8 - Temperaturverlauf von der SPS, eine Zeile je Messung
// (Data Explorer, Darstellung "Table").
import "math"

from(bucket: "demonstrator")
  |> range(start: -1h, stop: 1h)
  |> filter(fn: (r) => r._measurement == "heizung" and r.quelle == "sps")
  |> pivot(rowKey: ["_time"], columnKey: ["_field"], valueColumn: "_value")
  |> drop(columns: ["_start", "_stop", "_measurement", "anlage", "quelle"])
  |> map(fn: (r) => ({r with temperatur: math.round(x: r.temperatur * 100.0) / 100.0}))
  |> group()
  |> sort(columns: ["_time"])
