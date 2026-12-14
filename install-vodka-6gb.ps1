<#
  GTA VI (Xbox build) on VODKA v0.6.3: a build tuned for 6 GB graphics cards and 16 GB RAM.
  Replaces vodka.exe with this build (vodka-win64\vodka.exe next to this script, else downloaded), sets its
  switches, the game's picture settings and the launcher's settings, and keeps a backup of everything it changes.

  Built on VODKA v0.6.3: needs the official v0.6.3 package, its launcher run once (game folder set). Best on an NVIDIA RTX card.
  Run (PowerShell):   powershell -ExecutionPolicy Bypass -File .\install-vodka-6gb.ps1
  Folder not found:   ... -File .\install-vodka-6gb.ps1 -VodkaDir 'D:\vodka-win64'
  Undo everything:    ... -File .\install-vodka-6gb.ps1 -Undo
  Do NOT press Update in the VODKA launcher afterwards: it replaces this build (and rebuilds all shaders).
#>
param(
    [string]$VodkaDir,
    [switch]$Undo,
    [string]$From = 'https://raw.githubusercontent.com/sliver-exes/vodka-6gb/v2.0-a5009a7',   # used when vodka-win64\vodka.exe is not next to this script
    [string]$AppDataDir = $env:APPDATA,    # test hook
    [switch]$SkipEnv                       # test hook: leave the user environment alone
)
$ErrorActionPreference = 'Stop'

$exeSha256 = 'FA8DBD81BAC2F4F9EEDC2D6B4B3C7B27F9DDFF4EE2694700EBE1A66D974820DD'
$vodkaData = Join-Path $AppDataDir 'app.skuza.vodka'
$settingsIni = Join-Path $vodkaData 'data\7952987A\settings.ini'
$launcherCfg = Join-Path $vodkaData 'launcher-config.json'

$picture = [ordered]@{
    frame_rate = '20'; upscaler = 'dlss'; upscaler_mode = 'balanced'; upscaler_sharpening = 'off'
    frame_generation = '3x'; frame_generator = 'dlss'; reflex = 'on'; ray_reconstruction = 'off'
    depth_of_field = 'off'; heat_haze = 'off'; crowd_density = '50%'; traffic_density = '50%'
    motion_blur = 'off'; vignette = 'off'; aim_vignette = 'off'; dark_edges = 'off'
}
$cores = [Environment]::ProcessorCount
$switches = [ordered]@{
    LARP_LAPTOP_IO_DEPTH = '16'; LARP_LAPTOP_HOLD_LOADS = '2000'; LARP_LAPTOP_GEOMETRY_FIXED = '1'
    LARP_LAPTOP_SLABS_TIGHT = '1'; LARP_TEX_BLOCK_MB = '16'; LARP_LAPTOP_COPIES_DOWN = '10'
    LARP_LAPTOP_OBJECTS_PC = '1'; LARP_LAPTOP_TIGHT_ALIGN = '1'; LARP_LAPTOP_HEAP_GIVEBACK = '2'
    LARP_LAPTOP_TEX_THREADS = '2'; LARP_LAPTOP_READ_DIRECT = '2'; LARP_LAPTOP_ARENA_DISCARD = '1'
    LARP_LAPTOP_SUBMIT_PRIO = '2'; LARP_LAPTOP_THIN_BURST = '6'; LARP_SUBMIT_AHEAD = '1'
    MIMALLOC_PURGE_DELAY = '10'; LARP_DSTORAGE_CACHE_GB = '20'; LARP_PIPELINE_BANNER = 'startup'
    LARP_PRELOAD_THREADS = [string][math]::Min(8, [math]::Max(2, $cores - 2))
    LARP_LAPTOP_STORE_ZLIB = '48'   # GB of decoded-texture store on C:; lowered below when C: is short
    LARP_DRIVER_CACHE_TRIM = 'quiet'; LARP_LAPTOP_GEOMETRY_CHUNK_KB = '256'
    # v2
    LARP_LAPTOP_HEAP_REUSE = '1'; LARP_LAPTOP_NO_THIN = '1'; LARP_LAPTOP_COPY_IDLE = '1'
    LARP_LAPTOP_NVAPI_CPU_VRAM = '1'; LARP_OBJECT_DIRECT = '1'; LARP_HEAP_DIRECT = '1'; LARP_LAPTOP_CVV_GIVEBACK = '1'
    LARP_LAPTOP_PLACE_MAP = '1'; LARP_LAPTOP_TEX_KEEP = '1'; LARP_LAPTOP_TEX_3D_LAYOUT = '1'; LARP_LAPTOP_LANE_PAIRS = '1'
    LARP_LAPTOP_INPUT_FIXES = '1'; LARP_LAPTOP_PREP_MEM_KEEP = '1'; LARP_LAPTOP_PREP_RESUME = '1'; LARP_LAPTOP_COLD_BLOBS = '1'
    LARP_LAPTOP_HEAP_PASS_AT_SUBMIT = '1'; LARP_LAPTOP_HEAP_PASS_FAST = '1'; LARP_LAPTOP_TABLE_CACHE = '1'
    LARP_LAPTOP_MEMO_RANGES = '1'; LARP_LAPTOP_INPUT_RANGES = '1'; LARP_LAPTOP_STATE_HOIST = '1'; LARP_LAPTOP_DROP_SAME = '1'
    LARP_LAPTOP_KEY_STYLE = '1'
}

