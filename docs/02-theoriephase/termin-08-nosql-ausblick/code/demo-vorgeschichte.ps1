# Termin 8 - SIMULIERTE Vorgeschichte für das Condition Monitoring
#
# Schreibt Heizvorgänge der letzten Tage in InfluxDB 2. Die Heizlampe
# wird ab der zweiten Woche schleichend schwächer. In der gesunden ersten
# Woche steckt ein einzelner Ausreißer (ein sehr langsamer Heizvorgang).
#
# Measurements:  heizung      temperatur            (Verlauf, alle 200 ms)
#                heizvorgang  heizdauer_s, starttemperatur
# Tags:          anlage, quelle (simuliert; die SPS schreibt später "sps")
#
# Token: Umgebungsvariable INFLUX_TOKEN oder verdeckte Eingabe.
param(
    [string]$Url    = 'http://localhost:8086',
    [string]$Org    = 'Hellwig',
    [string]$Bucket = 'demonstrator',
    [int]$Tage      = 28,
    [int]$ProTag    = 24,          # alle 30 Minuten ab 06:00 UTC
    [double]$LeistungEnde = 0.6,   # Lampenleistung am letzten Tag (1.0 = neu)
    [switch]$NurAnzeigen,          # nichts senden, nur Kennzahlen zeigen
    [switch]$Leeren                # vorher ALLE Daten im Bucket löschen
)
$ErrorActionPreference = 'Stop'

$zielTemperatur = 35.0      # wie in PROZESSPARAMETER (Termin 7)
$abtastungMs    = 200
$tau            = 10.0      # Zeitkonstante der Erwärmung in s
$kultur         = [cultureinfo]::InvariantCulture
$zufall         = [System.Random]::new(8)   # fester Startwert: immer gleiche Daten

function Get-Streuung([double]$breite) { ($zufall.NextDouble() - 0.5) * 2 * $breite }

$zeilen = [System.Collections.Generic.List[string]]::new()
$heute  = [DateTimeOffset]::new([DateTime]::UtcNow.Date, [TimeSpan]::Zero)
$tags   = 'anlage=Testzelle,quelle=simuliert'
$tagesmittel = @()
$letzte10    = [System.Collections.Generic.Queue[double]]::new()
$ersterEinzel = $null        # erster normaler Wert über 8 s
$erstesMittel = $null        # Mittel der letzten 10 erstmals über 6 s

for ($tag = 0; $tag -lt $Tage; $tag++) {
    # erste Woche gesund, danach lässt die Leistung gleichmäßig nach
    $alterung = [math]::Max(0, $tag - 7) / [math]::Max(1, $Tage - 8)
    $leistung = 1.0 - (1.0 - $LeistungEnde) * $alterung
    $summe = 0.0

    for ($nr = 0; $nr -lt $ProTag; $nr++) {
        $beginn = $heute.AddDays($tag - $Tage).AddHours(6).AddMinutes(30 * $nr)
        $start  = 25.0 + (Get-Streuung 0.8)
        $maximal = $start + 30.0 * $leistung * (1 + (Get-Streuung 0.03))
        $ausreisser = ($tag -eq 3 -and $nr -eq 9)
        if ($ausreisser) { $maximal = $start + 30.0 * 0.57 }

        $msSeitStart = 0
        do {
            $temperatur = $start + ($maximal - $start) * (1 - [math]::Exp(-($msSeitStart / 1000.0) / $tau))
            $zeit = $beginn.AddMilliseconds($msSeitStart).ToUnixTimeMilliseconds()
            $zeilen.Add("heizung,$tags temperatur=$($temperatur.ToString('F1', $kultur)) $zeit")
            $msSeitStart += $abtastungMs
        } while ($temperatur -lt $zielTemperatur -and $msSeitStart -lt 15000)

        $dauer = ($msSeitStart - $abtastungMs) / 1000.0
        $summe += $dauer
        $letzte10.Enqueue($dauer)
        if ($letzte10.Count -gt 10) { [void]$letzte10.Dequeue() }
        $mittel = ($letzte10 | Measure-Object -Average).Average
        if ($ausreisser) {
            Write-Host "Ausreißer am $($beginn.ToString('dd.MM.')): $dauer s, Mittel der letzten 10 nur $([math]::Round($mittel, 1)) s"
        } elseif (-not $ersterEinzel -and $dauer -gt 8) { $ersterEinzel = $beginn }
        if (-not $erstesMittel -and $mittel -gt 6) { $erstesMittel = $beginn }
        $zeilen.Add("heizvorgang,$tags heizdauer_s=$($dauer.ToString('F1', $kultur)),starttemperatur=$($start.ToString('F1', $kultur)) $($beginn.ToUnixTimeMilliseconds())")
    }
    $tagesmittel += [pscustomobject]@{
        Datum       = $heute.AddDays($tag - $Tage).ToString('dd.MM.')
        Heizdauer_s = [math]::Round($summe / $ProTag, 1)
    }
}

$tagesmittel | Where-Object { [array]::IndexOf($tagesmittel, $_) % 7 -eq 0 -or $_ -eq $tagesmittel[-1] } |
    Format-Table | Out-String | Write-Host
Write-Host "$($zeilen.Count) Datenzeilen, $($Tage * $ProTag) Heizvorgänge"

Write-Host "Mittel der letzten 10 über 6 s ab $($erstesMittel.ToString('dd.MM.')), erster Einzelwert über 8 s am $($ersterEinzel.ToString('dd.MM.'))"

if ($NurAnzeigen) {
    $zeilen[0..2] + $zeilen[-1]
    return
}

$token = $env:INFLUX_TOKEN
if (-not $token) { $token = Read-Host 'Token (einfügen per Rechtsklick)' -MaskInput }
$token = "$token".Trim()
if ($token.Length -lt 20) { throw "Der Token hat nur $($token.Length) Zeichen. Einfügen hat nicht geklappt." }

if ($Leeren) {
    Invoke-RestMethod -Method Post -Uri "$Url/api/v2/delete?org=$Org&bucket=$Bucket" `
        -Headers @{ Authorization = "Token $token" } -ContentType 'application/json' `
        -Body '{"start":"1970-01-01T00:00:00Z","stop":"2100-01-01T00:00:00Z"}'
    Write-Host 'Bucket geleert.'
}

$ziel = "$Url/api/v2/write?org=$Org&bucket=$Bucket&precision=ms"
for ($i = 0; $i -lt $zeilen.Count; $i += 5000) {
    $anzahl = [math]::Min(5000, $zeilen.Count - $i)
    Invoke-RestMethod -Method Post -Uri $ziel -Headers @{ Authorization = "Token $token" } `
        -ContentType 'text/plain; charset=utf-8' -Body ($zeilen.GetRange($i, $anzahl) -join "`n")
}
Write-Host 'Fertig: simulierte Vorgeschichte geschrieben.'
