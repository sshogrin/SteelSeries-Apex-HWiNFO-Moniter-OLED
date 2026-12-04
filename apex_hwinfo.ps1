# C:\Scripts\ApexMonitor\apex_monitor.ps1
$ErrorActionPreference = "SilentlyContinue"

# Prevent duplicate background instances
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, "Global\HWINFO_APEX_MON_Mutex", [ref]$createdNew)
if (-not $createdNew) { exit 0 }

Add-Type -AssemblyName System.Drawing

# 1. Locate SteelSeries GG local API port
$corePropsPath = "$env:ProgramData\SteelSeries\SteelSeries Engine 3\coreProps.json"
while (-not (Test-Path $corePropsPath)) { Start-Sleep -Seconds 5 }

$baseUrl = $null
while (-not $baseUrl) {
    try {
        $coreProps = Get-Content $corePropsPath -Raw | ConvertFrom-Json
        if ($coreProps.address) {
            $baseUrl = "http://$($coreProps.address)"
        }
    } catch { }
    if (-not $baseUrl) { Start-Sleep -Seconds 3 }
}

# 2. Register App & 128x40 Bitmap OLED Event with SteelSeries GG (retry until GG API is ready)
$appId = "HWINFO_APEX_MON"
$eventName = "SYS_STATS_BMP"

$registered = $false
while (-not $registered) {
    try {
        Invoke-RestMethod -Uri "$baseUrl/game_metadata" -Method Post -ContentType "application/json" -Body (@{
            game = $appId
            game_display_name = "HWiNFO64 OLED Monitor"
            developer = "sshogrin"
        } | ConvertTo-Json) | Out-Null
        $registered = $true
    } catch {
        Start-Sleep -Seconds 3
    }
}

$blankImage = New-Object int[] 640
$bindPayload = @{
    game = $appId
    event = $eventName
    value_optional = $true
    handlers = @(
        @{
            "device-type" = "screened-128x40"
            zone = "one"
            mode = "screen"
            datas = @(
                @{
                    "has-text" = $false
                    "image-data" = $blankImage
                }
            )
        }
    )
} | ConvertTo-Json -Depth 10

Invoke-RestMethod -Uri "$baseUrl/bind_game_event" -Method Post -ContentType "application/json" -Body $bindPayload | Out-Null

# Fonts for 3-line layout (header + 2 data lines)
$fontHeader = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$fontData   = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)

# Helper: Draw crisp vector icons on the left (x: 2..28, y: 4..36)
function Draw-PageIcon($gfx, [string]$iconType) {
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 1)
    $brush = [System.Drawing.Brushes]::White
    $black = [System.Drawing.Brushes]::Black

    switch ($iconType) {
        "CPU" {
            $gfx.DrawRectangle($pen, 7, 10, 16, 16)
            $gfx.DrawRectangle($pen, 10, 13, 10, 10)
            for ($i = 9; $i -le 21; $i += 4) {
                $gfx.DrawLine($pen, $i, 6, $i, 9)
                $gfx.DrawLine($pen, $i, 27, $i, 30)
                $gfx.DrawLine($pen, 3, $i + 1, 6, $i + 1)
                $gfx.DrawLine($pen, 24, $i + 1, 27, $i + 1)
            }
        }
        "GPU" {
            $gfx.DrawLine($pen, 3, 8, 3, 31)
            $gfx.DrawLine($pen, 1, 8, 3, 8)
            $gfx.DrawRectangle($pen, 4, 11, 23, 14)
            $gfx.DrawEllipse($pen, 6, 13, 9, 9)
            $gfx.DrawEllipse($pen, 16, 13, 9, 9)
            $gfx.FillEllipse($brush, 9, 16, 3, 3)
            $gfx.FillEllipse($brush, 19, 16, 3, 3)
            $gfx.FillRectangle($brush, 7, 26, 16, 2)
        }
        "RAM" {
            $gfx.DrawRectangle($pen, 3, 12, 24, 13)
            $gfx.FillRectangle($black, 14, 24, 2, 3)
            $gfx.FillRectangle($brush, 6, 15, 4, 6)
            $gfx.FillRectangle($brush, 13, 15, 4, 6)
            $gfx.FillRectangle($brush, 20, 15, 4, 6)
            for ($x = 5; $x -le 25; $x += 2) {
                if ($x -ne 15) { $gfx.DrawLine($pen, $x, 26, $x, 27) }
            }
        }
        "TEMP" {
            $gfx.DrawRectangle($pen, 12, 5, 5, 20)
            $gfx.FillEllipse($brush, 10, 23, 9, 9)
            $gfx.FillRectangle($brush, 14, 12, 2, 13)
            $gfx.DrawLine($pen, 19, 8, 22, 8)
            $gfx.DrawLine($pen, 19, 13, 21, 13)
            $gfx.DrawLine($pen, 19, 18, 22, 18)
        }
    }
    $pen.Dispose()
}

