# Termin 8 - SIMULIERTE Vorgeschichte für das Condition Monitoring
#
# Schreibt Heizvorgänge der letzten Tage in InfluxDB 2. Fast alles ist
# normal, nur die letzten sechs Vorgänge sind langsamer (die Heizlampe
# lässt nach). Das Mittel der letzten 10 liegt damit noch knapp unter der
# Warnschwelle: Erst weitere langsame Läufe an der Anlage lösen den Alarm
# aus. In der ersten Woche steckt ein einzelner Ausreißer.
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
    [int]$Schlechte = 6,           # so viele Vorgänge am Ende sind langsamer
    [double]$LeistungSchlecht = 0.72,   # Lampenleistung dabei (1.0 = neu)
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
for ($tag = 0; $tag -lt $Tage; $tag++) {
    $summe = 0.0

    for ($nr = 0; $nr -lt $ProTag; $nr++) {
        $beginn = $heute.AddDays($tag - $Tage).AddHours(6).AddMinutes(30 * $nr)
        $start  = 25.0 + (Get-Streuung 0.8)
        $schlecht = ($tag * $ProTag + $nr) -ge ($Tage * $ProTag - $Schlechte)
        $leistung = if ($schlecht) { $LeistungSchlecht } else { 1.0 }
        $streuung = if ($schlecht) { 0.01 } else { 0.03 }
        if ($schlecht) { $start = 25.0 + ($start - 25.0) * 0.25 }
        $maximal = $start + 30.0 * $leistung * (1 + (Get-Streuung $streuung))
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
        $zeilen.Add("heizvorgang,$tags heizdauer_s=$($dauer.ToString('F1', $kultur)),starttemperatur=$($start.ToString('F1', $kultur)) $($beginn.ToUnixTimeMilliseconds())")
        $letzte10.Enqueue($dauer)
        if ($letzte10.Count -gt 10) { [void]$letzte10.Dequeue() }
        $mittel = ($letzte10 | Measure-Object -Average).Average
        if ($ausreisser) {
            Write-Host "Ausreißer am $($beginn.ToString('dd.MM.')): $dauer s, Mittel der letzten 10 nur $([math]::Round($mittel, 1)) s"
        }
    }
    $tagesmittel += [pscustomobject]@{
        Datum       = $heute.AddDays($tag - $Tage).ToString('dd.MM.')
        Heizdauer_s = [math]::Round($summe / $ProTag, 1)
    }
}

$tagesmittel | Where-Object { [array]::IndexOf($tagesmittel, $_) % 7 -eq 0 -or $_ -eq $tagesmittel[-1] } |
    Format-Table | Out-String | Write-Host
$anzahlVorgaenge = @($zeilen | Where-Object { $_.StartsWith('heizvorgang,') }).Count
if ($anzahlVorgaenge -ne $Tage * $ProTag) { throw "Nur $anzahlVorgaenge Heizvorgänge erzeugt, erwartet $($Tage * $ProTag)." }

Write-Host "$($zeilen.Count) Datenzeilen, $($Tage * $ProTag) Heizvorgänge"

$fenster = @($letzte10.ToArray())
Write-Host "Die letzten 10 Heizdauern: $(($fenster | ForEach-Object { $_.ToString('F1') }) -join '  ')"
Write-Host "Mittel jetzt: $([math]::Round(($fenster | Measure-Object -Average).Average, 2)) s (Schwelle 6 s)"
foreach ($n in 1..3) {
    $neu = @($fenster | Select-Object -Skip $n) + @(8.0) * $n
    Write-Host "  nach $n Live-Lauf/Läufen mit 8 s: $([math]::Round(($neu | Measure-Object -Average).Average, 2)) s"
}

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
