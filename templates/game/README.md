# GP32 game project

A GamePark GP32 homebrew project, generated from the gp32-devbox template.
It builds with the devkitPro devkitARM toolchain and libmirko inside the
`gp32-devbox:local` container. Nothing GP32-specific is required on your
machine (macOS or Windows alike) beyond Docker Desktop, VS Code, and the
Dev Containers extension.

## Requirements

- The shared image `gp32-devbox:local` must exist on this machine.
  If it is missing, build it once from the gp32-devbox checkout:

  ```
  cd gp32-devbox
  docker build -t gp32-devbox:local -f docker/Dockerfile .
  ```

## Open in VS Code

1. Open this folder in VS Code.
2. Run **Dev Containers: Reopen in Container**.
3. Wait for the container to start (first start is quick; the image is
   already built).

## Build and run

| Action                          | Command / task                |
|---------------------------------|-------------------------------|
| Release build (FXE)             | `make` / task *GP32: Build*    |
| Debug build                     | `make debug`                   |
| Interactive browser emulator    | `make run` / *GP32: Run Emulator* |
| Headless emulator run           | `make headless`                |
| Automated test (build + validate)| `make test`                    |
| Environment check               | `make doctor`                  |
| Clean / rebuild                 | `make clean` / `make rebuild`   |

`make run` prints a `http://localhost:<port>/...` URL. Open it in your
browser; the compiled FXE is loaded automatically (HLE mode, no BIOS needed).
VS Code forwards the port automatically when the task runs in the container.

## Build output

- `build/release/<name>.elf` - ARM executable with symbols and map file
- `build/release/<name>.fxe` - the file you deploy to the GP32 (SmartMedia)
- `build/debug/...`          - unoptimized build with debug information

`<name>` defaults to the project directory name; change it via `APP_ID` in
the Makefile. `APP_TITLE` and `APP_AUTHOR` are written into the FXE header.

## Deploying to a real GP32

Copy `build/release/<name>.fxe` to your SmartMedia card with the GP32 card
manager you already use. The FXE runs on European firmware 1.6.x. Emulator compatibility
does not guarantee hardware compatibility - test on real hardware before
releasing.

## Project layout

- `src/` - C sources
- `include/` - project headers
- `assets/` - raw binary assets (see assets/README.md)
- `tests/` - project-specific test notes and scripts (validation runs via
  `make test`, which exercises the emulator headlessly)

## Notes

- Rendering uses the classic GP32 double-buffer pattern (see src/main.c):
  draw into the hidden framebuffer, then flip with `gp_setFramebuffer(fb, 1)`
  which waits for the vertical blank. Drawing directly into the displayed
  buffer in a free-running loop makes the LCD sample half-drawn frames -
  visible as flicker/tearing on the emulator and on real hardware alike.
- Use LF line endings for sources and the Makefile (configured).
- Do not commit BIOS files or build output; both are ignored.
- If you ever build the same checkout through different container mount
  paths (e.g. a manual `docker run -v ...:/somewhere` and later the Dev
  Container), run `make clean` in between: the generated dependency files
  store absolute source paths from the mount that produced them.
