# vodka-6gb: VODKA v0.6.3 for 6 GB NVIDIA laptop cards and 16 GB RAM

**Works with: the official VODKA v0.6.3 package only** (GTA VI Xbox build 1.0.2.1). `vodka.exe` and the launcher/shader files must come from the same VODKA version, so this exe doesn't go into a v0.7.x, AMER or other LARP-fork folder. The installer checks this and refuses anything else.

Unofficial, use at your own risk. Not affiliated with VODKA, its authors or Rockstar Games. No game files inside.

## Install in one line

Close the game and the VODKA launcher, open PowerShell and run:

```powershell
irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/install.ps1 | iex
```

A file picker asks for the `vodka.exe` in your VODKA folder. The script ([`install.ps1`](install.ps1), short, no telemetry):
1. refuses if no NVIDIA card is found, VODKA is running, the folder isn't the official VODKA v0.6.3 (launcher and `vodka.exe` checked by SHA-256 against the release's `compatible.json`) or the game isn't build 1.0.2.1; nothing is changed then;
2. downloads `vodka.exe` from the latest release over HTTPS and checks its SHA-256 against the release's `SHA256SUMS.txt` (stops on a mismatch);
3. keeps your original as `vodka.exe.original-<date>` next to it (never over an existing backup) and puts the new one in place;
4. sets the build's switches (table below) in your user environment, after saving their old values to `vodka-6gb-env-backup.json`;
5. prints the recommended game settings. It never changes your game or launcher settings.

Undo (puts back the newest `vodka.exe.original-*` and your old switch values):

```powershell
irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/uninstall.ps1 | iex
```

A given release only: `irm https://github.com/sliver-exes/vodka-6gb/releases/download/<tag>/install.ps1 | iex`. With a path instead of the picker: `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/sliver-exes/vodka-6gb/main/install.ps1))) 'D:\vodka-win64\vodka.exe'`.

Coming from v1 or v2 (installed with `install.cmd`): run that version's `undo.cmd` first.

**Don't press Update in the VODKA launcher.** It replaces this build. The first start builds shaders once (several minutes).

## Manual install

