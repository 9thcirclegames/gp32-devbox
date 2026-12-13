# Assets

Game assets live in this directory. The Makefile compiles every `.bmp`
and `.bin` file found here directly INTO the FXE, which is the primary
and simplest asset mechanism (same one used by the official devkitPro
`gp32-examples`, e.g. the `sprite` demo).

## 1. Assets compiled into the FXE (recommended)

Build pipeline (automatic, no Makefile edits needed):

    logo.bmp  --bmp2bin -x-->  logo.bin  --bin2s-->  logo.o + logo_bin.h

In C:

```c
#include "logo_bin.h"          /* generated in build/<config>/; include it
                                  BEFORE gp32.h (see note below) */
#include "gp32.h"

gp_drawSpriteH((u16 *)logo_bin, x, y, framebuffer);
```

Include order note: the generated `*_bin.h` includes `<stddef.h>`,
while `gp32.h`/`cpp_prototypes.h` does `#define size_t int`. If
`gp32.h` comes first, that macro corrupts the `size_t` typedef in
`<stddef.h>` and the build fails with "two or more data types in
declaration specifiers". Always include generated asset headers
before `gp32.h`.

- `bmp2bin -x` converts a 24-bit uncompressed BMP to raw 16-bit GP32
  pixels and prepends the libmirko sprite header (`SHEADER` in
  `sprite.h`: magic, width, height), so the `gp_drawSpriteH*` functions
  read the size from the data itself.
- `bin2s` links the data and generates `logo_bin.h`, which declares
  `logo_bin[]`, `logo_bin_end[]` and `logo_bin_size`.
- Drop `-x` (edit the `%.bin: %.bmp` rule in the Makefile) for
  headerless pixel data; then draw it with `gp_drawSprite` /
  `gp_drawSpriteT`, passing the size yourself.
- Raw `.bin` files (any format you like: maps, levels, audio) follow the
  same path: `data.bin` -> `data_bin[]` + `data_bin.h`.
- Caveat: `foo.bmp` and `foo.bin` would both map to the symbol
  `foo_bin`; keep the basenames unique.

Keep the total FXE size in mind: GP32 work RAM is 8 MB (the FXE is
loaded there whole), so for large data the SmartMedia route below is
the right tool.

## 2. Assets on the SmartMedia card (real hardware)

On a real console, games shipped the FXE as `gpmm/<appid>.fxe` plus
asset files in `gpmm/<appid>/`, read at runtime through the libmirko
SmartMedia filesystem (`smc_read`, `smc_fopen` in `gp32.h`):

```c
smc_file *f = smc_fopen("dev0:\\gpmm\\<appid>\\level1.bin", "r");
```

`make smc` packages the built FXE and this `assets/` directory into a
flashable card image (`build/<config>/<appid>.smc`, GPMM layout, ready
for your Windows SmartMedia tool). `make run-smc` boots that image in
the browser emulator.

Emulator limitation: direct-booting an SMC image works, but the
libmirko SmartMedia *read* API does not work in gp32emu (its GPIO NAND
model does not implement the protocol libmirko uses), so a program
that calls `smc_read`/`smc_fopen` will report a missing card inside
the emulator. Compiled-in assets (mechanism 1) are therefore the way
to go while developing against the emulator; the SMC image remains the
correct deployment format for real hardware.
