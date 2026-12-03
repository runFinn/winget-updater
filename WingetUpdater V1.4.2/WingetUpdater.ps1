<#
  WinGet Update-Center  V.1.4.2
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
$Version = 'V.1.4.2'   # wird in Konsole und Oberflaeche angezeigt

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
$State = [hashtable]::Synchronized(@{ running = $false; items = @(); log = [System.Collections.ArrayList]::Synchronized([System.Collections.ArrayList]::new())
                                      queue = [System.Collections.ArrayList]::new() })   # Warteschlange; Zugriff nur mit Sperre auf $State.queue

# Jeder Auftrag: @{ item = <Eintrag aus $State.items>; mode = 'upgrade' | 'reinstall' | 'elevate' | 'retry' }
#   upgrade   normales Update
#   reinstall alte Version (mit Adminrechten) deinstallieren, neue installieren  (andere Installationsart)
#   elevate   Update mit Administratorrechten wiederholen                         (Deinstallation fehlgeschlagen)
#   retry     Update erneut versuchen                                             (Programm lief noch)
$UpgradeScript = {
    param($State, $Silent)
    [Console]::OutputEncoding = [Text.Encoding]::UTF8

    # winget-Fehlercodes, bei denen der Nutzer entscheiden kann, wie es weitergeht
    $Fixes = @{
        -1978335090 = 'reinstall'   # 0x8A15008E  Update nutzt andere Installationstechnologie (z. B. MSIX statt MSI)
        -1978335184 = 'elevate'     # 0x8A150030  Deinstallation der alten Version fehlgeschlagen
        -1978334975 = 'retry'       # 0x8A150101  Anwendung wird ausgefuehrt
        -1978334973 = 'retry'       # 0x8A150103  Dateien werden verwendet
        -1978334959 = 'retry'       # 0x8A150111  Anwendung wird von anderer Anwendung verwendet
    }

    function Add-Log([string]$s) { [void]$State.log.Add($s) }
    function Add-OutputLine($raw) {
        $l = (("$raw") -split "`r")[-1] -replace '[\x00-\x08\x0B-\x1F\x7F]', ''
        $l = $l.TrimEnd()
        # reine Fortschrittsbalken/Spinner nicht ins Log schreiben
        if ($l -and $l -notmatch '^[\s\-\\|/]*$' -and $l -notmatch '^[\s\u2588\u2592]+\s*[\d.,]+\s*(KB|MB|GB|%)') { Add-Log $l }
    }
    function Invoke-Winget([string[]]$a) {
        & winget @a 2>&1 | ForEach-Object { Add-OutputLine $_ }
        $LASTEXITCODE
    }
    # winget mit Administratorrechten ausfuehren (Windows fragt per UAC). Ausgabe landet in einer Temp-Datei.
    function Invoke-WingetElevated([string[]]$a) {
        $out = Join-Path $env:TEMP ('WingetUpdater-' + [guid]::NewGuid().ToString('N') + '.log')
        $list = ($a | ForEach-Object { "'" + ($_ -replace "'", "''") + "'" }) -join ','
        $cmd = "[Console]::OutputEncoding = [Text.Encoding]::UTF8; `$a = @($list); & winget @a *> '$out'; exit `$LASTEXITCODE"
        $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
        Add-Log '(mit Administratorrechten - bitte die Windows-Abfrage bestätigen)'
        try {
            $p = Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -Wait -PassThru `
                     -ArgumentList "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $enc"
        } catch {
            Add-Log 'Administratorrechte wurden nicht erteilt.'
            return $null
        }
        if (Test-Path $out) {
            Get-Content $out | ForEach-Object { Add-OutputLine $_ }
            Remove-Item $out -ErrorAction SilentlyContinue
        }
        $p.ExitCode
    }
    # Verstaendlicher Text zum Fehlercode, z. B. "Die Anwendung wird zurzeit ausgefuehrt ..."
    function Get-ErrorText($code) {
        try {
            $lines = @(& winget error -- $code 2>$null | ForEach-Object { "$_".Trim() } | Where-Object { $_ })
            if ($lines.Count -ge 2 -and $lines[0] -match '^0x[0-9a-fA-F]{8}\s*:' -and $lines[1] -ne 'unknown error') { return $lines[1] }
        } catch { }
        ''
    }
    function Get-UpgradeArgs($item) {
        $a = @('upgrade', '--id', $item.id, '--exact', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity')
        if ($item.source) { $a += @('--source', $item.source) }
        if ($item.explicit) { $a += '--include-pinned' }
        # Installierte Version unbekannt (z. B. "Unknown" oder "< 1.2"): winget verlangt --include-unknown
        if ($item.unknown) { $a += '--include-unknown' }
        if ($Silent) { $a += '--silent' }
        $a
    }

    try {
        while ($true) {
            # Naechsten Auftrag holen. Ist die Warteschlange leer, endet der Durchlauf -
            # unter Sperre, damit kein gleichzeitig eingereihter Auftrag verloren geht.
            $job = $null
            [System.Threading.Monitor]::Enter($State.queue)
            try {
                if ($State.queue.Count -gt 0) { $job = $State.queue[0]; $State.queue.RemoveAt(0) }
                else { $State.running = $false }
            } finally { [System.Threading.Monitor]::Exit($State.queue) }
            if (-not $job) { break }

            $item = $job.item; $mode = $job.mode
            # Abbruch waehrend eines laufenden Updates: nur Protokollzeile, damit sie nicht mitten in dessen Ausgabe landet
            if ($mode -eq 'note') { Add-Log "=== $($item.name) ($($item.id)): Update abgebrochen ==="; Add-Log ''; continue }
            $item.status = 'running'; $item.fix = $null; $item.errorText = ''
            $title = switch ($mode) { 'reinstall' { 'Neuinstallation' } 'elevate' { 'Update mit Administratorrechten' } 'retry' { 'Update, erneuter Versuch' } default { '' } }
            Add-Log ("=== $($item.name) ($($item.id))" + $(if ($title) { " - $title" }) + ' ===')

            $code = $null
            switch ($mode) {
                'reinstall' {
                    $u = @('uninstall', '--id', $item.id, '--exact', '--accept-source-agreements', '--disable-interactivity')
                    if ($item.source) { $u += @('--source', $item.source) }
                    if ($Silent) { $u += '--silent' }
                    Add-Log '--- Schritt 1: alte Version deinstallieren'
                    $code = Invoke-WingetElevated $u
                    if ($code -eq 0) {
                        $i = @('install', '--id', $item.id, '--exact', '--accept-source-agreements', '--accept-package-agreements', '--disable-interactivity')
                        if ($item.source) { $i += @('--source', $item.source) }
                        if ($Silent) { $i += '--silent' }
                        Add-Log '--- Schritt 2: neue Version installieren'
                        $code = Invoke-Winget $i
                    }
                }
                'elevate' { $code = Invoke-WingetElevated (Get-UpgradeArgs $item) }
                default   { $code = Invoke-Winget (Get-UpgradeArgs $item) }
            }

            $item.exitCode = $code
            if ($code -eq 0) {
                $item.status = 'ok'
                Add-Log "-> Exitcode 0 (erfolgreich)"
            } else {
                $text = if ($null -ne $code) { Get-ErrorText $code } else { 'Administratorrechte wurden nicht erteilt.' }
                $item.errorText = $text
                $fix = if ($null -ne $code) { $Fixes[[int]$code] } else { $null }
                # Entscheidung anbieten beim ersten Versuch; bei "Programm laeuft noch" auch erneut
                if ($fix -and ($mode -eq 'upgrade' -or ($mode -eq 'retry' -and $fix -eq 'retry'))) {
                    $item.status = 'decision'; $item.fix = $fix   # Hinweistext dazu erzeugt die Oberflaeche
                    Add-Log ("-> Exitcode $code (Fehler)" + $(if ($text) { ": $text" }) + ' - deine Entscheidung ist nötig.')
                } else {
                    $item.status = 'error'
                    Add-Log ("-> Exitcode $code (Fehler)" + $(if ($text) { ": $text" }))
                }
            }
            Add-Log ''
        }
    } catch {
        Add-Log "FEHLER: $_"
        [System.Threading.Monitor]::Enter($State.queue)
        try {
            foreach ($j in $State.queue) { if ($j.mode -ne 'note') { $j.item.status = 'error' } }
            $State.queue.Clear(); $State.running = $false
        } finally { [System.Threading.Monitor]::Exit($State.queue) }
    }
}

# Auftraege einreihen. Laeuft gerade nichts, startet ein neuer Durchlauf im Hintergrund;
# sonst arbeitet der laufende Durchlauf sie anschliessend ab (nie zwei winget-Installationen gleichzeitig).
function Start-Jobs($jobs) {
    [System.Threading.Monitor]::Enter($State.queue)
    try {
        foreach ($j in @($jobs)) { [void]$State.queue.Add($j) }
        if (-not $State.running) {
            $State.running = $true
            $ps = [powershell]::Create()
            [void]$ps.AddScript($UpgradeScript).AddArgument($State).AddArgument([bool]$State.silent)
            [void]$ps.BeginInvoke()
        }
    } finally { [System.Threading.Monitor]::Exit($State.queue) }
}

function Start-Upgrade($pkgs, [bool]$silent) {
    $State.items = @($pkgs | ForEach-Object {
        [hashtable]::Synchronized(@{ id = $_.id; name = $_.name; source = $_.source; explicit = [bool]$_.explicit; unknown = ("$($_.version)" -notmatch '^\d')
                                     status = 'pending'; exitCode = $null; fix = $null; errorText = '' })
    })
    $State.log.Clear()
    $State.silent = $silent
    Start-Jobs @($State.items | ForEach-Object { @{ item = $_; mode = 'upgrade' } })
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
                    $statusItems = @($State.items | ForEach-Object { @{ id = $_.id; name = $_.name; status = $_.status; exitCode = $_.exitCode; fix = $_.fix; errorText = $_.errorText } })
                    Send-Json $ctx @{
                        running = [bool]$State.running
                        items   = $statusItems
                        log     = $newLines
                        next    = $log.Count
                    }
                }

                'POST /api/resolve' {
                    # Body: { id: "...", action: "continue" | "cancel" } - Entscheidung zu einem Paket mit bekanntem Problem
                    # auch waehrend eines laufenden Updates moeglich: "Fortsetzen" wird eingereiht
                    $body = Read-Body $ctx | ConvertFrom-Json
                    $item = @($State.items | Where-Object { $_.id -eq "$($body.id)" -and $_.status -eq 'decision' }) | Select-Object -First 1
                    if (-not $item) { Send-Json $ctx @{ error = 'Fuer dieses Paket steht keine Entscheidung aus.' } 400; break }
                    if ("$($body.action)" -eq 'continue') {
                        Write-Host "$(Get-Date -f HH:mm:ss)  Fortsetzen ($($item.fix)): $($item.id)"
                        $item.status = 'pending'
                        Start-Jobs @(@{ item = $item; mode = $item.fix })
                    } else {
                        Write-Host "$(Get-Date -f HH:mm:ss)  Abgebrochen: $($item.id)"
                        $item.status = 'cancelled'
                        if ($State.running) { Start-Jobs @(@{ item = $item; mode = 'note' }) }
                        else {
                            [void]$State.log.Add("=== $($item.name) ($($item.id)): Update abgebrochen ===")
                            [void]$State.log.Add('')
                        }
                    }
                    Send-Json $ctx @{ ok = $true }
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
