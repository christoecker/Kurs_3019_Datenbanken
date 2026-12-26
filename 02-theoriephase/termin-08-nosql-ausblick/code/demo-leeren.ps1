# Termin 8 - leert den Bucket "demonstrator" in InfluxDB 2 komplett (alle Messungen).
# Dashboard und Aufgabe "Heizlampe überwachen" bleiben erhalten.
#
# Aufruf: Token als Umgebungsvariable INFLUX_TOKEN setzen oder verdeckt eingeben.
param(
    [string]$Url    = 'http://localhost:8086',
    [string]$Org    = 'Hellwig',
    [string]$Bucket = 'demonstrator'
)
$ErrorActionPreference = 'Stop'

$token = $env:INFLUX_TOKEN
if (-not $token) { $token = Read-Host 'Token (einfügen per Rechtsklick)' -MaskInput }
$token = "$token".Trim()
if ($token.Length -lt 20) { throw "Der Token hat nur $($token.Length) Zeichen. Einfügen hat nicht geklappt." }

Invoke-RestMethod -Method Post -Uri "$Url/api/v2/delete?org=$Org&bucket=$Bucket" `
    -Headers @{ Authorization = "Token $token" } -ContentType 'application/json' `
    -Body '{"start":"1970-01-01T00:00:00Z","stop":"2100-01-01T00:00:00Z"}'
Write-Host "Bucket '$Bucket' geleert."
