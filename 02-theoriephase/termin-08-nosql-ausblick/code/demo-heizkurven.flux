// Termin 8 - Heizkurven "gesund" und "gealtert" übereinander (Data Explorer,
// Script Editor). Passt zur Vorgeschichte aus demo-vorgeschichte.ps1.
//
// Zeitraum oben auf "Past 1m" stellen. Beide Kurven werden auf "vor
// 40 Sekunden" verschoben, damit sie in dieses Fenster fallen. Die Uhrzeit
// an der Achse ist also bedeutungslos, nur die Abstände zählen.
import "date"

heute = date.truncate(t: now(), unit: 1d)
startGesund = date.sub(d: 666h, from: heute)        // erster Tag, 06:00 UTC
startGealtert = date.sub(d: 6h30m, from: heute)     // gestern, 17:30 UTC
ziel = date.sub(d: 40s, from: now())                // gemeinsame neue Startzeit

kurveAb = (start, name) =>
    from(bucket: "demonstrator")
        |> range(start: start, stop: date.add(d: 12s, to: start))
        |> filter(fn: (r) => r._measurement == "heizung" and r.quelle == "simuliert")
        |> timeShift(duration: duration(v: int(v: ziel) - int(v: start)))
        |> map(fn: (r) => ({_time: r._time, _value: r._value, kurve: name}))

union(tables: [
    kurveAb(start: startGesund, name: "gesund"),
    kurveAb(start: startGealtert, name: "gealtert"),
])
    |> group(columns: ["kurve"])
