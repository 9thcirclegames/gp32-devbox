# gp32-devbox

A portable, reproducible development environment for the GamePark GP32
handheld console, based on Docker and VS Code Dev Containers.

Everything GP32-specific - the devkitARM toolchain, libmirko, the FXE
packaging tools, and the GP32emu emulator - lives inside one Docker image.
Your host - macOS or Windows 11, both fully supported - needs only:

- Docker Desktop (or a compatible Docker runtime)
- Visual Studio Code
- the VS Code **Dev Containers** extension
- Git

## What's inside the image

| Area | Components |
|------|------------|
| Toolchain | devkitPro devkitARM r68 (GCC 16.1.0, binutils 2.46, GDB 14.1), newlib, `gp32.specs`, GP32 build rules |
| SDK | libmirko 0.9.8 (`-lmirkoSDK`), GP32 examples, gp32-tools (`b2fxec`) |
| Emulator | GP32emu (gameblabla fork, pinned commit) - headless runner + browser WebAssembly frontend, with three small documented compatibility patches |
| Tools | `gp32-new`, `gp32-build`, `gp32-run`, `gp32-test`, `gp32-doctor` |
| Template | a ready-to-build libmirko game project (`/opt/gp32/template`) |

Full details: [docs/architecture.md](docs/architecture.md),
[docs/toolchain.md](docs/toolchain.md).

## Initial setup (once per machine)

```
git clone <this-repository>
cd gp32-devbox
docker build -t gp32-devbox:local -f docker/Dockerfile .
```

Verify the image:

```
make smoke          # end-to-end tests inside the image
make doctor-shell   # gp32-doctor environment report
```

Requirements: ~2 GB disk for the image; the build pulls the official
`devkitpro/devkitarm` base image. Works on Windows 11 x64, Linux, and
Apple Silicon (the image is multi-arch).

## First project

The fastest path - open this repository in VS Code, **Reopen in Container**
(it builds/uses the same Dockerfile), and in the container terminal:

```
cd /workspace
gp32-new hello-gp32 ../       # creates ../hello-gp32 next to this repo
```

Then on the host: open `hello-gp32` in VS Code, **Reopen in Container**,
and build with `make` (or the *GP32: Build* task).

`gp32-new` works from any GP32 Dev Container; you do not need the gp32-devbox
checkout open to create further projects. Details:
[docs/projects.md](docs/projects.md).

## Development workflow

Inside a game project's Dev Container:

```
make            # release build -> build/release/<name>.fxe (+ .elf, .map)
make debug      # debug build with symbols
make run        # browser emulator, FXE auto-loaded and started
make headless   # run N frames in the headless emulator
make test       # validate ELF + FXE + emulator run + framebuffer content
make smc        # SmartMedia card image: <name>.smc (FXE + converted assets)
make run-smc    # boot the card image in the browser emulator
make doctor     # environment check
make clean      # remove build/
make rebuild
```

`make run` prints a `http://localhost:<port>/?load=/game.fxe` URL; open it
in your browser. Controls: arrows = D-pad, X/S = A/B, A/D = L/R,
Enter = Start, Shift = Select.

Assets (`.bmp`/`.bin` files in `assets/`) are compiled into the FXE by
default and read through the `asset_read()`/`asset_size()` API
(`include/asset.h`). `make ASSET_SRC=smc` builds the same sources
streaming the assets from the SmartMedia card instead, for data too big
for RAM; details and emulator limits in `assets/README.md`.

### Real BIOS (optional, permanent)

If you own a firmware dump (e.g. the European 1.6.6 `gp32166m.bin`),
install it once per machine:

```
make install-bios FILE=/path/to/gp32166m.bin
```

It is stored in the Docker volume `gp32-bios`, mounted automatically by
every gp32 container at `/opt/gp32/bios`: the emulator uses it in `make
run` without any flag, it survives container rebuilds, and it never
enters Git repositories or the image. `--no-bios` forces HLE mode;
`make test` always uses HLE. Details and limits: [docs/emulator.md](docs/emulator.md).

Deploy to a real GP32 by copying `build/release/<name>.fxe` to the
SmartMedia card with your usual card-transfer tool. The European firmware
1.6.x runs these FXE files; the container never touches the console.

## Multiple repositories

```
D:\Development\GP32\
    gp32-devbox\      toolchain repo (image source)
    puzzle-game\      each game is an independent Git repository,
    platform-game\    all using the same gp32-devbox:local image
```

