<#
.SYNOPSIS
    Spinning ASCII neko coin that waits for the Comiket ticket page to go live.

.DESCRIPTION
    Requests -Url every -IntervalSeconds plus a random 1-20 seconds. While it is still forwarded to the
    "coming soon" page you get a spinning neko coin. As soon as it is NOT forwarded there anymore, the
    coin turns into a giant GO BUY THE TICKETS banner and notification.mp3 (next to this script) loops.

    Browser cookies are read from cookie-header.txt (next to this script): one line with the value of the
    Cookie request header copied from Chrome DevTools. Without them the site's bot protection answers 403.

    Keys: C = check now, Q = quit. On the alert screen: any key = silence, R = resume watching.
    Run it in a normal PowerShell / Windows Terminal window (not the ISE).

.NOTES
    Place notification.mp3 and cookie-header.txt next to this script.
    powershell -NoProfile -ExecutionPolicy Bypass -File .\ComiketTicketPingerV3.ps1
    powershell .\ComiketTicketPingerV3.ps1 -TestAlert    # preview the alert screen and sound right away
    powershell .\ComiketTicketPingerV3.ps1 -Url 'https://eplus.tickets/en/' #test it works by going to a non blocked url
    
#>
param(
    [string]$Url = 'https://eplus.tickets/comiket/',
    [string]$ComingSoonUrl = 'https://eplus.tickets/en/sf/ibt/sys/comingsoon.html',
    [int]$IntervalSeconds = 60,
    [int]$MinJitterSeconds = 1,
    [int]$MaxJitterSeconds = 20,
    [int]$TimeoutSeconds = 20,
    [string]$SoundFile,
    [string]$CookieFile,
    [string]$UserAgent = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36',
    [switch]$TestAlert
)

try { $null = [Console]::WindowWidth } catch {
    Write-Error 'Please run this in a normal PowerShell / Windows Terminal window (not the ISE).'
    return
}
if ($PSVersionTable.PSVersion.Major -lt 6) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
}

# ---------------------------------------------------------------- cookies
$baseDir = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
if (-not $SoundFile) { $SoundFile = Join-Path $baseDir 'notification.mp3' }
if (-not $CookieFile) { $CookieFile = Join-Path $baseDir 'cookie-header.txt' }

# Shared between all checks so cookies the server refreshes (ak_bmsc, bm_sv, ...) are reused next time.
$CookieJar = [System.Net.CookieContainer]::new()
$cookieCount = 0
if (Test-Path -LiteralPath $CookieFile) {
    $raw = (Get-Content -LiteralPath $CookieFile -Raw).Trim() -replace '^(?i)cookie:\s*', ''
    foreach ($pair in ($raw -split ';\s*')) {
        $i = $pair.IndexOf('=')
        if ($i -gt 0) {
            try {
                $CookieJar.Add([System.Net.Cookie]::new($pair.Substring(0, $i).Trim(), $pair.Substring($i + 1).Trim(), '/', '.eplus.tickets'))
                $cookieCount++
            } catch { }
        }
    }
}
if ($cookieCount -gt 0) { $cookieStatus = "$cookieCount cookies loaded from cookie-header.txt" }
else { $cookieStatus = "no cookies loaded ($CookieFile) - expect 403" }

# ---------------------------------------------------------------- sound
$player = $null
if (Test-Path -LiteralPath $SoundFile) {
    try {
        Add-Type -AssemblyName PresentationCore
        $soundPath = (Resolve-Path -LiteralPath $SoundFile).ProviderPath
        $player = New-Object System.Windows.Media.MediaPlayer
        $player.Open([Uri]$soundPath)
        $player.Volume = 1.0
    } catch { $player = $null }
}
if ($player) { $soundStatus = 'notification.mp3 loaded' }
elseif (Test-Path -LiteralPath $SoundFile) { $soundStatus = 'notification.mp3 could not be loaded - will beep instead' }
else { $soundStatus = "notification.mp3 not found ($SoundFile) - will beep instead" }

function Start-Alarm {
    if ($player) {
        $player.Stop()
        $player.Play()
    } else {
        try { [Console]::Beep(880, 150); [Console]::Beep(1175, 300) } catch { }
    }
}

function Stop-Alarm {
    if ($player) { $player.Stop() }
}

