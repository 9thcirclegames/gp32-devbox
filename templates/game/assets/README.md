# Assets

Game assets live in this directory and are read through the small
asset API in `include/asset.h`, so the same source works with the
assets compiled into the executable or streamed from the SmartMedia
card:

```c
#include "asset.h"

static unsigned char level[8192];

int n = asset_read("level1.bin", level, sizeof level);  /* -1 if missing */
int sz = asset_size("level1.bin");
```

## ASSET_SRC=embedded (default)

Every `.bmp` and `.bin` file here is compiled INTO the FXE:

    logo.bmp  --bmp2bin -x-->  logo.bin  --bin2s-->  logo.o + logo_bin.h

plus a generated lookup table (`gp32-assettable`) that backs
`asset_read`/`asset_size`. Works everywhere, including the emulator,
and the whole payload is crunched by `b2fxec` at no cost to you.

Direct access to the linked data is also possible when the zero-copy
pointer matters (sprites drawn every frame):

```c
#include "logo_bin.h"   /* must come BEFORE gp32.h: the generated header
                           includes <stddef.h>, which conflicts with the
                           size_t macro defined by gp32.h */
#include "gp32.h"

gp_drawSpriteH((u16 *)logo_bin, x, y, framebuffer);
```

## ASSET_SRC=smc (hardware streaming)

`make ASSET_SRC=smc` builds the same sources reading assets at
runtime from the card (`\gpmm\<appid>\<name>` via libmirko `smc_*`),
without embedding any data (output in `build/<config>-smc`). Use this
when assets do not fit RAM comfortably: audio, cutscenes, big level
banks. Both modes serve identical bytes behind identical names —
`gp32-smc` converts `.bmp` with the same `bmp2bin -x`.

Card image for a streaming build:

    make smc ASSET_SRC=smc

which packages the small FXE plus the converted assets in
`build/<config>-smc/<appid>.smc`.

## Limits and constraints

- **Keep this directory flat** (no subdirectories): embedded symbol
  names are basenames, so `a/x.bin` and `b/x.bin` would collide.
  Subdirectories are fine on the card but not in embedded mode.
- **Emulator**: `ASSET_SRC=smc` file reads work on real hardware only.
  gp32emu does not implement the low-level card protocol libmirko
  uses (see docs/emulator.md); `asset_read` will return -1 inside the
  emulator. Develop with the default, validate streaming on hardware.
- Keep the uncompressed FXE under the 8 MB work RAM: on a streaming
  build the FXE itself must fit; the rest can live on the card.
