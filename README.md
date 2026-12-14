# vodka-6gb: VODKA v0.6.3 for 6 GB graphics cards and 16 GB RAM

**Built on VODKA v0.6.3: use it with the official VODKA v0.6.3 package.** Each release names the VODKA version it is built on. `vodka.exe` and the launcher/shader files must come from the same VODKA version (v0.7.2 changed the shader cache format), so don't put this exe into a v0.7.x folder. A later version based on VODKA v0.7.3 is planned.

## What it is

A modified `vodka.exe` for [VODKA](https://github.com/skuza-oss/vodka) v0.6.3, the layer that runs the GTA VI Xbox build on PC, plus an optional double-click installer.

- It replaces one file of the official VODKA v0.6.3 folder: `vodka.exe`. The shaders are VODKA's own (`shader-replace` from the official v0.6.3 download, unchanged).
- It contains no game files.
- It isn't affiliated with VODKA, its authors or Rockstar Games.

## What's new in v2

- **24 and 25 fps caps**: the frame-rate setting now also offers 24 and 25 (beside 20, 30, 40, 60), for cards and CPUs that can do a bit more than 20.
- **Smoother heavy scenes**: texture memory blocks are reused instead of recreated, less CPU work per frame, small per-frame data written straight into card memory on NVIDIA, fixes taken from official VODKA v0.7.1 (see the second switch table).

Measured in the user's own play on a Ryzen 7 5800H + RTX 3060 Laptop 6 GB, 16 GB RAM (20 fps cap, DLSS Quality, 2x frame generation), compared at equal scene weight with an earlier build from the v1 period:

| | Earlier build | New build |
|---|---|---|
| Heavy scenes | 17.8 fps | 19.2 fps |
| Heaviest scenes | 16.7 fps | 18.1 fps |
| Time under 19 fps | 55 % | 23 % |
| Freezes over 1 s after loading | 2 | none |

To be honest about these numbers: both came from the author's private builds, which have extra parts that aren't in this release. This general build (x86-64-v3) hasn't been measured on its own.

## Why

On a 6 GB card with 16 GB RAM, stock VODKA struggles:
- Every scene start froze for 2.4-2.5 s, with a black road for about a second and late, blurry textures after it (stock v0.6.0 on the test laptop).
- The card ran past its memory budget (about 5.2 GB usable of 6). VODKA then thins far textures, and they pop back in later.
- Windows pushed the game out of RAM, so frames stalled for 100-700 ms while it paged back in.

The build only changes memory handling, file loading, threads and CPU work per frame. Every change is a switch, off in stock VODKA; the installer turns them on. The picture itself is the same.

### Switches from v1

| Switch | What it does |
|---|---|
| `LARP_LAPTOP_IO_DEPTH=16` | Reads game files 16 at a time instead of 1-2, so textures arrive sooner |
| `LARP_LAPTOP_HOLD_LOADS=2000` | At a scene start, keeps the last frame on screen (up to 2 s) until the scene's files are loaded: no black road |
| `LARP_LAPTOP_STORE_ZLIB=48` | Keeps unpacked game data in VODKA's cache on C:, so the CPU doesn't unpack it again (the cache stays under 20 GB) |
| `LARP_LAPTOP_READ_DIRECT=2` | Reads skip the Windows file cache, so it doesn't push the game out of RAM |
| `LARP_LAPTOP_ARENA_DISCARD=1` | Memory the game hands back is released to Windows |
| `LARP_LAPTOP_TEX_THREADS=2` | Two extra threads prepare texture uploads, off the game's main thread |
| `LARP_LAPTOP_GEOMETRY_FIXED=1` | Geometry gets small card-memory blocks of its own, so less space is wasted |
| `LARP_LAPTOP_GEOMETRY_CHUNK_KB=256` | Geometry takes card memory in 256 KB pieces (v1: 1 MB) |
| `LARP_LAPTOP_SLABS_TIGHT=1` | Card-memory slabs grow only as far as needed |
| `LARP_TEX_BLOCK_MB=16` | Smaller blocks for streamed textures, less half-empty space |
| `LARP_LAPTOP_TIGHT_ALIGN=1` | Packs textures closer together in card memory (D3D12 tight alignment, after funk-larp and MiniXS) |
| `LARP_LAPTOP_HEAP_GIVEBACK=2` | Big textures get memory of their own size, freed together with them |
| `LARP_LAPTOP_OBJECTS_PC=1`, `LARP_LAPTOP_COPIES_DOWN=10` | When the card is full, new or idle buffers go to PC memory instead of over-filling the card |
| `LARP_DRIVER_CACHE_TRIM=quiet` | VODKA's driver-cache cleanup waits for a loading screen or menu instead of running during play |
| `LARP_LAPTOP_SUBMIT_PRIO=2`, `LARP_SUBMIT_AHEAD=1` | The thread that sends each frame to the GPU runs at high priority and overlaps the game's next frame |
| `LARP_LAPTOP_THIN_BURST=6` | Six extra threads wake up after loads and camera cuts to prepare the first frame faster |
| `LARP_PRELOAD_THREADS`, `LARP_DSTORAGE_CACHE_GB=20`, `MIMALLOC_PURGE_DELAY=10`, `LARP_PIPELINE_BANNER=startup` | VODKA's own settings: shader-build threads (cores minus 2, at most 8), cache size cap, memory-allocator purge delay, shader banner at startup |

### New in v2

| Switch | What it does |
|---|---|
| `LARP_LAPTOP_HEAP_REUSE=1` | Texture memory blocks are reused instead of recreated (before, an emptied block was freed at once and made again moments later; the card never holds more than without it) |
| `LARP_LAPTOP_NO_THIN=1` | Being past the card's budget no longer makes VODKA thin far textures, so they don't drop a level and pop back in |
| `LARP_LAPTOP_NVAPI_CPU_VRAM=1`, `LARP_OBJECT_DIRECT=1`, `LARP_HEAP_DIRECT=1`, `LARP_LAPTOP_CVV_GIVEBACK=1` | NVIDIA cards with Resizable BAR: small per-frame data the CPU writes goes straight into card memory (through NVAPI) instead of through PC memory; given back when the card is past its budget. Other cards: no effect |
| `LARP_LAPTOP_PLACE_MAP=1` | Remembers where small buffers ended up in one run and places them in card memory from the start of the next |
| `LARP_LAPTOP_COPY_IDLE=1` | When the graphics queue is idle, a frame's first uploads run on it at once instead of waiting for the copy queue |
| `LARP_LAPTOP_HEAP_PASS_AT_SUBMIT=1`, `LARP_LAPTOP_HEAP_PASS_FAST=1`, `LARP_LAPTOP_TABLE_CACHE=1`, `LARP_LAPTOP_MEMO_RANGES=1`, `LARP_LAPTOP_INPUT_RANGES=1`, `LARP_LAPTOP_STATE_HOIST=1`, `LARP_LAPTOP_DROP_SAME=1` | Less CPU work per frame when draw calls are translated: repeated state isn't sent again, kept results are reused while still valid, threads wait only where needed |
| `LARP_LAPTOP_TEX_KEEP=1`, `LARP_LAPTOP_TEX_3D_LAYOUT=1`, `LARP_LAPTOP_LANE_PAIRS=1`, `LARP_LAPTOP_INPUT_FIXES=1`, `LARP_LAPTOP_PREP_MEM_KEEP=1`, `LARP_LAPTOP_PREP_RESUME=1`, `LARP_LAPTOP_COLD_BLOBS=1` | Fixes taken from official VODKA v0.7.1: a streamed texture keeps showing the complete one until its new one is ready, 3D textures laid out by depth slab, the 32-lane particle fix, input fixes (F10 close, a missed mouse button-up, the vehicle radio wheel), a start that copes with little free RAM |
| `LARP_LAPTOP_KEY_STYLE=1` | Keyboard key prompts drawn in the game's own button style |

## Install

1. Install the official **VODKA v0.6.3** package. Run its launcher once, set the game folder, then close it.
2. On this page click **Code > Download ZIP** and unzip it anywhere.

**Simplest:** replace `vodka.exe` in your VODKA folder with `vodka-win64/vodka.exe` from this repo (keep a copy of the original). Without the switches above it runs like stock VODKA (plus the 24/25 caps); set them as user environment variables to turn the improvements on, or use the installer.

**One click (optional):** close the game and the VODKA launcher, then double-click **`install.cmd`**. It:
- finds your VODKA folder (or run it with `-VodkaDir "D:\path\to\vodka-win64"`);
- warns if the installed package doesn't look like v0.6.3 (it doesn't stop);
- backs up everything it changes into `laptop-build-backup` in the VODKA folder;
- checks the new `vodka.exe` against its SHA-256 and copies it over the official one;
- points the launcher at VODKA's own `shader-replace` folder and sets DLSS preset M, the frame-gen unlocker and skip intro;
- sets the game's picture settings: 20 fps cap, DLSS Balanced with sharpening off, 3x frame generation, Reflex on, crowd and traffic 50 %, depth of field, heat haze, motion blur and vignettes off (on cards without RTX, the DLSS and frame-gen lines are left alone). Your other settings are kept;
- sets the switches above in your user environment, where the launcher passes them to the game.