No submodules, no monorepo, no fixed checkout path. Parallel projects in
separate VS Code windows are supported (no container-name or port
collisions). Details: [docs/projects.md](docs/projects.md).

## Updating

```
# edit the pinned devkitpro/devkitarm tag in the first FROM and/or GP32EMU_COMMIT
# in docker/Dockerfile
make image
make smoke
```

Record new versions in [docs/toolchain.md](docs/toolchain.md); the image
writes the actual installed versions to `/opt/gp32/versions.txt` at build
time. When the GP32emu commit changes, verify the patches in
`patches/gp32emu/` still apply. `DEVKITPRO_TAG` is no longer a supported build
argument: its reserved `__retired__` value is accepted but does not select an
alternate base tag; the literal first `FROM` line remains authoritative.
Passing any other value, including an empty value, with
`--build-arg DEVKITPRO_TAG=...` makes the build fail. To try another base tag
locally, edit the literal first `FROM` line instead.

## Troubleshooting

| Symptom | Cause / fix |
|---------|-------------|
| "Unable to find image gp32-devbox:local" | Build it first (Initial setup). Game containers reference the prebuilt image and never build the SDK. |
| Dev container build fails at `patch` step | A gp32emu update made a patch stale; adjust `patches/gp32emu/` or the `GP32EMU_COMMIT` pin. |
| Missing GP32 headers (`gp32.h` not found) | You are building outside the Dev Container, or `DEVKITARM` is unset; run `make doctor`. |
| Linker error about `gp32.specs` | devkitarm-crtls package missing/broken in the image; rebuild the image. |
| `b2fxec` not found | PATH broken; run `make doctor`; rebuild the image. |
| Emulator shows a black/blank screen | Use `make test` (validates framebuffer content); for BIOS-booted titles check the BIOS mount; see [docs/emulator.md](docs/emulator.md). |
| Browser page opens but no audio | Browsers gate audio behind a user gesture; click the page once. |
| Browser page opens but the game does not load | The page was opened through an image built before patch 0003 (rebuild the image, then **Rebuild Container**), or an old cached page is shown - hard-reload (Ctrl/Cmd+Shift+R). Current versions auto-load the FXE on any URL of the served instance, including VS Code port-forward links. |
| Windows: bind mount/permission problems | Keep the project under a normal user folder (e.g. `D:\Development\GP32\...`); ensure the drive is shared in Docker Desktop settings. |
| macOS: bind mount/permission problems | Keep the project under a normal user folder (e.g. `~/Development/GP32/...`); grant Docker Desktop "File Sharing" access to that folder if prompted by macOS. |
| VS Code IntelliSense does not resolve headers | Build once (`make`) so `compile_commands.json` exists in `build/release/`; then reload the window. |
| Line-ending errors in the container (`make`/scripts fail) | Ensure Git checkouts use LF (`.gitattributes` enforces it for this repo). |
| "No rule to make target '/workspace/src/main.c', needed by 'main.o'" | A `build/` directory was produced with the project mounted at a different path (e.g. a plain `docker run -v ...:/workspace` before opening the Dev Container). Dependency files store absolute mount paths; run `make clean` once and rebuild. |

## Repository layout

```
.devcontainer/    Dev Container for the devbox repository itself
docker/           Dockerfile of the shared image
patches/gp32emu/  documented GP32emu compatibility patches
scripts/          gp32-new / gp32-build / gp32-run / gp32-test / gp32-doctor
templates/game/   the game project template (installed into the image)
tests/smoke/      end-to-end smoke tests (make smoke)
docs/             architecture, toolchain, emulator, debugging, projects
```

## Documentation

- [docs/architecture.md](docs/architecture.md) - design and data flow
- [docs/toolchain.md](docs/toolchain.md) - versions, rules, libmirko API map, updates
- [docs/emulator.md](docs/emulator.md) - emulator usage, BIOS policy, patches, limitations
- [docs/debugging.md](docs/debugging.md) - what debugging exists and what does not
- [docs/projects.md](docs/projects.md) - multi-project workflows
- [docs/github.md](docs/github.md) - GitHub publication and dependency-security handoff

## License

MIT for this repository's own files; the image contains third-party
components under their licenses (devkitPro GPL-with-exceptions, libmirko
zlib, GP32emu). See [LICENSE](LICENSE).
