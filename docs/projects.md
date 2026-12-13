# Projects: creating and reusing game repositories

## One image, many repositories

All GP32 game repositories on a machine share the same prebuilt Docker
image, `gp32-devbox:local`. Game repositories never contain toolchain files
and never reference the gp32-devbox checkout by path, so they stay small,
independent, and movable:

```
~/Development/GP32/          (or D:\Development\GP32\ on Windows)
    gp32-devbox/         the toolchain repository (build the image from here)
    puzzle-game\        independent game repo
    platform-game\      independent game repo
    gfx-experiments\    independent game repo
```

## Bootstrap (once per machine)

```
git clone <gp32-devbox-repo-url>
cd gp32-devbox
docker build -t gp32-devbox:local -f docker/Dockerfile .
```

(or `make image`). You can verify the image afterwards with `make smoke`
and `make doctor-shell`. The gp32-devbox checkout is needed only to build
the image; day-to-day game development never touches it.

## Creating a new game

From any gp32-devbox container (the devbox repo's own Dev Container, or any
game project's Dev Container):

```
gp32-new my-first-game            # created in the current directory
gp32-new --git my-first-game      # also initialize a Git repository
gp32-new my-first-game ../games   # or into a specific parent directory
```

`gp32-new` copies the project template that is installed in the image
(`/opt/gp32/template`). By default it does NOT create a Git repository.

Then open the new folder in VS Code and select
**Dev Containers: Reopen in Container**. The project's
`.devcontainer/devcontainer.json` references `gp32-devbox:local`; no build
happens because the image already exists.

If the image is missing, VS Code fails with "Unable to find image
gp32-devbox:local" - run the bootstrap above once.

## Generated project contents

```
my-first-game/
    .devcontainer/devcontainer.json   references gp32-devbox:local
    .vscode/                           tasks, IntelliSense, settings
    src/main.c                         libmirko hello/move demo
    include/colors.h                   color constants (include-path demo)
    assets/                            raw binary assets (optional)
    tests/README.md                    how validation runs
    Makefile                           devkitPro gp32_rules based
    .gitignore
    README.md
```

Everything needed to describe the development environment travels with the
project; only the toolchain binaries live in the image. A project works
after being moved to another directory, cloned onto another machine, or
opened in parallel with other projects.

## Parallel projects

Two (or more) GP32 projects can be open in separate VS Code windows at the
same time:

- Each Dev Container gets its own container instance (per-project
  workspace) - no shared writable build directories.
- The browser emulator picks the first free port from 8008 upward
  (`GP32_EMU_PORT` overrides), so two `make run` sessions do not collide;
  VS Code auto-forwards the port and prints the URL.
- The image is read-only shared state; per-project state (build output,
- FXE) stays inside each project's `build/` folder.

## Deploying to a real GP32

Build the release FXE (`make`), then copy `build/release/<app>.fxe`
from your host filesystem to the SmartMedia card with the GP32 card
manager you already use (typically the Windows SmartMedia tool; use the
equivalent on macOS). The devbox intentionally does not implement USB
transfer; the container has no USB access, and your existing tool is the
supported path.
