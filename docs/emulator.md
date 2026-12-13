# Emulator (GP32emu)

The environment uses GP32emu, the optimized GP32 emulator from
<https://github.com/gameblabla/gp32emu>, built inside the development image
at the pinned commit `6e5091f115fb1976f128a9696f59b2e421eb62b0`
(see `docker/Dockerfile`).

Two frontends are built:

1. **`gp32_headless`** - a no-GUI runner used by `make test`, `make headless`
   and `gp32-run --headless`.
2. **WebAssembly browser frontend** - used by `make run` / `gp32-run` for
   interactive play, served by a small HTTP server inside the container so
   that nothing graphical is needed on the host.

## Executing games

```
# interactive: prints a URL; open it in a browser; game auto-loads and starts
gp32-run build/release/mygame.fxe

# headless: run 600 frames, exit code reflects emulator status
gp32-run --headless --frames 600 --ppm frame.ppm build/release/mygame.fxe

# automated validation (ELF + FXE + emulator + framebuffer checks)
make test
```

The headless runner supports, among others: `--frames N`, `--cycles N`,
`--dump-frame out.ppm`, `--dump-at CYC:out.ppm`, `--dump-regs`,
`--dump-lcd-regs`, `--dump-mem ADDR LEN out.bin`, `--buttons MASK`,
`--button-at CYC:MASK`, `--input-script script.txt`, `--record-mkv out.mkv`,
`--trace`, `--jit`/`--no-jit`, `--progress`. See `gp32_headless` with no
arguments for the full usage text.

Keyboard mapping in the browser frontend: arrows = D-pad, X/S = A/B,
A/D = L/R, Enter = Start, Shift = Select (remappable from the page panel;
Gamepad API controllers and touch controls also work).

## BIOS handling

- **No BIOS is required** for homebrew FXE files: the emulator uses
  HLE/direct-load mode automatically. This is the mode used by `make test`
  (always, so results never depend on user files) and by `make run` when no
  BIOS is installed.
- **Installing your own BIOS (permanent, automatic).** The BIOS lives in
  the Docker volume `gp32-bios`, which every gp32 devcontainer mounts at
  `/opt/gp32/bios`. Install your firmware dump once per machine from the
  gp32-devbox checkout:

  ```
  make install-bios FILE=path/to/gp32166m.bin   # European 1.6.6 dump
  make list-bios                                 # verify
  ```

  After installing (and rebuilding any running container), `make run` /
  `gp32-run` pick any `*.bin` in the volume up automatically: the browser
  frontend boots the real firmware. `--no-bios` forces HLE/direct-load for
  a quick dev loop; `make test` always stays HLE.
- **What the real BIOS gives you**: the authentic firmware boot and menu,
  and real-firmware booting of commercial SmartMedia images (load a
  `.smc` from the panel or via `--bios ... --smc game.smc`).
- **What is NOT guaranteed**: a bare homebrew FXE cannot appear in the
  firmware's game menu (on real hardware it would have to be on the
  SmartMedia card's filesystem). To run a homebrew FXE with a BIOS
  present, tick "Use HLE BIOS for game launch" in the panel, or run with
  `--no-bios`. Full-firmware homebrew boot would require building an SMC
  image with the FXE inside `GPMM`; that is not implemented.
- **No proprietary BIOS file is distributed with this environment**, and
  BIOS files must never be committed to Git (`.gitignore` excludes them).

## Applied compatibility patches

The pinned GP32emu commit does not run libmirko-based homebrew out of the
box. Three small, documented patches are applied at image build time
(`patches/gp32emu/`):

