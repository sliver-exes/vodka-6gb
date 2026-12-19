<#
  vodka-6gb undo: puts back the newest vodka.exe.original-<date> and the user switches from before the install.
    irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/uninstall.ps1 | iex
  With a path: & ([scriptblock]::Create((irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/uninstall.ps1))) 'D:\vodka-win64\vodka.exe'
#>
param([string]$Path)
$ErrorActionPreference = 'Stop'

if (-not $Path) {
    $start = $null
    $cfg = Join-Path $env:APPDATA 'app.skuza.vodka\launcher-config.json'
    if (Test-Path $cfg) { try { $start = Split-Path ((Get-Content $cfg -Raw | ConvertFrom-Json).paths.larpExe) } catch {} }
    Add-Type -AssemblyName System.Windows.Forms
    $d = New-Object System.Windows.Forms.OpenFileDialog
    $d.Title = 'Select vodka.exe in your VODKA folder (to restore the original)'; $d.Filter = 'vodka.exe|vodka.exe'
    if ($start -and (Test-Path $start)) { $d.InitialDirectory = $start }
    if ($d.ShowDialog() -ne 'OK') { throw 'No file selected: nothing changed.' }
    $Path = $d.FileName
}
$Path = (Resolve-Path $Path).Path
$dir = Split-Path $Path
if (Get-Process vodka, vodka-launcher -ErrorAction SilentlyContinue) { throw 'Close the game and the VODKA launcher first: nothing changed.' }

# newest by the date in the name (copies keep the original's LastWriteTime); 'yyyyMMdd' < 'yyyyMMdd-HHmmss' sorts right
$bak = Get-ChildItem $dir -Filter 'vodka.exe.original-*' | Sort-Object { $_.Name.Substring(19) } | Select-Object -Last 1
if (-not $bak) { throw "No vodka.exe.original-* backup in ${dir}: nothing changed." }
Copy-Item $bak.FullName $Path -Force
"Restored $($bak.Name) -> vodka.exe (the backup file is kept)."

$envBak = Join-Path $dir 'vodka-6gb-env-backup.json'
if (Test-Path $envBak) {
    foreach ($p in (Get-Content $envBak -Raw | ConvertFrom-Json).PSObject.Properties) {
        [Environment]::SetEnvironmentVariable($p.Name, $p.Value, 'User')   # $null removes the variable
    }
    Remove-Item $envBak
    'User switches restored to their values from before the install.'
}
'Done. Start the VODKA launcher again.'