function Get-AlarmRepeatDelay {
    $seconds = 3
    if ($player -and $player.NaturalDuration.HasTimeSpan) { $seconds = $player.NaturalDuration.TimeSpan.TotalSeconds }
    [Math]::Max(2, $seconds + 1)
}

# ---------------------------------------------------------------- giant text (7 rows per letter)
$Font = @{
    'G' = ' #### ', '#    #', '#     ', '#  ###', '#    #', '#    #', ' #### '
    'O' = ' #### ', '#    #', '#    #', '#    #', '#    #', '#    #', ' #### '
    'B' = '##### ', '#    #', '#    #', '##### ', '#    #', '#    #', '##### '
    'U' = '#    #', '#    #', '#    #', '#    #', '#    #', '#    #', ' #### '
    'Y' = '#    #', '#    #', ' #  # ', '  ##  ', '  ##  ', '  ##  ', '  ##  '
    'T' = '######', '  ##  ', '  ##  ', '  ##  ', '  ##  ', '  ##  ', '  ##  '
    'H' = '#    #', '#    #', '#    #', '######', '#    #', '#    #', '#    #'
    'E' = '######', '#     ', '#     ', '##### ', '#     ', '#     ', '######'
    'I' = '######', '  ##  ', '  ##  ', '  ##  ', '  ##  ', '  ##  ', '######'
    'C' = ' #### ', '#    #', '#     ', '#     ', '#     ', '#    #', ' #### '
    'K' = '#    #', '#   # ', '#  #  ', '###   ', '#  #  ', '#   # ', '#    #'
    'S' = ' #### ', '#    #', '#     ', ' #### ', '     #', '#    #', ' #### '
    '!' = '##', '##', '##', '##', '##', '  ', '##'
    ' ' = '   ', '   ', '   ', '   ', '   ', '   ', '   '
}

function Get-BigText([string]$Text) {
    $rows = @('', '', '', '', '', '', '')
    foreach ($ch in $Text.ToCharArray()) {
        $glyph = $Font[[string]$ch]
        $width = [int]($glyph | Measure-Object -Property Length -Maximum).Maximum
        for ($r = 0; $r -lt 7; $r++) { $rows[$r] += $glyph[$r].PadRight($width) + ' ' }
    }
    $rows
}

$BigLine1 = Get-BigText 'GO BUY THE'
$BigLine2 = Get-BigText 'TICKETS!'

