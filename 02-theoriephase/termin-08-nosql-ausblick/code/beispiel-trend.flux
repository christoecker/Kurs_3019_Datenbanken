// Condition Monitoring: Alarm auf das gleitende Mittel der letzten 10 Heizdauern
from(bucket: "demonstrator")
  |> range(start: -35d)                                       // (1)!
  |> filter(fn: (r) =>
       r._measurement == "heizvorgang" and r._field == "heizdauer_s")  // (2)!
  |> group()                                                  // (3)!
  |> sort(columns: ["_time"])
  |> tail(n: 10)                                              // (4)!
  |> movingAverage(n: 10)                                     // (5)!
  |> filter(fn: (r) => r._value > 6.0)                        // (6)!
