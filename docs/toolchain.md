# Toolchain

## What is installed

The image is based on the official `devkitpro/devkitarm` image (Debian 12),
which ships the complete devkitPro `gp32-dev` package group. Installed package
versions are recorded in `/opt/gp32/versions.txt` (inside the container) and
are checked by `gp32-doctor`. The base image tag is pinned in the literal first
`FROM` line of `docker/Dockerfile`; the manifest points to that source rather
than duplicating the tag.

Versions of the image built from this repository at the time of writing:

| Component          | Package              | Version (pinned base tag 20260610) |
|--------------------|----------------------|-----------------------------------|
| Base image         | devkitpro/devkitarm | tag 20260610 (Debian 12)          |
| devkitARM          | devkitARM            | r68-1                             |
| ARM GCC            | devkitarm-gcc        | 16.1.0                            |
| ARM binutils       | devkitarm-binutils   | 2.46.0                            |
| ARM GDB            | devkitARM-gdb        | 14.1                              |
| C runtimes         | devkitarm-newlib     | 4.6.0                             |
| Linker specs/crt   | devkitarm-crtls      | 1.2.6 (provides gp32.specs)       |
| GP32 library       | libmirko             | 0.9.8                             |
| FXE packer         | gp32-tools           | 1.0.4 (b2fxec)                    |
| Examples           | gp32-examples        | 20051021                          |
| Host compiler      | gcc (Debian)         | 12.x (for the emulator)           |

Inspect versions inside the container:

```
cat /opt/gp32/versions.txt
gp32-doctor
dkp-pacman -Q | grep -E 'gp32|mirko|devkitARM'
```

## Environment

| Variable        | Value                              |
|-----------------|------------------------------------|
| `DEVKITPRO`     | `/opt/devkitpro`                   |
| `DEVKITARM`     | `/opt/devkitpro/devkitARM`         |
| `GP32EMU_HOME`  | `/opt/gp32/gp32emu`                |
| `GP32_TEMPLATE` | `/opt/gp32/template`               |

`PATH` includes `/opt/devkitpro/devkitARM/bin` and
`/opt/devkitpro/tools/bin`, so `arm-none-eabi-gcc`, `b2fxec`, `bin2s` etc.
are directly callable. The game Makefiles additionally prepend
`$(DEVKITARM)/bin` themselves, as devkitPro Makefiles conventionally do.

## Build rules

The GP32 build chain is devkitPro's own `$(DEVKITARM)/gp32_rules`:

- compiler: `arm-none-eabi-gcc` with `-mtune=arm9tdmi` (ARM920T core)
- linking: `arm-none-eabi-gcc -specs=gp32.specs` (provided by devkitarm-crtls)
- `%.bin: %.elf` via `arm-none-eabi-objcopy -O binary`
- `%.fxe: %.bin` via `b2fxec -a "$(AUTHOR)" -t "$(TITLE)"`
- `GENERATE_COMPILE_COMMANDS=1` in the game Makefile makes the rules emit
  `compile_commands.json` for VS Code IntelliSense

The FXE header embeds the application title and author from the Makefile
variables `APP_TITLE` and `APP_AUTHOR`; the output name comes from `APP_ID`.

## libmirko API surface

Installed headers live in `/opt/devkitpro/libmirko/include`:

| Header              | Contents                                                     |
|---------------------|-------------------------------------------------------------|
| `gp32.h`            | types, button masks, `GP32RGB`, LCD sizes, memory map, `FRAMEBUFFER` |
| `gp32_registers.h`  | S3C2400 register definitions (`rLCDCON1`..`rLCDSADDR3`, GPIO, clocks, timers) |
| `fileio.h`          | SmartMedia file I/O (`smc_fopen`, `smc_fread`, ...)         |
| `sprite.h`          | sprite drawing                                               |
| `sbox.h`            | dialog boxes / message boxes                                |
| `zda.h`             | data archive helpers                                         |

Common entry points used by the template (verified against libmirko 0.9.8
headers):

- CPU/clock: `gp_setCpuspeed(mhz)`, `gp_getPCLK()`, `gp_getHCLK()`
- Display: `gp_initFramebuffer(fb, bitmode, refreshrate)`,
  `gp_clearFramebuffer16(fb, color)`, `gp_drawString(x, y, len, str, color, fb)`,
  `gp_drawPixel16(x, y, color, fb)`, `gp_setFramebuffer(addr, vsync)`,
  `gp_setPalette(pos, color)`
