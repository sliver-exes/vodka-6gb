<#
  vodka-6gb installer. Run in PowerShell:
    irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/install.ps1 | iex
  With a path instead of the file picker:
    & ([scriptblock]::Create((irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/install.ps1))) 'D:\vodka-win64\vodka.exe'
  Undo: irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/uninstall.ps1 | iex
#>
param([string]$Path, [string]$Release = 'https://github.com/sliver-exes/vodka-6gb/releases/latest/download')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # the progress bar makes Windows PowerShell 5.1 downloads very slow
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

'vodka-6gb: replaces VODKA v0.6.3''s vodka.exe with a build tuned for 6 GB NVIDIA laptop cards (unofficial, use at your own risk).'
'It checks your VODKA and game versions first, downloads vodka.exe from the latest GitHub release, checks its SHA-256, keeps your original as vodka.exe.original-<date>,'
'and sets the build''s LARP_* switches in your user environment (old values saved). Nothing else is changed or sent anywhere.'
''

# the switches this build reads (the launcher passes the user environment to the game)
$switches = [ordered]@{
    LARP_LAPTOP_IO_DEPTH = '32'; LARP_DSTORAGE_WORKERS = '6'; LARP_LAPTOP_HOLD_LOADS = '2000'; LARP_LAPTOP_CUT_BOOST = '12,2000'
    LARP_LAPTOP_GEOMETRY_FIXED = '1'; LARP_LAPTOP_GEOMETRY_CHUNK_KB = '1024'; LARP_LAPTOP_SLABS_TIGHT = '1'; LARP_TEX_BLOCK_MB = '16'
    LARP_LAPTOP_COPIES_DOWN = '10'; LARP_LAPTOP_OBJECTS_PC = '1'; LARP_LAPTOP_TIGHT_ALIGN = '1'; LARP_LAPTOP_HEAP_GIVEBACK = '2'
    LARP_LAPTOP_TEX_THREADS = '2'; LARP_LAPTOP_READ_DIRECT = '2'; LARP_LAPTOP_ARENA_DISCARD = '1'; LARP_LAPTOP_SUBMIT_PRIO = '2'
    LARP_LAPTOP_THIN_BURST = '6'; LARP_SUBMIT_AHEAD = '1'; LARP_DRIVER_CACHE_TRIM = 'quiet'; LARP_LAPTOP_NO_THIN = '1'
    LARP_LAPTOP_NVAPI_CPU_VRAM = '1'; LARP_OBJECT_DIRECT = '1'; LARP_HEAP_DIRECT = '1'; LARP_LAPTOP_PLACE_MAP = '1'
    LARP_LAPTOP_TEX_KEEP = '1'; LARP_LAPTOP_TEX_3D_LAYOUT = '1'; LARP_LAPTOP_LANE_PAIRS = '1'; LARP_LAPTOP_INPUT_FIXES = '1'
    LARP_LAPTOP_PREP_MEM_KEEP = '1'; LARP_LAPTOP_PREP_RESUME = '1'; LARP_LAPTOP_COLD_BLOBS = '1'
    LARP_LAPTOP_HEAP_PASS_AT_SUBMIT = '1'; LARP_LAPTOP_HEAP_PASS_FAST = '1'; LARP_LAPTOP_TABLE_CACHE = '1'; LARP_LAPTOP_MEMO_RANGES = '1'
    LARP_LAPTOP_INPUT_RANGES = '1'; LARP_LAPTOP_STATE_HOIST = '1'; LARP_LAPTOP_DROP_SAME = '1'; LARP_PRELOAD_NO_DEPTH = 'drawn'
    LARP_LAPTOP_STORE_ZLIB = $(if ((Get-PSDrive C).Free -lt 120GB) { '16' } else { '48' })   # GB of decoded-texture store on C:
    LARP_PRELOAD_THREADS = [string][math]::Min(8, [math]::Max(2, [Environment]::ProcessorCount - 2))
    LARP_DSTORAGE_CACHE_GB = '20'; MIMALLOC_PURGE_DELAY = '10'; LARP_PIPELINE_BANNER = 'startup'
}

# 1. which vodka.exe
if (-not $Path) {
    $start = $null
    $cfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if (Test-Path $cfg) { try { $start = Split-Path ((Get-Content $cfg -Raw | ConvertFrom-Json).paths.larpExe) } catch {} }
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Title = 'Select vodka.exe in your VODKA v0.6.3 folder'; $d.Filter = 'vodka.exe|vodka.exe'
    if ($start -and (Test-Path $start)) { $d.InitialDirectory = $start }
    if ($d.ShowDialog() -ne 'OK') { throw 'No file selected: nothing changed.' }
    $Path = $d.FileName
}
$Path = (Resolve-Path $Path).Path
if ((Split-Path $Path -Leaf) -ne 'vodka.exe') { throw "$Path is not vodka.exe: nothing changed." }
$dir = Split-Path $Path
if (Test-Path (Join-Path $dir 'laptop-build-backup')) { throw 'vodka-6gb v1/v2 (install.cmd) is installed here: run its undo.cmd first. Nothing changed.' }

if (-not (Get-CimInstance Win32_VideoController | Where-Object Name -match 'NVIDIA')) { throw 'No NVIDIA graphics card found: this build supports NVIDIA only (not AMD Radeon or Intel Arc). Nothing changed.' }