# Helper: Render icon + 3 lines of text into a 640-byte 1-bit OLED bitmap
function New-OledPage([string]$iconType, [string]$line1, [string]$line2, [string]$line3) {
    $bmp = New-Object System.Drawing.Bitmap(128, 40)
    $gfx = [System.Drawing.Graphics]::FromImage($bmp)
    $gfx.Clear([System.Drawing.Color]::Black)
    $gfx.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::SingleBitPerPixelGridFit

    Draw-PageIcon $gfx $iconType

    $gfx.DrawString($line1, $fontHeader, [System.Drawing.Brushes]::White, 34, 0)
    $gfx.DrawString($line2, $fontData,   [System.Drawing.Brushes]::White, 34, 13)
    $gfx.DrawString($line3, $fontData,   [System.Drawing.Brushes]::White, 34, 26)
    $gfx.Dispose()

    $bytes = New-Object int[] 640
    $idx = 0
    for ($y = 0; $y -lt 40; $y++) {
        for ($xByte = 0; $xByte -lt 16; $xByte++) {
            $b = 0
            for ($bit = 0; $bit -lt 8; $bit++) {
                $px = $bmp.GetPixel(($xByte * 8) + $bit, $y)
                if ($px.R -gt 128) {
                    $b = $b -bor (1 -shl (7 - $bit))
                }
            }
            $bytes[$idx++] = $b
        }
    }
    $bmp.Dispose()
    return $bytes
}

# Helper: Read CPU Temp from HWiNFO64 free Gadget Registry key
function Get-HWiNFORegistryTemp {
    $regPath = "HKCU:\Software\HWiNFO64\VSB"
    if (-not (Test-Path $regPath)) { return "--" }
    $props = Get-ItemProperty -Path $regPath
    for ($i = 0; $i -lt 20; $i++) {
        $label = $props."Label$i"
        if ($label -match "CPU") {
            $rawVal = $props."Value$i" -replace '[^\d\.]', ''
            if ($rawVal) { return [math]::Round([double]$rawVal) }
        }
    }
    return "--"
}

# Get CPU Base Clock once for live GHz calculation
$cpuBaseMHz = (Get-CimInstance Win32_Processor | Select-Object -First 1).MaxClockSpeed

# 3. Main Loop: Update every 2s, rotate 4 pages every 4s
$tick = 0
$deg = [char]0x00B0

while ($true) {
    $cpuLoad = [math]::Round((Get-CimInstance Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average)
    $perfPct = (Get-Counter '\Processor Information(_Total)\% Processor Performance').CounterSamples[0].CookedValue
    if ($perfPct -gt 0 -and $cpuBaseMHz -gt 0) {
        $cpuGHz = "{0:N2} GHz" -f (($cpuBaseMHz * ($perfPct / 100)) / 1000)
    } else {
        $cpuGHz = "{0:N2} GHz" -f ($cpuBaseMHz / 1000)
    }

    $os = Get-CimInstance Win32_OperatingSystem
    $ramUsedGB = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
    $ramTotalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 0)
    $ramLoad = [math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100)

    $cpuTemp = Get-HWiNFORegistryTemp

    $gpuLoad = "--"
    $gpuTemp = "--"
    $gpuMHz  = "-- MHz"
    if (Get-Command "nvidia-smi" -ErrorAction SilentlyContinue) {
        $nv = (nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,clocks.current.graphics --format=csv,noheader,nounits) -split ','
        if ($nv.Count -ge 3) {
            $gpuLoad = [math]::Round([double]$nv[0].Trim())
            $gpuTemp = [math]::Round([double]$nv[1].Trim())
            $gpuMHz  = "$([math]::Round([double]$nv[2].Trim())) MHz"
        }
    }

    $page = [math]::Floor($tick / 2) % 4
    switch ($page) {
        0 { $imgData = New-OledPage "CPU"  "CPU"  "${cpuLoad}%" "${cpuGHz}" }
        1 { $imgData = New-OledPage "GPU"  "GPU"  "${gpuLoad}%" "${gpuMHz}" }
        2 { $imgData = New-OledPage "RAM"  "RAM"  "${ramLoad}%" "${ramUsedGB}/${ramTotalGB} GB" }
        3 { $imgData = New-OledPage "TEMP" "TEMP" "CPU: ${cpuTemp}${deg}C" "GPU: ${gpuTemp}${deg}C" }
    }

    $eventPayload = @{
        game = $appId
        event = $eventName
        data = @{
            value = 1
            frame = @{
                "image-data-128x40" = $imgData
            }
        }
    } | ConvertTo-Json -Depth 5 -Compress

    Invoke-RestMethod -Uri "$baseUrl/game_event" -Method Post -ContentType "application/json" -Body $eventPayload | Out-Null

    $tick++
    Start-Sleep -Seconds 2
}