Coming from v1: run v1's or this `undo.cmd` first, then `install.cmd`.

The first start builds shaders once: several minutes with the shader banner on screen.

**Don't press Update in the VODKA launcher.** It replaces this build and rebuilds all shaders.

**Undo:** double-click **`undo.cmd`**. It puts back the original `vodka.exe`, your settings, the launcher settings and the switches.

## Requirements

- The official VODKA v0.6.3 package.
- An NVIDIA RTX card for DLSS and 3x frame generation. Other cards work, but the installer leaves upscaling and frame generation to VODKA.
- 16 GB RAM or more.
- A CPU with AVX2: Intel 4th gen (Haswell) or newer, any AMD Ryzen.
- Free space on C: for VODKA's cache (up to 20 GB).

## How it's built

- Source: fork of [skuza-oss/vodka](https://github.com/skuza-oss/vodka) v0.6.3 with these changes, commit `a5009a7`. The full source of this exact build is in [`source-code/`](source-code/): `vodka-6gb-src.zip` (AES-256), password in `source-code/PASSWORD.txt`.
- Toolchain: Windows Server 2022, Visual Studio 2022 Build Tools (MSVC x64, Windows 11 SDK 26100, its `dxc.exe` for the built-in shaders), Rust 1.98.1.
- Flags: release profile with fat LTO and 1 codegen unit, `-C target-cpu=x86-64-v3` (any AVX2 CPU).
- Build ID inside the exe: `a5009a7bf566-20261214201740`. SHA-256 of `vodka-win64/vodka.exe`: `fa8dbd81bac2f4f9eedc2d6b4b3c7b27f9ddff4ee2694700ebe1a66d974820dd`.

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
