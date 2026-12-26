# Termin 8 - legt in InfluxDB 2 das Dashboard "Condition Monitoring" und die
# zeitgesteuerte Prüfung (Task) "Heizlampe überwachen" an. Vorhandene
# Objekte mit genau diesen Namen werden ersetzt.
#
# Die Gegenüberstellung der Heizkurven läuft im Data Explorer, siehe
# demo-heizkurven.flux.
param(
    [string]$Url       = 'http://localhost:8086',
    [string]$Org       = 'Hellwig',
    [string]$Bucket    = 'demonstrator',
    [double]$Schwelle  = 6.0,      # s, Mittel der letzten 10 Heizvorgänge
    [switch]$NurAnzeigen           # nichts senden, nur die Abfragen zeigen
)
$ErrorActionPreference = 'Stop'
$grenze = $Schwelle.ToString('F1', [cultureinfo]::InvariantCulture)

$daten = @"
from(bucket: "$Bucket")
  |> range(start: -35d, stop: 2h)
  |> filter(fn: (r) => r._measurement == "heizvorgang" and r._field == "heizdauer_s")
  |> group(columns: ["anlage"])
  |> sort(columns: ["_time"])
"@

$einzel = @"
from(bucket: "$Bucket")
  |> range(start: v.timeRangeStart, stop: v.timeRangeStop)
  |> filter(fn: (r) => r._measurement == "heizvorgang" and r._field == "heizdauer_s")
  |> keep(columns: ["_time", "_value", "quelle"])
  |> group(columns: ["quelle"])
"@

$mittel = @"
mittel = from(bucket: "$Bucket")
  |> range(start: v.timeRangeStart, stop: v.timeRangeStop)
  |> filter(fn: (r) => r._measurement == "heizvorgang" and r._field == "heizdauer_s")
  |> group(columns: ["anlage"])
  |> sort(columns: ["_time"])
  |> movingAverage(n: 10)
  |> map(fn: (r) => ({_time: r._time, _value: r._value, linie: "Mittel der letzten 10"}))

schwelle = mittel
  |> map(fn: (r) => ({_time: r._time, _value: $grenze, linie: "Warnschwelle"}))

union(tables: [mittel, schwelle])
  |> group(columns: ["linie"])
  |> sort(columns: ["_time"])
"@

$status = "$daten`n  |> tail(n: 10)`n  |> mean()"

$alarme = @"
from(bucket: "$Bucket")
  |> range(start: v.timeRangeStart, stop: v.timeRangeStop)
  |> filter(fn: (r) => r._measurement == "alarm")
  |> group()
  |> sort(columns: ["_time"], desc: true)
  |> keep(columns: ["_time", "anlage", "_value"])
  |> rename(columns: {_value: "mittel_s"})
"@

$task = @"
option task = {name: "Heizlampe überwachen", every: 1m}

// Zeitstempel ist der des letzten Heizvorgangs: Bei jedem Lauf wird derselbe
// Punkt überschrieben, es bleibt also ein Alarm je Heizvorgang.
$daten
  |> tail(n: 10)
  |> movingAverage(n: 10)
  |> filter(fn: (r) => r._value > $grenze)
  |> map(fn: (r) => ({_time: r._time, _measurement: "alarm", _field: "mittel_s",
      _value: r._value, anlage: r.anlage}))
  |> to(bucket: "$Bucket", org: "$Org")
"@

if ($NurAnzeigen) {
    foreach ($text in $einzel, $mittel, $status, $alarme, $task) { "-----`n$text" }
    return
}

$token = $env:INFLUX_TOKEN
if (-not $token) { $token = Read-Host 'Token (einfügen per Rechtsklick)' -MaskInput }
$token = "$token".Trim()
if ($token.Length -lt 20) { throw "Der Token hat nur $($token.Length) Zeichen. Einfügen hat nicht geklappt." }

function Invoke-Influx($methode, $pfad, $inhalt) {
    $aufruf = @{ Method = $methode; Uri = "$Url/api/v2/$pfad"; Headers = @{ Authorization = "Token $token" } }
    if ($inhalt) {
        $aufruf.ContentType = 'application/json; charset=utf-8'
        $aufruf.Body = $inhalt | ConvertTo-Json -Depth 12
    }
    Invoke-RestMethod @aufruf
}