| Patch | Problem | Fix |
|-------|---------|-----|
| `0001-lcdcon5-vstatus.patch` | libmirko's `gp_setFramebuffer`/`gp_initFramebuffer` poll `LCDCON5[18:17]` as a live VSTATUS field ("wait for active line"). GP32emu only modeled live status in `LCDCON1`, so every libmirko program hung forever at init. | Synthesize `LCDCON5[18:17]` from the same live LCD line counter already used for `LCDCON1` (in both IO read paths). Strictly closer to real hardware. |
| `0002-fine-run-slice.patch` | `gp_waitVsync` polls `LCDCON1` LINECNT for specific values (1, 319). The ARM core ran in 32768-cycle slices and the SOC tick only ran between slices, so the polled value was frozen for ~20 scan lines and the loop starved. | Reduce the execution slice to 1024 cycles so live LCD status fields are observable by polling loops in every frontend. |
| `0003-web-url-autoload.patch` | The browser frontend could only load FXE via file picker / drag-and-drop. | Add `window.GP32_AUTOLOAD` (injected into the served page by `gp32-run`) plus `?bios=`/`?load=` URL parameters, so the built FXE auto-loads on any URL of the served instance - including VS Code port-forward links, which drop query parameters. |
| `0004-audio-autoplay-fix.patch` | `start()` awaits `ensureAudio()`, which awaits `AudioContext.resume()`. Under the browser autoplay policy `resume()` never resolves without a user gesture, so an auto-loaded game stayed at "game loaded", frame 0, PC 0 - the machine never started. | `ensureAudio()` fires `resume()` without blocking machine start; `pointerdown`/`keydown` listeners resume audio on the first interaction, so sound begins with the first click/keypress. |

Patches 1 and 2 were validated by executing the official devkitPro
libmirko hello-world example and this template's demo game headlessly
(before: hang at framebuffer init, black frame; after: correct render).
Patch 3 was validated with a scripted headless-Chrome session: page opens,
FXE auto-loads, emulator state reaches `running`, and the canvas shows the
expected picture.

When updating the GP32emu commit, re-check whether these patches are still
needed; delete them if upstream fixed the behavior.

## SmartMedia card images

`gp32-smc` (exposed as `make smc` in game projects) packages the built
FXE and the `assets/` directory into a 16 MB SSFDC card image with the
GP32 GPMM layout (`gpmm/<appid>.fxe` + `gpmm/<appid>/...`), the same
structure the real firmware and libmirko expect. `.bmp` assets are
converted with `bmp2bin -x` exactly like the embedded pipeline, so
both asset modes (`ASSET_SRC=embedded|smc`) see identical bytes:

    make smc        # build/release/<appid>.smc
    make run-smc    # boot the image in the browser emulator
    gp32-run --headless --frames 300 build/release/<appid>.smc

Direct-booting an SMC image works in the emulator (validated by the
smoke tests) and on real hardware the image is exactly what you flash
with your card-transfer tool. `gp32-run` auto-detects `.smc` files and
serves them to the browser frontend like an FXE.

With a real BIOS installed, booting an SMC image goes through the
actual firmware menu, which is the closest emulator experience to the
real console.

## Known limitations (documented, tested where noted)

- **HLE vs real firmware**: HLE/direct-load implements enough of the boot
  flow to run homebrew FXE files, but not all BIOS services. Some
  commercial titles require a real BIOS. Compatibility on the emulator is
  never a guarantee of compatibility on hardware.
- **SmartMedia**: SMC images can be run via `--smc` and SmartMedia writes
  are emulated (`--save-smc`), but the *filesystem-level* behavior of the
  real firmware's file manager is not modeled. Moreover the emulator's
  GPIO NAND model does not implement the low-level SSFDC read protocol
  that libmirko's `smc_read`/`smc_fopen` use: the ID handshake returns
  corrupted values and libmirko reports a missing card. Runtime asset
  loading from SMC therefore does not work in the emulator (diagnosed;
  would need a bit-level protocol patch); use compiled-in assets for
  development and SMC images for real-hardware deployment.
- **Audio**: the headless runner can dump WAV/record MKV; the browser
  frontend uses an AudioWorklet. Browser autoplay policy: the machine runs
  immediately, audio starts with your first click/keypress on the page
  (patch 0004).
- **Graphics**: 16-bpp and 8-bpp modes used by libmirko render correctly
  (validated). The optional LCD persistence / frame interpolation effects
  are off by default.
- **No GDB stub**: GP32emu has no external debugger protocol at this
  commit (see [debugging.md](debugging.md)).
- **WASM build**: uses the portable bytecode interpreter only (the x86_64
  dynarec is not available in WebAssembly); performance is adequate for
  development.
- The frame dump of the headless runner is a 240x320 portrait PPM.
