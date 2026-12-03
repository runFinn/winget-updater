<#
  WinGet Update-Center  V.1.3
  Startet einen lokalen Webserver (nur localhost), zeigt verfuegbare winget-Updates
  im Browser an und installiert ausgewaehlte Updates nach Bestaetigung.

  Start:  Start-WingetUpdater.cmd  (oder: powershell -ExecutionPolicy Bypass -File .\WingetUpdater.ps1)
  Ende:   Button "Beenden" in der Oberflaeche oder Strg+C im Konsolenfenster
#>
param(
    [int]$Port = 8765,
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$OutputEncoding = [Text.Encoding]::UTF8

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Host 'winget wurde nicht gefunden. Bitte "App Installer" aus dem Microsoft Store installieren.' -ForegroundColor Red
    exit 1
}

$Root   = Split-Path -Parent $MyInvocation.MyCommand.Path
$Token  = [guid]::NewGuid().ToString('N')     # schuetzt die API vor fremden Webseiten (CSRF)
$Prefix = "http://localhost:$Port/"
$Version = 'V.1.3'   # wird in Konsole und Oberflaeche angezeigt

# ---------------------------------------------------------------- Blockliste
# Pakete (exakter Name, wie winget ihn ausgibt), die nicht angezeigt werden.
# Gespeichert in blocklist.json neben dem Skript, bearbeitbar ueber die Oberflaeche.
$BlocklistFile = Join-Path $Root 'blocklist.json'

function Save-Blocklist([string[]]$names) {
    $json = ConvertTo-Json -InputObject @($names | Sort-Object -Unique) -Compress
    [IO.File]::WriteAllText($BlocklistFile, $json, (New-Object Text.UTF8Encoding $false))
}
function Read-Blocklist {
    if (-not (Test-Path $BlocklistFile)) {
        # Standard: "Dia (nur entfernen)" ist kein echtes Update (installierte Version unbekannt)
        Save-Blocklist @('Dia (nur entfernen)')
    }
    try { @([IO.File]::ReadAllText($BlocklistFile, [Text.Encoding]::UTF8) | ConvertFrom-Json | ForEach-Object { $_ } | Where-Object { "$_".Trim() } | ForEach-Object { "$_" }) }
    catch { Write-Host "blocklist.json ist ungueltig und wird ignoriert: $_" -ForegroundColor Yellow; @() }
}
$IgnoreNames = @(Read-Blocklist)

# ---------------------------------------------------------------- winget-Ausgabe parsen
function Get-CleanLines([string[]]$raw) {
    foreach ($l in $raw) {
        if ($null -eq $l) { continue }
        # Fortschrittsanzeigen ueberschreiben die Zeile per CR -> nur den letzten Teil behalten
        $l = ($l -split "`r")[-1]
        $l = $l -replace '[\x00-\x08\x0B-\x1F\x7F]', ''
        $l.TrimEnd()
    }
}

function ConvertFrom-WingetTable([string[]]$lines) {
    $result = @()
    $table  = -1
    for ($i = 0; $i -lt $lines.Count - 1; $i++) {
        if ($lines[$i + 1] -notmatch '^-{10,}$') { continue }
        $header = $lines[$i]
        $cols = [regex]::Matches($header, '\S+')
        if ($cols.Count -lt 4) { continue }
        $table++
        $hasSource = $cols.Count -ge 5
        # Eine echte Zeile reicht mindestens bis in die letzte Spalte (kleine Toleranz fuer breite Zeichen)
        $minLen = $cols[$cols.Count - 1].Index - 3
        $minTok = if ($hasSource) { 5 } else { 4 }
        $i += 2
        while ($i -lt $lines.Count) {
            $line = $lines[$i]
            $tokCount = @($line.Trim() -split '\s+').Count
            # Tabellenende: Leerzeile, Zusammenfassung ("1 Aktualisierungen verfuegbar." / "2 upgrades available.") o. ae.
            if ([string]::IsNullOrWhiteSpace($line) -or $line.Length -lt $minLen -or $tokCount -lt $minTok -or
                $line -match '^\d+\s+[^\d\s]\S*(\s+[^\d\s]\S*)*\.$') { $i--; break }
            # Von rechts parsen: robust gegen abgeschnittene Namen und breite Zeichen
            $tok = [System.Collections.Generic.List[string]]($line.Trim() -split '\s+')
            $source = ''
            if ($hasSource -and $tok.Count -ge 5) { $source = $tok[$tok.Count - 1]; $tok.RemoveAt($tok.Count - 1) }
            $avail = $tok[$tok.Count - 1]; $tok.RemoveAt($tok.Count - 1)
            $ver   = $tok[$tok.Count - 1]; $tok.RemoveAt($tok.Count - 1)
            if ($tok.Count -ge 3 -and $tok[$tok.Count - 1] -in '<', '>') {
                $ver = $tok[$tok.Count - 1] + ' ' + $ver; $tok.RemoveAt($tok.Count - 1)
            }
            $id   = $tok[$tok.Count - 1]; $tok.RemoveAt($tok.Count - 1)
            $name = ($tok -join ' ').Trim()
            if (-not $name) { $name = $id }
            $result += [pscustomobject]@{
                name      = $name
                id        = $id
                version   = $ver
                available = $avail
                source    = $source
                explicit  = ($table -gt 0)   # weitere Tabellen = Pakete, die ein explizites Upgrade benoetigen
            }
            $i++
        }
    }
    $result
}