function New-Abfrage($text) {
    @{ text = $text; editMode = 'advanced'; name = ''; builderConfig = @{ buckets = @(); tags = @(); functions = @() } }
}
$farben = @(
    @{ id = 'a'; type = 'scale'; hex = '#31C0F6'; name = 'Nineteen Eighty Four'; value = 0 }
    @{ id = 'b'; type = 'scale'; hex = '#A500A5'; name = 'Nineteen Eighty Four'; value = 0 }
    @{ id = 'c'; type = 'scale'; hex = '#FF7E27'; name = 'Nineteen Eighty Four'; value = 0 }
)
function New-Achse($titel) { @{ bounds = @('', ''); label = $titel; prefix = ''; suffix = ''; base = '10'; scale = 'linear' } }
function New-Diagramm($text, $x, $achseX, $achseY) {
    @{ type = 'xy'; shape = 'chronograf-v2'; note = ''; showNoteWhenEmpty = $false
       queries = @(New-Abfrage $text); colors = $farben; legend = @{}; geom = 'line'; position = 'overlaid'
       xColumn = $x; yColumn = '_value'; axes = @{ x = (New-Achse $achseX); y = (New-Achse $achseY) } }
}

$orgId = (Invoke-Influx Get "orgs?org=$Org").orgs[0].id

# Vorhandenes mit gleichem Namen ersetzen
(Invoke-Influx Get "dashboards?orgID=$orgId").dashboards |
    Where-Object name -eq 'Condition Monitoring' |
    ForEach-Object { Invoke-Influx Delete "dashboards/$($_.id)" | Out-Null }
(Invoke-Influx Get "tasks?orgID=$orgId&limit=100").tasks |
    Where-Object name -eq 'Heizlampe überwachen' |
    ForEach-Object { Invoke-Influx Delete "tasks/$($_.id)" | Out-Null }

$dashboard = (Invoke-Influx Post 'dashboards' @{ orgID = $orgId; name = 'Condition Monitoring' }).id

function Add-Zelle($name, $x, $y, $breite, $hoehe, $ansicht) {
    $zelle = Invoke-Influx Post "dashboards/$dashboard/cells" @{ x = $x; y = $y; w = $breite; h = $hoehe }
    Invoke-Influx Patch "dashboards/$dashboard/cells/$($zelle.id)/view" @{ name = $name; properties = $ansicht } | Out-Null
}

Add-Zelle 'Heizdauer je Durchlauf'          0 0 12 4 (New-Diagramm $einzel '_time' '' 's')
Add-Zelle 'Trend: Mittel der letzten 10'    0 4 9 4 (New-Diagramm $mittel '_time' '' 's')
Add-Zelle 'Aktuell: Mittel der letzten 10'  9 4 3 4 @{
    type = 'single-stat'; shape = 'chronograf-v2'; note = ''; showNoteWhenEmpty = $false
    queries = @(New-Abfrage $status); prefix = ''; suffix = ' s'; tickPrefix = ''; tickSuffix = ''
    decimalPlaces = @{ isEnforced = $true; digits = 1 }
    colors = @(
        @{ id = 'base'; type = 'text'; hex = '#4ED8A0'; name = 'rainforest'; value = 0 }
        @{ id = 'warn'; type = 'text'; hex = '#DC4E58'; name = 'fire'; value = $Schwelle }
    )
}
Add-Zelle 'Alarme der automatischen Prüfung' 0 8 12 3 @{
    type = 'table'; shape = 'chronograf-v2'; note = ''; showNoteWhenEmpty = $false
    queries = @(New-Abfrage $alarme)
    colors = @(@{ id = 'base'; type = 'text'; hex = '#00C9FF'; name = 'laser'; value = 0 })
    tableOptions = @{ verticalTimeAxis = $true; wrapping = 'truncate'; fixFirstColumn = $false
                      sortBy = @{ internalName = '_time'; displayName = '_time'; visible = $true } }
    fieldOptions = @(); timeFormat = 'YYYY-MM-DD HH:mm:ss'
    decimalPlaces = @{ isEnforced = $true; digits = 1 }
}

Invoke-Influx Post 'tasks' @{ orgID = $orgId; status = 'active'; flux = $task } | Out-Null

Write-Host "Fertig: $Url -> Dashboards -> Condition Monitoring (Zeitraum: Past 30d)"