function Find-Vodka {
    if ($VodkaDir) { return $VodkaDir }
    if (Test-Path $launcherCfg) {
        $exe = (Get-Content $launcherCfg -Raw | ConvertFrom-Json).paths.larpExe
        if ($exe -and (Test-Path $exe)) { return (Split-Path $exe) }
    }
    foreach ($d in "$env:USERPROFILE\Downloads", "$env:USERPROFILE\Desktop", 'C:\', 'D:\', 'C:\bin', 'C:\Games', 'D:\Games') {
        $hit = Get-ChildItem $d -Filter 'vodka-launcher.exe' -Recurse -Depth 3 -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.DirectoryName }
    }
    throw 'VODKA folder not found: run again with -VodkaDir "<folder with vodka-launcher.exe>"'
}

# Sets or adds key = value lines inside [picture], keeping every other line of the file.
function Set-IniPicture([string]$path, $values) {
    $lines = if (Test-Path $path) { @(Get-Content $path) } else { @('[picture]') }
    if (-not ($lines -match '^\s*\[picture\]\s*$')) { $lines += '[picture]' }
    $out = New-Object System.Collections.Generic.List[string]; $in = $false; $done = @{}
    foreach ($l in $lines) {
        if ($l -match '^\s*\[(.+)\]\s*$') {
            if ($in) { foreach ($k in $values.Keys) { if (-not $done[$k]) { $out.Add("$k = $($values[$k])"); $done[$k] = 1 } } }
            $in = $Matches[1] -eq 'picture'
        } elseif ($in -and $l -match '^\s*([\w]+)\s*=' -and $values.Contains($Matches[1])) {
            $out.Add("$($Matches[1]) = $($values[$Matches[1]])"); $done[$Matches[1]] = 1; continue
        }
        $out.Add($l)
    }
    if ($in) { foreach ($k in $values.Keys) { if (-not $done[$k]) { $out.Add("$k = $($values[$k])") } } }
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    [IO.File]::WriteAllText($path, (($out -join "`r`n") + "`r`n"))
}

function Send-EnvChange {
    Add-Type -Namespace W -Name E -MemberDefinition '[DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern System.IntPtr SendMessageTimeout(System.IntPtr h,uint m,System.UIntPtr w,string l,uint f,uint t,out System.UIntPtr r);' -ErrorAction SilentlyContinue
    $r = [UIntPtr]::Zero; [W.E]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$r) | Out-Null
}

$VodkaDir = Find-Vodka
$state = Join-Path $VodkaDir 'laptop-build-backup'
if (Get-Process vodka, vodka-launcher -ErrorAction SilentlyContinue) { throw 'Close the game and the VODKA launcher first.' }

if ($Undo) {
    if (-not (Test-Path "$state\undo.json")) { throw "nothing to undo (no $state\undo.json)" }
    $u = Get-Content "$state\undo.json" -Raw | ConvertFrom-Json
    Copy-Item "$state\vodka.exe" (Join-Path $VodkaDir 'vodka.exe') -Force
    foreach ($f in @(@('settings.ini', $settingsIni), @('launcher-config.json', $launcherCfg))) {
        if (Test-Path "$state\$($f[0])") { Copy-Item "$state\$($f[0])" $f[1] -Force } elseif (Test-Path $f[1]) { Remove-Item $f[1] }
    }
    if (-not $SkipEnv) {
        foreach ($p in $u.env.PSObject.Properties) {
            if ($null -eq $p.Value) { Remove-ItemProperty 'HKCU:\Environment' -Name $p.Name -ErrorAction SilentlyContinue }
            else { Set-ItemProperty 'HKCU:\Environment' -Name $p.Name -Value $p.Value }
        }
        Send-EnvChange
    }
    Remove-Item $state -Recurse -Force
    'Undone: original vodka.exe, settings, launcher settings and switches are back.'; return
}

