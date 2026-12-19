**Unofficial, use at your own risk.** Not affiliated with VODKA, its authors or Rockstar Games. No game files inside.

**Works with: VODKA v{{VODKA}} only** (official package; GTA VI Xbox build {{GAME}}). The installer checks this against `compatible.json` and refuses anything else (other VODKA versions, AMER, other LARP forks).

## Who it is for

Laptops with a 6 GB **NVIDIA** card and 16 GB RAM. **AMD Radeon and Intel Arc cards are not supported.** The exe is a general x86-64-v3 build: it runs on Intel and AMD CPUs with AVX2 (Intel Haswell or newer, any Ryzen).

## What changed

{{CHANGES}}

{{TESTED}}

## Install (close the game and the VODKA launcher, then in PowerShell)

This release exactly:
```powershell
irm https://github.com/sliver-exes/vodka-6gb/releases/download/{{TAG}}/install.ps1 | iex
```
Always the latest release:
```powershell
irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/install.ps1 | iex
```
It asks for your `vodka.exe`, checks VODKA/game versions, downloads and verifies `vodka.exe`, keeps your original as `vodka.exe.original-<date>`, sets the build's switches (old values saved). Game settings are only recommended, never changed: {{SETTINGS}}.

## Undo

```powershell
irm https://github.com/sliver-exes/vodka-6gb/releases/download/{{TAG}}/uninstall.ps1 | iex
```

## Manual install

1. Download `vodka.exe` and `SHA256SUMS.txt` below.
2. `Get-FileHash vodka.exe -Algorithm SHA256` must equal the `vodka.exe` line of `SHA256SUMS.txt`.
3. Close the game and the VODKA launcher.
4. In your VODKA folder rename `vodka.exe` to `vodka.exe.original`, copy this `vodka.exe` in.
5. Set the switches listed in the README as user environment variables.

Undo: delete this `vodka.exe`, rename `vodka.exe.original` back to `vodka.exe`.

## SHA-256

```
{{SHA256SUMS}}
```

## Known issues

{{KNOWN}}
- Pressing Update in the VODKA launcher replaces this build.
- The first start builds shaders once (several minutes).

Build: commit `{{COMMIT}}`, build ID `{{BUILDID}}`, fat LTO, `-C target-cpu=x86-64-v3`. Source (GPL-3.0-or-later): `source-code/vodka-6gb-src.zip` in the repo, password in `source-code/PASSWORD.txt`.