function Get-WingetUpdates([bool]$includeUnknown) {
    $wgArgs = @('upgrade', '--accept-source-agreements', '--disable-interactivity')
    if ($includeUnknown) { $wgArgs += '--include-unknown' }
    $raw = & winget @wgArgs 2>&1 | ForEach-Object { "$_" }
    $lines = @(Get-CleanLines $raw)
    $all   = @(ConvertFrom-WingetTable $lines)
    $pkgs  = @($all | Where-Object { $IgnoreNames -notcontains $_.name })
    $ignored = @($all | Where-Object { $IgnoreNames -contains $_.name } | ForEach-Object { $_.name })
    # winget-Hinweise (z. B. zu --include-unknown) nur, wenn winget selbst keine Tabelle geliefert hat
    $notes = @()
    if ($all.Count -eq 0) {
        $notes = @($lines | Where-Object { $_ -and $_ -notmatch '^-+$' -and $_ -notmatch '^\s*[-\\|/]\s*$' } |
                   Select-Object -Last 3)
    }
    # Hinweis auf --include-unknown nur zeigen, wenn dadurch wirklich Pakete dazukommen,
    # die nicht auf der Ignorierliste stehen (sonst sieht der Nutzer danach nur "Alles aktuell")
    if (-not $includeUnknown -and ($notes -match 'include-unknown')) {
        $raw2  = & winget @($wgArgs + '--include-unknown') 2>&1 | ForEach-Object { "$_" }
        $all2  = @(ConvertFrom-WingetTable @(Get-CleanLines $raw2))
        $known = @($all | ForEach-Object { $_.id })
        $extra = @($all2 | Where-Object { $known -notcontains $_.id })
        if (@($extra | Where-Object { $IgnoreNames -notcontains $_.name }).Count -eq 0) {
            $notes = @()
            $ignored = @($ignored + @($extra | ForEach-Object { $_.name }) | Select-Object -Unique)
        }
    }
    [pscustomobject]@{ packages = $pkgs; notes = $notes; ignored = $ignored; checkedAt = (Get-Date).ToString('dd.MM.yyyy HH:mm:ss') }
}

# ---------------------------------------------------------------- Installation im Hintergrund
$State = [hashtable]::Synchronized(@{ running = $false; items = @(); log = [System.Collections.ArrayList]::Synchronized([System.Collections.ArrayList]::new()) })

