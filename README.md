# vodka-6gb: VODKA v0.6.3 for 6 GB graphics cards and 16 GB RAM

## What it is

A modified `vodka.exe` for [VODKA](https://github.com/skuza-oss/vodka) v0.6.3, the layer that runs the GTA VI Xbox build on PC, plus a double-click installer.

- It replaces one file of the official VODKA v0.6.3 folder: `vodka.exe`. The shaders are VODKA's own (`shader-replace` from the official v0.6.3 download, unchanged).
- It contains no game files.
- It isn't affiliated with VODKA, its authors or Rockstar Games.

## Why

On a 6 GB card with 16 GB RAM, stock VODKA struggles:
- Every scene start froze for 2.4-2.5 s, with a black road for about a second and late, blurry textures after it (stock v0.6.0 on the test laptop).
- The card ran past its memory budget (about 5.2 GB usable of 6). VODKA then thins far textures, and they pop back in later.
- Windows pushed the game out of RAM, so frames stalled for 100-700 ms while it paged back in.

The build only changes memory handling, file loading and threads. Every change is a switch, off in stock VODKA; the installer turns them on. The picture itself is the same.

| Switch | What it does |
|---|---|
| `LARP_LAPTOP_IO_DEPTH=16` | Reads game files 16 at a time instead of 1-2, so textures arrive sooner |
| `LARP_LAPTOP_HOLD_LOADS=2000` | At a scene start, keeps the last frame on screen (up to 2 s) until the scene's files are loaded: no black road |
| `LARP_LAPTOP_STORE_ZLIB=48` | Keeps unpacked game data in VODKA's cache on C:, so the CPU doesn't unpack it again (the cache stays under 20 GB) |
| `LARP_LAPTOP_READ_DIRECT=2` | Reads skip the Windows file cache, so it doesn't push the game out of RAM |
| `LARP_LAPTOP_ARENA_DISCARD=1` | Memory the game hands back is released to Windows |
| `LARP_LAPTOP_TEX_THREADS=2` | Two extra threads prepare texture uploads, off the game's main thread |
| `LARP_LAPTOP_GEOMETRY_FIXED=1` | Geometry gets small card-memory blocks of its own, so less space is wasted |
| `LARP_LAPTOP_GEOMETRY_CHUNK_KB=1024` | New in this build: geometry takes card memory in 1 MB pieces instead of 4 MB |
| `LARP_LAPTOP_SLABS_TIGHT=1` | Card-memory slabs grow only as far as needed |
| `LARP_TEX_BLOCK_MB=16` | Smaller blocks for streamed textures, less half-empty space |
| `LARP_LAPTOP_TIGHT_ALIGN=1` | Packs textures closer together in card memory (D3D12 tight alignment, after funk-larp and MiniXS) |
| `LARP_LAPTOP_HEAP_GIVEBACK=2` | Big textures get memory of their own size, freed together with them |
| `LARP_LAPTOP_OBJECTS_PC=1`, `LARP_LAPTOP_COPIES_DOWN=10` | When the card is full, new or idle buffers go to PC memory instead of over-filling the card |
| `LARP_DRIVER_CACHE_TRIM=quiet` | New in this build: VODKA's driver-cache cleanup waits for a loading screen or menu instead of running during play (it ran for 2-9 s at a time in city play, and freezes lined up with it) |
| `LARP_LAPTOP_SUBMIT_PRIO=2`, `LARP_SUBMIT_AHEAD=1` | The thread that sends each frame to the GPU runs at high priority and overlaps the game's next frame |
| `LARP_LAPTOP_THIN_BURST=6` | Six extra threads wake up after loads and camera cuts to prepare the first frame faster |
| `LARP_PRELOAD_THREADS`, `LARP_DSTORAGE_CACHE_GB=20`, `MIMALLOC_PURGE_DELAY=10`, `LARP_PIPELINE_BANNER=startup` | VODKA's own settings: shader-build threads (cores minus 2, at most 8), cache size cap, memory-allocator purge delay, shader banner at startup |

## Results

Test laptop: RTX 3060 Laptop 6 GB, Ryzen 7 5800H, 16 GB RAM. Settings: 20 fps cap, DLSS Balanced, DLSS 3x frame generation (60 on screen), crowd and traffic 50 %. City play sessions, read from VODKA's own log.

| | Previous build | This build |
|---|---|---|
| Session length | 18.9 min | 24.1 min |
| Stalls over 100 ms | 7.7 a minute | 3.9 a minute |
| Longest freeze | 7.8 s | none over 1 s |
| Worst 5 seconds | 2.0 fps | 10.7 fps |
| Card memory peak | 5.86 GB | 5.56 GB |
| Average fps | about 18 (16-19 in heavy city scenes) | the same |

The previous build already had every switch above except the two marked "new in this build".

## Install

1. Install **VODKA v0.6.3** (official). Run its launcher once, set the game folder, then close it.
2. On this page click **Code > Download ZIP** and unzip it anywhere. (Or download only `install.cmd`: it fetches the rest.)
3. Close the game and the VODKA launcher, then double-click **`install.cmd`**.

The installer:
- finds your VODKA folder (or run it with `-VodkaDir "D:\path\to\vodka-win64"`);
- backs up everything it changes into `laptop-build-backup` in the VODKA folder;
- checks the new `vodka.exe` against its SHA-256 and copies it over the official one;
- points the launcher at VODKA's own `shader-replace` folder and sets DLSS preset M, the frame-gen unlocker and skip intro;
- sets the game's picture settings: 20 fps cap, DLSS Balanced with sharpening off, 3x frame generation, Reflex on, crowd and traffic 50 %, depth of field, heat haze, motion blur and vignettes off (on cards without RTX, the DLSS and frame-gen lines are left alone). Your other settings are kept;
- sets the switches above in your user environment, where the launcher passes them to the game.

The first start builds shaders once: several minutes with the shader banner on screen.

**Don't press Update in the VODKA launcher.** It replaces this build and rebuilds all shaders.

**Undo:** double-click **`undo.cmd`**. It puts back the original `vodka.exe`, your settings, the launcher settings and the switches.

Manual install: copy the `vodka-win64` folder of this repo over your VODKA folder (it holds only `vodka.exe`) and set the switches yourself.

## Requirements

- VODKA v0.6.3 (the installer checks the launcher version).
- An NVIDIA RTX card for DLSS and 3x frame generation. Other cards work, but the installer leaves upscaling and frame generation to VODKA.
- 16 GB RAM or more.
- A CPU with AVX2: Intel 4th gen (Haswell) or newer, any AMD Ryzen.
- Free space on C: for VODKA's cache (up to 20 GB).

## How it's built

- Source: fork of [skuza-oss/vodka](https://github.com/skuza-oss/vodka) v0.6.3 with these changes, commit `3f9eb90`. The full source of this exact build is the release asset [`vodka-6gb-src.tar.gz`](https://github.com/sliver-exes/vodka-6gb/releases/tag/v1.0-3f9eb90). The author's private test notes are left out; nothing needed to build is.
- Toolchain: Windows Server 2022, Visual Studio 2022 Build Tools (MSVC x64, Windows 11 SDK 26100, its `dxc.exe` for the built-in shaders), Rust 1.98.1.
- Flags: release profile with fat LTO and 1 codegen unit, `-C target-cpu=x86-64-v3` (any AVX2 CPU).
- Build ID inside the exe: `3f9eb900c40f-20261213150040`. SHA-256 of `vodka-win64/vodka.exe`: `6ea959e570e0679b5c2b896e3ae2ab1d4a51aa8871ed2a26cbfd8bd587d1203e`.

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

GPL-3.0-or-later, as VODKA is (see `LICENSE`). The source of this exact build is in the release linked above.