1. Download `vodka.exe` and `SHA256SUMS.txt` from the [latest release](https://github.com/sliver-exes/vodka-6gb/releases/latest).
2. Check it: `Get-FileHash vodka.exe -Algorithm SHA256` must show the `vodka.exe` line of `SHA256SUMS.txt`.
3. Close the game and the VODKA launcher.
4. In your VODKA v0.6.3 folder rename `vodka.exe` to `vodka.exe.original`, then copy the downloaded `vodka.exe` in.
5. Set the switches below as user environment variables (without them it runs like stock VODKA).

Undo: delete our `vodka.exe` and rename `vodka.exe.original` back to `vodka.exe`.

## Recommended game settings

Set them yourself; the installer only prints them:
- Frame rate cap **20**
- Upscaler **DLSS**, mode **Quality**, sharpening **0.3**
- Frame generation **2x** (DLSS): 40 shown; Reflex **on**
- Draw scale **80 %**, crowd and traffic density **40 %**
- In the launcher: DLSS preset **M**

## Requirements

- The official VODKA v0.6.3 package, GTA VI Xbox build 1.0.2.1.
- An **NVIDIA** card (RTX for DLSS and frame generation). **AMD Radeon and Intel Arc cards are not supported.**
- 16 GB RAM or more.
- A CPU with AVX2: Intel 4th gen (Haswell) or newer, any AMD Ryzen. The exe is a general x86-64-v3 build, so it runs on Intel and AMD CPUs alike.
- Free space on C: for VODKA's cache (up to 20 GB).

## What's new in v3

v3 is the build the author plays daily (Ryzen 7 5800H + RTX 3060 Laptop 6 GB, 16 GB RAM), built here as a general x86-64-v3 exe.

- **Sharper textures after a scene cut** (`LARP_LAPTOP_CUT_BOOST=12,2000`): for 2 s after a loading cut, the game may sharpen up to 12 streamed textures a frame instead of its own 5, then its own value goes back. Raised for good it overfilled a 6 GB card, so only after cuts.
- **Faster file reads**: 32 reads at a time (`LARP_LAPTOP_IO_DEPTH=32`, was 16) and 6 DirectStorage workers.
- **Texture block reuse dropped** (`LARP_LAPTOP_HEAP_REUSE`, v2): measured worse in the author's plays. `LARP_LAPTOP_CVV_GIVEBACK` is gone, geometry takes card memory in 1 MB pieces again.
- **One-line installer** with version, game and checksum checks; settings are only recommended, never changed.
- **Not in v3**: the 24 and 25 fps caps (use 20) and keyboard prompts in the game's button style.

This general build hasn't been measured on its own; the author plays a copy built for the author's own CPU.

## Why

On a 6 GB card with 16 GB RAM, stock VODKA struggles:
- Every scene start froze for 2.4-2.5 s, with a black road for about a second and late, blurry textures after it (stock v0.6.0 on the test laptop).
- The card ran past its memory budget (about 5.2 GB usable of 6). VODKA then thins far textures, and they pop back in later.
- Windows pushed the game out of RAM, so frames stalled for 100-700 ms while it paged back in.

The build only changes memory handling, file loading, threads and CPU work per frame. Every change is a switch, off in stock VODKA; the installer turns them on. The picture itself is the same.

## Switches

| Switch | What it does |
|---|---|
| `LARP_LAPTOP_IO_DEPTH=32`, `LARP_DSTORAGE_WORKERS=6` | Reads game files 32 at a time instead of 1-2, on 6 workers, so textures arrive sooner |
| `LARP_LAPTOP_HOLD_LOADS=2000` | At a scene start, keeps the last frame on screen (up to 2 s) until the scene's files are loaded: no black road |
| `LARP_LAPTOP_CUT_BOOST=12,2000` | After a scene cut, up to 12 texture upgrades a frame for 2 s, then the game's own value |
| `LARP_LAPTOP_STORE_ZLIB=48` | Keeps unpacked game data in VODKA's cache on C:, so the CPU doesn't unpack it again (16 when C: has under 120 GB free) |
| `LARP_LAPTOP_READ_DIRECT=2` | Reads skip the Windows file cache, so it doesn't push the game out of RAM |
| `LARP_LAPTOP_ARENA_DISCARD=1` | Memory the game hands back is released to Windows |
| `LARP_LAPTOP_TEX_THREADS=2` | Two extra threads prepare texture uploads, off the game's main thread |
| `LARP_LAPTOP_GEOMETRY_FIXED=1`, `LARP_LAPTOP_GEOMETRY_CHUNK_KB=1024` | Geometry gets card-memory blocks of its own, in 1 MB pieces, so less space is wasted |
| `LARP_LAPTOP_SLABS_TIGHT=1` | Card-memory slabs grow only as far as needed |
| `LARP_TEX_BLOCK_MB=16` | Smaller blocks for streamed textures, less half-empty space |
| `LARP_LAPTOP_TIGHT_ALIGN=1` | Packs textures closer together in card memory (D3D12 tight alignment, after funk-larp and MiniXS) |
| `LARP_LAPTOP_HEAP_GIVEBACK=2` | Big textures get memory of their own size, freed together with them |
| `LARP_LAPTOP_OBJECTS_PC=1`, `LARP_LAPTOP_COPIES_DOWN=10` | When the card is full, new or idle buffers go to PC memory instead of over-filling the card |
| `LARP_DRIVER_CACHE_TRIM=quiet` | VODKA's driver-cache cleanup waits for a loading screen or menu instead of running during play |
| `LARP_LAPTOP_SUBMIT_PRIO=2`, `LARP_SUBMIT_AHEAD=1` | The thread that sends each frame to the GPU runs at high priority and overlaps the game's next frame |
| `LARP_LAPTOP_THIN_BURST=6` | Six extra threads wake up after loads and camera cuts to prepare the first frame faster |
| `LARP_LAPTOP_NO_THIN=1` | Being past the card's budget no longer makes VODKA thin far textures, so they don't drop a level and pop back in |
| `LARP_LAPTOP_NVAPI_CPU_VRAM=1`, `LARP_OBJECT_DIRECT=1`, `LARP_HEAP_DIRECT=1` | NVIDIA cards with Resizable BAR: small per-frame data the CPU writes goes straight into card memory (through NVAPI) |
| `LARP_LAPTOP_PLACE_MAP=1` | Remembers where small buffers ended up in one run and places them in card memory from the start of the next |
| `LARP_LAPTOP_HEAP_PASS_AT_SUBMIT=1`, `LARP_LAPTOP_HEAP_PASS_FAST=1`, `LARP_LAPTOP_TABLE_CACHE=1`, `LARP_LAPTOP_MEMO_RANGES=1`, `LARP_LAPTOP_INPUT_RANGES=1`, `LARP_LAPTOP_STATE_HOIST=1`, `LARP_LAPTOP_DROP_SAME=1` | Less CPU work per frame when draw calls are translated: repeated state isn't sent again, kept results are reused while still valid |
| `LARP_LAPTOP_TEX_KEEP=1`, `LARP_LAPTOP_TEX_3D_LAYOUT=1`, `LARP_LAPTOP_LANE_PAIRS=1`, `LARP_LAPTOP_INPUT_FIXES=1`, `LARP_LAPTOP_PREP_MEM_KEEP=1`, `LARP_LAPTOP_PREP_RESUME=1`, `LARP_LAPTOP_COLD_BLOBS=1` | Fixes taken from official VODKA v0.7.1: complete textures shown until their new one is ready, 3D texture layout, the 32-lane particle fix, input fixes, a start that copes with little free RAM |
| `LARP_PRELOAD_NO_DEPTH=drawn`, `LARP_PRELOAD_THREADS`, `LARP_DSTORAGE_CACHE_GB=20`, `MIMALLOC_PURGE_DELAY=10`, `LARP_PIPELINE_BANNER=startup` | VODKA's own settings: preload only shadow pipelines that were drawn before, shader-build threads (cores minus 2, at most 8), cache size cap, allocator purge delay, shader banner at startup |

## How it's built

- Source: fork of [skuza-oss/vodka](https://github.com/skuza-oss/vodka) v0.6.3 with these changes, commit `6240e9c`. The full source of this exact build is in [`source-code/`](source-code/): `vodka-6gb-src.zip` (AES-256), password in `source-code/PASSWORD.txt`.
- Toolchain: Windows Server 2022, Visual Studio 2022 Build Tools (MSVC x64, Windows 11 SDK 26100, its `dxc.exe` for the built-in shaders), Rust 1.98.1.
- Flags: release profile with fat LTO and 1 codegen unit, `-C target-cpu=x86-64-v3` (any AVX2 CPU, Intel or AMD).
- Build ID inside the exe: `6240e9c4cad7-20261219013043`. SHA-256 of the release's `vodka.exe`: `8ab001c8e978f5f709d2dcd95bb723972eb0f47b068cee38d5a691cd2930357e`.

To build it yourself (PowerShell, in the unpacked `vodka-6gb-src` folder):

```powershell
$env:RUSTFLAGS = '-C target-cpu=x86-64-v3'
$env:CARGO_PROFILE_RELEASE_LTO = 'fat'
$env:CARGO_PROFILE_RELEASE_CODEGEN_UNITS = '1'
cargo build --release --locked -p larp --target x86_64-pc-windows-msvc
# result: target\x86_64-pc-windows-msvc\release\vodka.exe
```

Your exe won't be byte-identical: it carries its own build ID and build paths.

## License

GPL-3.0-or-later, as VODKA is (see `LICENSE`). The source of this exact build is in `source-code/` (zip + password file).