$UpgradeScript = {
    param($State, $Packages, $Silent)
    [Console]::OutputEncoding = [Text.Encoding]::UTF8
    try {
        foreach ($item in $State.items) {
            $item.status = 'running'
            [void]$State.log.Add("=== $($item.name) ($($item.id)) ===")
            $a = @('upgrade', '--id', $item.id, '--exact', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity')
            if ($item.source) { $a += @('--source', $item.source) }
            if ($item.explicit) { $a += '--include-pinned' }
            # Installierte Version unbekannt (z. B. "Unknown" oder "< 1.2"): winget verlangt --include-unknown
            if ($item.unknown) { $a += '--include-unknown' }
            if ($Silent) { $a += '--silent' }
            & winget @a 2>&1 | ForEach-Object {
                $l = (("$_") -split "`r")[-1] -replace '[\x00-\x08\x0B-\x1F\x7F]', ''
                $l = $l.TrimEnd()
                # reine Fortschrittsbalken/Spinner nicht ins Log schreiben
                if ($l -and $l -notmatch '^[\s\-\\|/]*$' -and $l -notmatch '^[\s\u2588\u2592]+\s*[\d.,]+\s*(KB|MB|GB|%)') { [void]$State.log.Add($l) }
            }
            $code = $LASTEXITCODE
            $item.exitCode = $code
            $item.status = if ($code -eq 0) { 'ok' } else { 'error' }
            [void]$State.log.Add("-> Exitcode $code" + $(if ($code -eq 0) { ' (erfolgreich)' } else { ' (Fehler)' }))
            [void]$State.log.Add('')
        }
    } catch {
        [void]$State.log.Add("FEHLER: $_")
    } finally {
        $State.running = $false
    }
}

function Start-Upgrade($pkgs, [bool]$silent) {
    $State.items = @($pkgs | ForEach-Object {
        [hashtable]::Synchronized(@{ id = $_.id; name = $_.name; source = $_.source; explicit = [bool]$_.explicit; unknown = ("$($_.version)" -notmatch '^\d'); status = 'pending'; exitCode = $null })
    })
    $State.log.Clear()
    $State.running = $true
    $ps = [powershell]::Create()
    [void]$ps.AddScript($UpgradeScript).AddArgument($State).AddArgument($pkgs).AddArgument($silent)
    [void]$ps.BeginInvoke()
}

# ---------------------------------------------------------------- HTTP-Hilfen
function Send-Response($ctx, [int]$code, [string]$body, [string]$type = 'application/json; charset=utf-8') {
    $bytes = [Text.Encoding]::UTF8.GetBytes($body)
    $ctx.Response.StatusCode = $code
    $ctx.Response.ContentType = $type
    $ctx.Response.Headers.Add('Cache-Control', 'no-store')
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length)
    $ctx.Response.OutputStream.Close()
}
function Send-Json($ctx, $obj, [int]$code = 200) { Send-Response $ctx $code (ConvertTo-Json -InputObject $obj -Depth 6 -Compress) }
function Read-Body($ctx) {
    $sr = New-Object IO.StreamReader($ctx.Request.InputStream, [Text.Encoding]::UTF8)
    try { $sr.ReadToEnd() } finally { $sr.Close() }
}

# ---------------------------------------------------------------- Server
$listener = New-Object Net.HttpListener
$listener.Prefixes.Add($Prefix)
try { $listener.Start() } catch {
    # Laeuft das Tool bereits? Dann einfach dessen Seite oeffnen statt mit Fehler abzubrechen
    $running = $false
    try {
        $page = (Invoke-WebRequest $Prefix -UseBasicParsing -TimeoutSec 3).Content
        $running = $page -match 'WinGet Update-Center'
    } catch { }
    if ($running) {
        Write-Host "Das Tool laeuft bereits - oeffne $Prefix" -ForegroundColor Cyan
        if (-not $NoBrowser) { Start-Process $Prefix }
        exit 0
    }
    Write-Host "Port $Port ist belegt oder nicht verfuegbar ($Prefix)." -ForegroundColor Red
    exit 1
}

Write-Host ''
Write-Host "  WinGet Update-Center $Version laeuft auf $Prefix" -ForegroundColor Cyan
Write-Host '  Beenden mit dem Button in der Oberflaeche oder Strg+C.' -ForegroundColor DarkGray
Write-Host ''
if (-not $NoBrowser) { Start-Process $Prefix }

$lastList = @()
$stop = $false

