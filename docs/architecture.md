# Architecture

## Goal

A portable, reproducible GamePark GP32 development environment. It works
the same on macOS and Windows 11 (and any other Docker-capable host):
everything GP32-specific lives inside one Docker image, and game
repositories stay small, independent, and host-agnostic.

```
+---------------------------------------------------+
| Host: macOS or Windows 11                          |
|                                                   |
|  ~/Development/GP32/   (or D:\Development\GP32\)   |
|      gp32-devbox\        (this repo, optional)    |
|      puzzle-game\        (independent game repo)  |
|      platform-game\      (independent game repo)  |
|                                                   |
|  VS Code + Dev Containers extension               |
|  Docker Desktop                                    |
+-----------------------+---------------------------+
                        |  bind mount (source stays on host)
                        v
+---------------------------------------------------+
| Container from image gp32-devbox:local             |
|                                                   |
|  /workspace          <- opened game repo          |
|  /opt/devkitpro      devkitARM + libmirko +       |
|                      gp32-tools (b2fxec)          |
|  /opt/gp32/gp32emu   headless runner + WASM web   |
|                      frontend                     |
|  /opt/gp32/template  game project template         |
|  /usr/local/bin      gp32-new/build/run/test/doctor|
|  /opt/gp32/bios      optional user BIOS mount     |
+---------------------------------------------------+
```

## Key decisions

**Official devkitPro base image.** `devkitpro/devkitarm` (Debian 12) already
ships the complete `gp32-dev` package group: devkitARM GCC, libmirko,
gp32-tools (b2fxec), the GP32 build rules (`gp32_rules`), crtls (`gp32.specs`)
and examples. The Dockerfile pins a dated tag (see `docker/Dockerfile`) and
only adds host-side tools, GP32emu, the devbox scripts, and the template.

**One shared image, many repositories.** The image is built once per machine
as `gp32-devbox:local`. Every game repository references that image by name
in its `.devcontainer/devcontainer.json`; no game repo contains toolchain
files or a Dockerfile. Game repos never reference the gp32-devbox checkout
by path.

**GP32emu from source, pinned.** GP32emu is cloned at a pinned commit, three
small documented patches are applied (see `patches/gp32emu/` and
[emulator.md](emulator.md)), and two of its frontends are built:

- `gp32_headless` - no-GUI core used by `make test` / `make headless`
- the WebAssembly browser frontend - used by `make run`, served over HTTP,
  so nothing graphical is needed on the host

**GNU Make as the only project build system.** Game Makefiles include
devkitPro's `gp32_rules`, which provide the canonical chain
`C -> ARM objects -> ELF -> binary -> FXE (b2fxec)`. The devbox Makefile adds
a debug/release configuration split and dev targets on top, without
reimplementing any FXE logic.

**Container paths only.** All scripts use `/opt/devkitpro`,
`/opt/gp32/...` and relative project paths. No absolute host paths, no
host environment variables, no dependency on the checkout location.

**Non-root container.** The image runs as user `vscode` (uid 1000) with
passwordless sudo, following the standard Dev Containers conventions.

## Repository layout

```
gp32-devbox/
    .devcontainer/devcontainer.json   devbox's own container (builds this repo)
    docker/Dockerfile                 the shared image
    patches/gp32emu/*.patch           documented GP32emu compat patches
    scripts/gp32-*                    tools installed into the image
    templates/game/                   copied by gp32-new; source of game repos
    tests/smoke/run.sh                end-to-end smoke tests
    docs/                             this documentation
    Makefile                          host-side: image / smoke / doctor-shell
```

## Data flow: from source to console

```
src/*.c --(arm-none-eabi-gcc, gp32_rules)--> build/<config>/*.o
        --> <name>.elf   (ARM32 EABI5, + .map file)
        --> <name>.bin   (objcopy)
        --> <name>.fxe   (b2fxec -a AUTHOR -t TITLE)
                |
                +--> make test:    gp32_headless --fxe ... --frames N
                |                  + ELF/FXE/framebuffer validation
                +--> make run:     browser frontend with the FXE preloaded
                +--> hardware:     copy .fxe to SmartMedia with your
                                   usual card-transfer tool
```