# vodka.exe and the launcher/shader files must come from the same VODKA version (v0.7.2 changed the shader cache format)
$ver = (Get-Item (Join-Path $VodkaDir 'vodka-launcher.exe') -ErrorAction SilentlyContinue).VersionInfo.ProductVersion
if ($ver -ne '0.6.3') { Write-Warning "This build is made for the official VODKA v0.6.3 package; the launcher in $VodkaDir says '$ver'. It may not work with other versions." }
if (-not (Test-Path $launcherCfg)) { throw 'Run the VODKA launcher once (set the game folder), close it, then run this again.' }
if (Test-Path "$state\undo.json") { throw "Already installed (backup in $state). Run undo.cmd first (it also undoes v1), then install.cmd again." }

$shRoot = Join-Path $VodkaDir 'shader-replace'   # VODKA v0.6.3's own shader set: this build uses it unchanged
if (-not (Test-Path $shRoot)) { Write-Warning "$shRoot is missing: the launcher's shader setting is left as it is."; $shRoot = $null }

# vodka.exe: from the repo ZIP next to this script, else downloaded; checked against its SHA-256 either way
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('vodka-6gb-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$exe = Join-Path $PSScriptRoot 'vodka-win64\vodka.exe'
if (-not (Test-Path $exe)) {
    New-Item -ItemType Directory $tmp | Out-Null; $exe = Join-Path $tmp 'vodka.exe'
    'downloading vodka.exe (27 MB) ...'; $ProgressPreference = 'SilentlyContinue'   # the progress bar makes Windows PowerShell's download very slow
    Invoke-WebRequest "$From/vodka-win64/vodka.exe" -OutFile $exe -UseBasicParsing
}
if ((Get-FileHash $exe -Algorithm SHA256).Hash -ne $exeSha256) { throw 'vodka.exe does not match its SHA-256: download it again' }

$gpu = (Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA' | Select-Object -First 1).Name
$ramGb = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
$freeC = [math]::Round((Get-PSDrive C).Free / 1GB)
if ($freeC -lt 120) { $switches.LARP_LAPTOP_STORE_ZLIB = '16' }

# backups first
New-Item -ItemType Directory -Force $state | Out-Null
Copy-Item (Join-Path $VodkaDir 'vodka.exe') "$state\vodka.exe"
if (Test-Path $settingsIni) { Copy-Item $settingsIni "$state\settings.ini" }
Copy-Item $launcherCfg "$state\launcher-config.json"
$old = [ordered]@{}; foreach ($k in $switches.Keys) { $old[$k] = (Get-ItemProperty 'HKCU:\Environment' -Name $k -ErrorAction SilentlyContinue).$k }
@{ env = $old; at = (Get-Date).ToString('s') } | ConvertTo-Json | Set-Content "$state\undo.json"

# 1. the build
Copy-Item $exe (Join-Path $VodkaDir 'vodka.exe') -Force
Unblock-File (Join-Path $VodkaDir 'vodka.exe')   # a "Download ZIP" marks it as from the internet

# 2. picture settings (DLSS + 3x frame generation only on NVIDIA RTX)
$pic = [ordered]@{}; foreach ($k in $picture.Keys) { $pic[$k] = $picture[$k] }
if ($gpu -notmatch 'RTX') { foreach ($k in 'upscaler', 'upscaler_mode', 'frame_generation', 'frame_generator', 'reflex') { $pic.Remove($k) } }
Set-IniPicture $settingsIni $pic

# 3. launcher settings
$cfg = Get-Content $launcherCfg -Raw | ConvertFrom-Json
if ($shRoot) { $cfg.paths | Add-Member shaderReplace $shRoot -Force }   # works whether or not the launcher wrote the key
foreach ($kv in @{ dlssPreset = 'M'; useMfgUnlocker = $true; perfOverlay = $false; hidePipelineBanner = $false; skipIntro = $true; mipBias = $null }.GetEnumerator()) {
    if ($cfg.launch.PSObject.Properties[$kv.Key]) { $cfg.launch.($kv.Key) = $kv.Value } else { $cfg.launch | Add-Member $kv.Key $kv.Value }
}
$cfg | ConvertTo-Json -Depth 20 | Set-Content $launcherCfg -Encoding utf8

# 4. switches (user environment: the launcher hands them to the game)
if (-not $SkipEnv) { foreach ($k in $switches.Keys) { Set-ItemProperty 'HKCU:\Environment' -Name $k -Value $switches[$k] }; Send-EnvChange }

Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
"Installed in $VodkaDir (backup: $state)."
"GPU: $gpu | RAM: $ramGb GB | C: free $freeC GB | compile workers $($switches.LARP_PRELOAD_THREADS)"
if ($gpu -notmatch 'RTX') { 'No NVIDIA RTX card found: DLSS and frame generation settings were left to VODKA.' }
if ($ramGb -lt 16) { 'Less than 16 GB RAM: expect stutter.' }
'First start compiles shaders once (several minutes of the pipeline banner). Then play: 20 fps cap, 60 shown with 3x frame generation.'
'Do NOT press Update in the VODKA launcher. To go back: run this script with -Undo.'