try {
    while ($listener.IsListening -and -not $stop) {
        $async = $listener.BeginGetContext($null, $null)
        while (-not $async.AsyncWaitHandle.WaitOne(300)) { }   # haelt Strg+C reaktionsfaehig
        $ctx = $listener.EndGetContext($async)
        $req = $ctx.Request
        $path = $req.Url.AbsolutePath
        try {
            # Alle API-Aufrufe brauchen das Token aus der ausgelieferten Seite
            if ($path -like '/api/*' -and $req.Headers['X-Token'] -ne $Token) {
                Send-Json $ctx @{ error = 'Ungueltiges Token' } 403; continue
            }
            switch ("$($req.HttpMethod) $path") {
                'GET /' {
                    $html = (Get-Content -Raw -Encoding UTF8 (Join-Path $Root 'index.html')).Replace('__TOKEN__', $Token).Replace('__VERSION__', $Version)
                    Send-Response $ctx 200 $html 'text/html; charset=utf-8'
                }

                'GET /api/updates' {
                    if ($State.running) { Send-Json $ctx @{ error = 'Es laeuft gerade eine Installation.' } 409; break }
                    Write-Host "$(Get-Date -f HH:mm:ss)  Suche nach Updates ..."
                    $res = Get-WingetUpdates ($req.QueryString['unknown'] -eq '1')
                    $lastList = $res.packages
                    Write-Host "$(Get-Date -f HH:mm:ss)  $($res.packages.Count) Update(s) gefunden."
                    Send-Json $ctx $res
                }

                'POST /api/upgrade' {
                    if ($State.running) { Send-Json $ctx @{ error = 'Es laeuft bereits eine Installation.' } 409; break }
                    $body = Read-Body $ctx | ConvertFrom-Json
                    $ids = @($body.ids)
                    # Nur IDs zulassen, die zuvor von winget gemeldet wurden
                    $pkgs = @($ids | ForEach-Object { $id = $_; $lastList | Where-Object { $_.id -eq $id } | Select-Object -First 1 })
                    if ($pkgs.Count -eq 0) { Send-Json $ctx @{ error = 'Keine gueltigen Pakete ausgewaehlt.' } 400; break }
                    Write-Host "$(Get-Date -f HH:mm:ss)  Installiere: $(($pkgs | ForEach-Object id) -join ', ')"
                    Start-Upgrade $pkgs ([bool]$body.silent)
                    Send-Json $ctx @{ started = $true; count = $pkgs.Count }
                }

                'GET /api/status' {
                    $from = [int]("0" + $req.QueryString['from'])
                    $log = @($State.log.ToArray())
                    $newLines = @()
                    if ($from -lt $log.Count) { $newLines = @($log[$from..($log.Count - 1)]) }
                    $statusItems = @($State.items | ForEach-Object { @{ id = $_.id; name = $_.name; status = $_.status; exitCode = $_.exitCode } })
                    Send-Json $ctx @{
                        running = [bool]$State.running
                        items   = $statusItems
                        log     = $newLines
                        next    = $log.Count
                    }
                }

                'GET /api/blocklist' {
                    Send-Json $ctx @{ names = @($IgnoreNames) }
                }

                'POST /api/blocklist' {
                    # Body: { add: ["Name", ...], remove: ["Name", ...] }
                    $body = Read-Body $ctx | ConvertFrom-Json
                    $add = @($body.add | Where-Object { $_ } | ForEach-Object { "$_".Trim() } |
                             Where-Object { $_ -and $_.Length -le 200 })
                    $remove = @($body.remove | ForEach-Object { "$_" })
                    $new = @(@($IgnoreNames) + $add | Where-Object { $remove -notcontains $_ } | Sort-Object -Unique)
                    Save-Blocklist $new
                    $IgnoreNames = @(Read-Blocklist)
                    Write-Host "$(Get-Date -f HH:mm:ss)  Blockliste: $($IgnoreNames -join ', ')"
                    Send-Json $ctx @{ names = @($IgnoreNames) }
                }

                'POST /api/shutdown' {
                    if ($State.running) { Send-Json $ctx @{ error = 'Bitte warten, bis die Installation abgeschlossen ist.' } 409; break }
                    Send-Json $ctx @{ ok = $true }
                    $stop = $true
                }

                default { Send-Json $ctx @{ error = 'Nicht gefunden' } 404 }
            }
        } catch {
            Write-Host "Fehler: $_" -ForegroundColor Red
            try { Send-Json $ctx @{ error = "$_" } 500 } catch { }
        }
    }
} finally {
    $listener.Stop()
    $listener.Close()
    Write-Host 'WinGet Update-Center beendet.'
}