# 2. VODKA must not run
if (Get-Process vodka, vodka-launcher -ErrorAction SilentlyContinue) { throw 'Close the game and the VODKA launcher first: nothing changed.' }

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('vodka-6gb-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $tmp | Out-Null
try {
    # 3. compatibility, before anything is replaced: the release's compatible.json lists the supported VODKA base
    #    (its launcher, the vodka.exe files we may replace) and the game build
    Invoke-WebRequest "$Release/SHA256SUMS.txt" -OutFile "$tmp\SHA256SUMS.txt" -UseBasicParsing
    Invoke-WebRequest "$Release/compatible.json" -OutFile "$tmp\compatible.json" -UseBasicParsing
    $sums = @{}; foreach ($l in Get-Content "$tmp\SHA256SUMS.txt") { if ($l -match '^([0-9a-fA-F]{64})\s+\*?(\S+)$') { $sums[$Matches[2]] = $Matches[1].ToUpper() } }
    if ($sums['compatible.json'] -ne (Get-FileHash "$tmp\compatible.json").Hash) { throw 'compatible.json does not match SHA256SUMS.txt: aborted, nothing changed.' }
    $compat = Get-Content "$tmp\compatible.json" -Raw | ConvertFrom-Json
    $want = $sums['vodka.exe']
    if (-not $want) { throw 'SHA256SUMS.txt has no vodka.exe line: aborted, nothing changed.' }
    $works = "This release works with VODKA v$($compat.vodka) only (official package, game $($compat.game_version))."

    $launcher = Join-Path $dir 'vodka-launcher.exe'
    if (-not (Test-Path $launcher)) { throw "No vodka-launcher.exe next to $Path, so this is not a VODKA folder. $works Nothing changed." }
    if ($compat.launcher_sha256 -notcontains (Get-FileHash $launcher).Hash) {
        throw "The VODKA launcher here is not the official v$($compat.vodka) one (it says '$((Get-Item $launcher).VersionInfo.ProductVersion)'; other versions, AMER and other LARP forks are not supported). $works Nothing changed."
    }
    $cur = (Get-FileHash $Path).Hash
    $known = @($compat.vodka_exe_sha256.PSObject.Properties | Where-Object { $_.Value -eq $cur } | ForEach-Object Name)
    if ($cur -ne $want -and -not $known) { throw "$Path is not the official VODKA v$($compat.vodka) vodka.exe (nor an earlier vodka-6gb release). $works Nothing changed." }
    "VODKA base OK: launcher v$($compat.vodka), vodka.exe = $(if ($known) { $known[0] } else { 'this release' })."

    $gameDir = $null
    $cfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if (Test-Path $cfg) { try { $gameDir = (Get-Content $cfg -Raw | ConvertFrom-Json).paths.gameDir } catch {} }
    $gameExe = if ($gameDir) { Join-Path $gameDir 'game_scarlett_master.exe' }
    if ($gameExe -and (Test-Path $gameExe)) {
        $gv = ([xml](Get-Content (Join-Path $gameDir 'appxmanifest.xml') -Raw -ErrorAction SilentlyContinue)).Package.Identity.Version
        if ($compat.game_exe_sha256 -notcontains (Get-FileHash $gameExe).Hash) { throw "The game in $gameDir (version '$gv') is not the supported build. $works Nothing changed." }
        "Game OK: $gv."
    } else { Write-Warning "Game folder not found (launcher not set up yet?): game build not checked. $works" }

    # 4. download + verify
    'Downloading vodka.exe (~28 MB) ...'
    Invoke-WebRequest "$Release/vodka.exe" -OutFile "$tmp\vodka.exe" -UseBasicParsing
    $got = (Get-FileHash "$tmp\vodka.exe" -Algorithm SHA256).Hash
    if ($got -ne $want) { throw "SHA-256 mismatch (file $got, release says $want): aborted, nothing changed." }
    "SHA-256 OK: $got"
    if ($cur -eq $got) { 'This vodka.exe is already this build: the exe is left as it is.' }
    else {
        # 5. backup (never over an existing one), then replace
        $bak = "$Path.original-$(Get-Date -Format yyyyMMdd)"
        if (Test-Path $bak) { $bak = "$Path.original-$(Get-Date -Format yyyyMMdd-HHmmss)" }
        Copy-Item $Path $bak
        Copy-Item "$tmp\vodka.exe" $Path -Force
        Unblock-File $Path
        "Backup: $bak"
    }
} finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }

# 6. switches: the values from before the first install are kept for uninstall.ps1
$envBak = Join-Path $dir 'vodka-6gb-env-backup.json'
if (-not (Test-Path $envBak)) {
    $old = [ordered]@{}; foreach ($k in $switches.Keys) { $old[$k] = (Get-ItemProperty 'HKCU:\Environment' -Name $k -ErrorAction SilentlyContinue).$k }
    $old | ConvertTo-Json | Set-Content $envBak
}
foreach ($k in $switches.Keys) { [Environment]::SetEnvironmentVariable($k, $switches[$k], 'User') }   # also tells running apps

''
"Installed in $dir. Start the VODKA launcher again; the first start builds shaders once (several minutes)."
'Recommended game settings (not changed by this script, set them yourself): 20 fps cap; DLSS Quality, sharpening 0.3;'
'  2x frame generation (DLSS), Reflex on; draw scale 80 %; crowd and traffic density 40 %; launcher: DLSS preset M.'
'Do NOT press Update in the VODKA launcher: it replaces this build.'
'Undo: irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/uninstall.ps1 | iex'