- Input: `gp_getButton()` with `BUTTON_LEFT/RIGHT/UP/DOWN/A/B/L/R/START/SELECT`
- System: `gp_Reset()`
- Memory: fixed addresses (`FRAMEBUFFER` at 0x0C7B4000) or malloc via newlib

Additional capabilities present in the installed library (not used by the
template): interrupts (`gp_SetInterrupt`-style helpers and the `BIT_*` masks
in `gp32.h`), SmartMedia filesystem (`fileio.h`), sound mixer buffers
(`SAMPLEBUFFER0..3`), MMU control (`gp_setMMU`). Browse the headers and
`$DEVKITPRO/examples/gp32` for working code for each area.

## GP32 binary tools (gp32-tools)

The devkitPro `gp32-tools` package (1.0.4) is installed in the image and
provides five host-side binaries in `/opt/devkitpro/tools/bin`:

| Tool            | What it does | Used by |
|-----------------|--------------|---------|
| `b2fxec`        | Packs a raw binary into a **crunched** (compressed, self-decompressing) FXE/GXB with title, author, and icon fields. The `-A 3` algorithm roughly halves the size (15552 B -> 6320 B on the template demo). | Every build: `gp32_rules` runs `b2fxec -a "$(AUTHOR)" -t "$(TITLE)"`; `APP_TITLE`/`APP_AUTHOR` in the Makefile end up in the FXE header. Supports custom icons (`-b icon.bmp`). |
| `unfxe`         | Inverse of the packer: dumps the FXE header (title, author, packer) and extracts the payload. `unfxe -o out.gxb game.fxe` | Manual inspection of a built FXE |
| `gpd`           | GP32-aware ARM920T disassembler (interactive) for GXB/FXE payloads | Low-level inspection; prefer `objdump -d` on the debug ELF first |
| `zda_compressor`, `zda_tester` | Build/verify ZDA archives (the libmirko `zda.h` data-archive format) | Future asset pipelines |

Example inspection of a built game:

```
unfxe -o /tmp/game.gxb build/release/mygame.fxe   # header + payload
gpd /tmp/game.gxb                                  # disassemble (interactive)
```

## Additional libraries

- **Installed and available to games:** libmirko (primary SDK), newlib (C
  library, via devkitarm-newlib), zlib (bundled inside libmirko for data
  decompression helpers), devkitarm-cmake (CMake GP32 toolchain files, for
  projects that want CMake internally).
- **Available in devkitPro pacman but not installed by default:** `gba-dev`
  libs, `armv4t` portlibs (pkg-config wrappers). If a project needs a
  portlib, prefer extending the image over vendoring.
- **Requires a custom port:** SDL (do NOT use SDL as the GP32 target API -
  it is used by the host-side emulator only), libpng/libjpeg-style decoders,
  freetype. Port them per project if really needed.
- **Incompatible:** anything assuming a different CPU (ARM7/ARM11),
  OS syscalls, or hardware the GP32 lacks (e.g. 3D acceleration).

Do not install extra libraries into the image ad hoc: keep the image a
stable, documented baseline, and layer project-specific needs consciously
via a new pinned image build.

## Updating

1. `docker/Dockerfile`: update the literal tag in the first `FROM`
   (`devkitpro/devkitarm:20260610`) to a dated `devkitpro/devkitarm` tag,
   and/or update `GP32EMU_COMMIT` to a newer gp32emu commit.
2. Re-apply/verify `patches/gp32emu/*.patch` still apply; adjust them if
   upstream fixed the underlying behavior (and then delete the patch).
3. Rebuild: `make image`.
4. Re-run: `make smoke`.
5. Record the new versions in the table above; the image writes the real
   package versions to `/opt/gp32/versions.txt` at build time.

`--build-arg DEVKITPRO_TAG=...` is retired: the Dockerfile rejects tag values
and empty values instead of silently ignoring them. Its internal sentinel
default leaves the pinned `FROM` unchanged. For a local-only test with another
base tag, edit the literal first `FROM` line, build the image, then restore the
pinned tag before committing. Keep this single source of truth;
`/opt/gp32/versions.txt` intentionally does not repeat the base tag.