# ---------------------------------------------------------------- spinning coin (23 x 11 cells)
$CoinFace = @('', '', '/\___/\', '(  ^ ^  )', '--(   w   )--', '(_____)', '', '* N E K O *', '', '', '') |
    ForEach-Object { ((' ' * [int][Math]::Floor((23 - $_.Length) / 2.0)) + $_).PadRight(23) }

# Squeeze = 1 is the coin facing you, 0 is edge-on. The face is sampled horizontally squeezed.
function New-CoinFrame([double]$Squeeze) {
    $k = [Math]::Max([Math]::Abs($Squeeze), 0.06)
    $rx = 11.5 * $k
    $thin = $k -lt 0.12
    $rim = [Math]::Max(1, [Math]::Round($rx * 0.18))
    foreach ($i in 0..10) {
        $ny = ($i - 5) / 5.5
        $half = $rx * [Math]::Sqrt(1 - $ny * $ny)
        $left = [Math]::Ceiling(11 - $half)
        $right = [Math]::Floor(11 + $half)
        $line = [System.Text.StringBuilder]::new()
        foreach ($j in 0..22) {
            if ($j -lt $left -or $j -gt $right) { [void]$line.Append(' '); continue }
            $dx = ($j - 11) / ($rx * 0.82)
            $inside = ($dx * $dx + $ny * $ny / 0.6724) -le 1
            if ($thin -or -not $inside -or ($j - $left) -lt $rim -or ($right - $j) -lt $rim) {
                [void]$line.Append('#')
            } else {
                $src = 11 + [int][Math]::Round(($j - 11) / $k)
                if ($src -ge 0 -and $src -lt 23) { [void]$line.Append($CoinFace[$i][$src]) } else { [void]$line.Append(' ') }
            }
        }
        $line.ToString()
    }
}

$FrameCount = 32
$CoinFrames = foreach ($n in 0..($FrameCount - 1)) {
    , @(New-CoinFrame ([Math]::Cos(2 * [Math]::PI * $n / $FrameCount)))
}

# ---------------------------------------------------------------- drawing helpers
$W = [Math]::Max(40, [Math]::Min(78, [Console]::WindowWidth - 1))
$FrameHeight = 22
$palette = 'Yellow', 'Red', 'Green', 'Cyan', 'Magenta', 'White'

function New-Line([string]$Text, [string]$Color = 'Gray') {
    [pscustomobject]@{ Text = $Text; Color = $Color }
}

function Format-Center([string]$Text) {
    $pad = [int][Math]::Floor(($W - $Text.Length) / 2.0)
    if ($pad -lt 0) { $pad = 0 }
    (' ' * $pad) + $Text
}

function Show-Frame($Lines) {
    [Console]::SetCursorPosition(0, 0)
    for ($i = 0; $i -lt $FrameHeight; $i++) {
        $text = ''
        $color = 'Gray'
        if ($i -lt $Lines.Count) { $text = $Lines[$i].Text; $color = $Lines[$i].Color }
        if ($text.Length -gt $W) { $text = $text.Substring(0, $W) }
        [Console]::ForegroundColor = $color
        if ($i -lt $FrameHeight - 1) { [Console]::WriteLine($text.PadRight($W)) } else { [Console]::Write($text.PadRight($W)) }
    }
}

function Get-WatchFrame {
    $lines = [System.Collections.Generic.List[object]]::new()
    $lines.Add((New-Line (Format-Center '~ neko ticket watcher ~') 'Cyan'))
    $lines.Add((New-Line ''))
    foreach ($row in $CoinFrames[$frame % $FrameCount]) {
        $lines.Add((New-Line (Format-Center $row) 'Yellow'))
    }
    $lines.Add((New-Line ''))
    $lines.Add((New-Line "  Watching : $Url" 'White'))
    $lines.Add((New-Line "  Goal     : stop being forwarded to $ComingSoonUrl" 'DarkGray'))

    if ($last) {
        $color = 'Green'
        if ($last.State -eq 'Error') { $color = 'Red' } elseif ($last.State -eq 'Changed') { $color = 'Yellow' }
        $lines.Add((New-Line ('  Last     : {0:HH:mm:ss}  {1}' -f $last.Time, $last.Message) $color))
    } else {
        $lines.Add((New-Line '  Last     : no check has finished yet' 'DarkGray'))
    }

    if ($pending) {
        $lines.Add((New-Line ('  Next     : checking now' + ('.' * (1 + $frame % 3))) 'Cyan'))
    } else {
        $remaining = [Math]::Max(0, [int][Math]::Ceiling(($nextCheck - (Get-Date)).TotalSeconds))
        $lines.Add((New-Line ('  Next     : check #{0} in {1:00}:{2:00}' -f ($checkCount + 1), [Math]::Floor($remaining / 60.0), ($remaining % 60)) 'Gray'))
    }
    $lines.Add((New-Line "  Cookies  : $cookieStatus" 'DarkGray'))
    $lines.Add((New-Line "  Sound    : $soundStatus" 'DarkGray'))
    $lines.Add((New-Line '  Keys     : [C] check now   [Q] quit' 'DarkGray'))
    $lines
}

function Get-AlertFrame {
    $phase = [int][Math]::Floor($frame / 3.0)
    $c1 = $palette[$phase % $palette.Count]
    $c2 = $palette[($phase + 3) % $palette.Count]
    $head = if ($phase % 2 -eq 0) { 'Red' } else { 'Yellow' }
    $lines = [System.Collections.Generic.List[object]]::new()
    $lines.Add((New-Line (Format-Center '!!!  THE COMING-SOON FORWARD IS GONE  !!!') $head))
    $lines.Add((New-Line ''))
    foreach ($row in $BigLine1) { $lines.Add((New-Line (Format-Center $row) $c1)) }
    $lines.Add((New-Line ''))
    foreach ($row in $BigLine2) { $lines.Add((New-Line (Format-Center $row) $c2)) }
    $lines.Add((New-Line ''))
    $lines.Add((New-Line ('  Detected : {0:HH:mm:ss}  {1}' -f $last.Time, $last.Message) 'White'))
    $lines.Add((New-Line "  Open     : $Url" 'White'))
    $lines.Add((New-Line '  Keys     : any key = silence   [R] resume watching   [Q] quit' 'Gray'))
    $lines
}

# ---------------------------------------------------------------- page check (background runspace so the coin keeps spinning)
$CheckScript = {
    param($Url, $ComingSoonUrl, $UserAgent, $TimeoutSeconds, $CookieJar)

    $result = [pscustomobject]@{ State = 'Error'; Status = 0; FinalUrl = ''; Message = ''; Time = Get-Date }
    $handler = $null
    $client = $null
    $response = $null
    # meta-refresh or JavaScript redirect to the coming-soon page, in case the forward is not an HTTP one
    $clientRedirect = '(?is)(http-equiv\s*=\s*["'']?refresh[^>]*comingsoon|location[\w.]*\s*(=|\()\s*["''][^"'']*comingsoon)'
    # Same headers Chrome 158 sends for a normal address-bar navigation
    $browserHeaders = [ordered]@{
        'User-Agent'                = $UserAgent
        'Accept'                    = 'text/html,application/xhtml+xml,application/xml;q=0.9,image/jxl,image/avif,image/webp,image/apng,*/*;q=0.8,application/signed-exchange;v=b3;q=0.7'
        'Accept-Language'           = 'en-US,en;q=0.9,ja;q=0.8'
        'DNT'                       = '1'
        'Sec-Fetch-Dest'            = 'document'
        'Sec-Fetch-Mode'            = 'navigate'
        'Sec-Fetch-Site'            = 'none'
        'Sec-Fetch-User'            = '?1'
        'Upgrade-Insecure-Requests' = '1'
        'sec-ch-ua'                 = '"Chromium";v="158", "Not.A/Brand";v="24", "Google Chrome";v="158"'
        'sec-ch-ua-mobile'          = '?0'
        'sec-ch-ua-platform'        = '"Windows"'
    }
    try {
        Add-Type -AssemblyName System.Net.Http
        $waitPath = ([Uri]$ComingSoonUrl).AbsolutePath
        $handler = [System.Net.Http.HttpClientHandler]::new()
        $handler.AllowAutoRedirect = $false
        $handler.AutomaticDecompression = [System.Net.DecompressionMethods]::GZip -bor [System.Net.DecompressionMethods]::Deflate
        $handler.UseCookies = $true
        $handler.CookieContainer = $CookieJar
        $client = [System.Net.Http.HttpClient]::new($handler)
        $client.Timeout = [TimeSpan]::FromSeconds($TimeoutSeconds)
        $current = [Uri]$Url

        # follow redirects by hand so we can stop as soon as we land on the coming-soon page
        for ($hop = 0; $hop -le 8; $hop++) {
            $request = [System.Net.Http.HttpRequestMessage]::new([System.Net.Http.HttpMethod]::Get, $current)
            foreach ($name in $browserHeaders.Keys) {
                [void]$request.Headers.TryAddWithoutValidation($name, $browserHeaders[$name])
            }

            $response = $client.SendAsync($request).GetAwaiter().GetResult()
            $status = [int]$response.StatusCode
            $result.Status = $status
            $result.FinalUrl = $current.AbsoluteUri

            $next = $response.Headers.Location
            if ($status -ge 300 -and $status -lt 400 -and $next) {
                if (-not $next.IsAbsoluteUri) { $next = [Uri]::new($current, $next) }
                $response.Dispose()
                $response = $null
                $current = $next
                if ($current.AbsolutePath -ieq $waitPath) {
                    $result.State = 'Waiting'
                    $result.FinalUrl = $current.AbsoluteUri
                    $result.Message = "HTTP $status forward to the coming-soon page - still waiting"
                    break
                }
                continue
            }

            if ($status -ge 200 -and $status -lt 300) {
                $body = ''
                try { $body = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult() } catch { }
                if ($body -match $clientRedirect) {
                    $result.State = 'Waiting'
                    $result.Message = "HTTP $status page redirects to the coming-soon page - still waiting"
                } else {
                    $result.State = 'Changed'
                    $result.Message = "HTTP $status - NOT forwarded to the coming-soon page"
                }
            } elseif ($status -eq 403) {
                $result.Message = 'HTTP 403 - blocked by bot protection (cookies stale? recopy cookie-header.txt) - ignored'
            } else {
                $result.Message = "HTTP $status - unexpected response - ignored"
            }
            break
        }
        if ($result.State -eq 'Error' -and -not $result.Message) { $result.Message = 'too many redirects - ignored' }
    }
    catch {
        $ex = $_.Exception.GetBaseException()
        $result.Message = if ($ex -is [System.OperationCanceledException]) { 'request timed out - ignored' } else { "$($ex.Message) - ignored" }
    }
    finally {
        if ($response) { $response.Dispose() }
        if ($client) { $client.Dispose() }
        if ($handler) { $handler.Dispose() }
    }
    $result
}

function Start-Check {
    $ps = [powershell]::Create()
    [void]$ps.AddScript($CheckScript.ToString()).AddArgument($Url).AddArgument($ComingSoonUrl).AddArgument($UserAgent).AddArgument($TimeoutSeconds).AddArgument($CookieJar)
    [pscustomobject]@{ Shell = $ps; Handle = $ps.BeginInvoke() }
}

function Receive-Check($Check) {
    $result = $null
    try { $result = @($Check.Shell.EndInvoke($Check.Handle)) | Select-Object -Last 1 } catch { } finally { $Check.Shell.Dispose() }
    if (-not $result) {
        $result = [pscustomobject]@{ State = 'Error'; Status = 0; FinalUrl = ''; Message = 'check failed to run - ignored'; Time = Get-Date }
    }
    $result
}

function Get-NextCheckTime {
    (Get-Date).AddSeconds($IntervalSeconds + (Get-Random -Minimum $MinJitterSeconds -Maximum ($MaxJitterSeconds + 1)))
}

function Enter-Alert {
    $script:mode = 'Alert'
    $script:silenced = $false
    $script:nextSound = Get-Date
    $Host.UI.RawUI.WindowTitle = '*** GO BUY THE TICKETS! ***'
    Clear-Host
}

function Enter-Watching {
    $script:mode = 'Watching'
    Stop-Alarm
    $Host.UI.RawUI.WindowTitle = $originalTitle
    Clear-Host
}

# ---------------------------------------------------------------- main loop
$originalTitle = $Host.UI.RawUI.WindowTitle
$mode = 'Watching'
$frame = 0
$checkCount = 0
$pending = $null
$last = $null
$silenced = $false
$nextSound = Get-Date
$nextCheck = Get-Date    # first check happens immediately
$quit = $false

try {
    try { [Console]::CursorVisible = $false } catch { }
    Clear-Host
    if ($TestAlert) {
        $last = [pscustomobject]@{ State = 'Changed'; Status = 200; FinalUrl = $Url; Message = 'TEST ALERT - no real check was made'; Time = Get-Date }
        Enter-Alert
    }

    while (-not $quit) {
        $now = Get-Date

        while ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true).Key
            if ($key -eq 'Q') { $quit = $true }
            elseif ($mode -eq 'Alert') {
                if ($key -eq 'R') { Enter-Watching; $nextCheck = Get-NextCheckTime }
                else { $silenced = $true; Stop-Alarm }
            }
            elseif ($key -eq 'C') { $nextCheck = $now }
        }
        if ($quit) { break }

        if ($mode -eq 'Watching') {
            if ($pending -and $pending.Handle.IsCompleted) {
                $last = Receive-Check $pending
                $pending = $null
                if ($last.State -eq 'Changed') { Enter-Alert }
            }
            if ($mode -eq 'Watching' -and -not $pending -and $now -ge $nextCheck) {
                $pending = Start-Check
                $checkCount++
                $nextCheck = Get-NextCheckTime
            }
        }
        elseif (-not $silenced -and $now -ge $nextSound) {
            Start-Alarm
            $nextSound = (Get-Date).AddSeconds((Get-AlarmRepeatDelay))
        }

        if ($mode -eq 'Watching') { Show-Frame (Get-WatchFrame) } else { Show-Frame (Get-AlertFrame) }
        $frame++
        Start-Sleep -Milliseconds 90
    }
}
finally {
    Stop-Alarm
    if ($player) { $player.Close() }
    if ($pending) { [void]$pending.Shell.BeginStop($null, $null) }
    [Console]::ResetColor()
    try { [Console]::CursorVisible = $true } catch { }
    $Host.UI.RawUI.WindowTitle = $originalTitle
    Clear-Host
    Write-Host 'Neko watcher stopped.'
}