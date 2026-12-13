#!/usr/bin/env bash
# gp32-devbox smoke tests.
#
# Validates the complete environment inside the gp32-devbox image:
#   1. gp32-doctor reports a functional environment
#   2. two independent projects can be generated (gp32-new)
#   3. each project builds; ELF is ARM32 EABI5; FXE has a valid header
#   4. the FXE runs in the headless emulator with visible framebuffer content
#   5. generated projects contain no references to a devbox checkout
#   6. make clean removes build output
#   7. assets (.bmp) are compiled into the FXE and rendered correctly
#   8. a SmartMedia card image boots headless (gp32-smc)
#
# Run from the repository root, on the host:
#   make smoke
# or directly inside a gp32-devbox container:
#   bash tests/smoke/run.sh

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="$(mktemp -d /tmp/gp32-smoke.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT

step() { printf '\n=== %s ===\n' "$1"; }
die()  { printf '\nSMOKE TEST FAILED: %s\n' "$1" >&2; exit 1; }

step "1/8 gp32-doctor"
gp32-doctor >/dev/null || die "gp32-doctor reported failures"

step "2/8 generate two independent projects"
gp32-new smoke-game-one "$WORK" >/dev/null
gp32-new smoke-game-two "$WORK" >/dev/null
[ -f "$WORK/smoke-game-one/Makefile" ] || die "generated project has no Makefile"
[ -f "$WORK/smoke-game-one/src/main.c" ] || die "generated project has no sources"
[ -f "$WORK/smoke-game-one/.devcontainer/devcontainer.json" ] || die "generated project has no devcontainer"

step "3/8 build both projects (release + debug)"
make -C "$WORK/smoke-game-one" >/dev/null || die "game-one release build failed"
make -C "$WORK/smoke-game-one" debug >/dev/null || die "game-one debug build failed"
make -C "$WORK/smoke-game-two" >/dev/null || die "game-two release build failed"

ELF1="$WORK/smoke-game-one/build/release/smoke-game-one.elf"
FXE1="$WORK/smoke-game-one/build/release/smoke-game-one.fxe"
ELF2="$WORK/smoke-game-two/build/release/smoke-game-two.elf"
FXE2="$WORK/smoke-game-two/build/release/smoke-game-two.fxe"
[ -f "$ELF1" ] && [ -s "$ELF1" ] || die "missing ELF: $ELF1"
[ -f "$FXE1" ] && [ -s "$FXE1" ] || die "missing FXE: $FXE1"
[ -f "$ELF2" ] && [ -s "$ELF2" ] || die "missing ELF: $ELF2"
[ -f "$FXE2" ] && [ -s "$FXE2" ] || die "missing FXE: $FXE2"

arm-none-eabi-readelf -h "$ELF1" | grep -q 'Machine:.*ARM' || die "ELF is not ARM"
arm-none-eabi-readelf -h "$ELF1" | grep -q 'Class:.*ELF32' || die "ELF is not ELF32"
arm-none-eabi-readelf -h "$ELF1" | grep -Eq 'EABI5|Version5 EABI' || die "ELF is not EABI5"
python3 -c "import sys; sys.exit(0 if open(sys.argv[1],'rb').read(4) == b'fxe ' else 1)" "$FXE1" \
    || die "FXE1 has no valid 'fxe ' magic"

step "4/8 headless emulator execution + framebuffer validation (make test)"
make -C "$WORK/smoke-game-one" test || die "make test failed for game-one"
make -C "$WORK/smoke-game-two" test || die "make test failed for game-two"

step "5/8 project independence (no devbox path references)"
if grep -rIn --exclude-dir=build -e '\.\./' -e '/opt/gp32/template' \
        -e '/workspace/' -e '/home/' "$WORK/smoke-game-one" >/dev/null 2>&1; then
    die "generated project references the devbox checkout or container paths"
fi
# same emulator instance serves both projects: just verify the runner exists
command -v gp32-run >/dev/null || die "gp32-run not found in PATH"

step "6/8 clean removes build output"
make -C "$WORK/smoke-game-one" clean >/dev/null
[ ! -e "$WORK/smoke-game-one/build" ] || die "make clean left build output behind"

step "7/8 asset pipeline: .bmp compiled into the FXE"
# a 16x16 24bpp BMP (red border, green fill), bottom-up like every BMP
python3 - "$WORK/smoke-game-one/assets/logo.bmp" <<'PY'
import struct, sys
w = h = 16
rows = []
for y in range(h):
    row = b""
    for x in range(w):
        border = x in (0, w - 1) or y in (0, h - 1)
        row += b"\x00\x00\xff" if border else b"\x00\xff\x00"  # BGR
    rows.append(row)
data = b"".join(reversed(rows))  # BMP rows are stored bottom-up
fh = struct.pack("<IHHI", 14 + 40 + len(data), 0, 0, 54)
ih = struct.pack("<IiiHHIIiiII", 40, w, h, 1, 24, 0, len(data), 0, 0, 0, 0)
open(sys.argv[1], "wb").write(b"BM" + fh + ih + data)
PY

cat > "$WORK/smoke-game-one/src/main.c" <<'EOF'
/* Smoke-test variant: draws a sprite compiled into the FXE (logo.bmp in
   assets/, converted by bmp2bin -x and linked as logo_bin). Generated
   asset headers must be included BEFORE gp32.h, which #defines size_t
   and would clash with the <stddef.h> the generated header includes. */
#include "logo_bin.h"
#include "gp32.h"
#include "colors.h"

static u16 *const fb[2] = { (u16 *)FRAMEBUFFER1, (u16 *)FRAMEBUFFER2 };

int main(void)
{
    int shown = 0;
    int x = (LCD_WIDTH - 16) / 2;
    int y = (LCD_HEIGHT - 16) / 2;

    gp_setCpuspeed(33);
    gp_initFramebuffer(fb[0], 16, 80);
    gp_clearFramebuffer16(fb[0], COLOR_BACKGROUND);
    gp_clearFramebuffer16(fb[1], COLOR_BACKGROUND);

    for (;;) {
        u16 buttons = gp_getButton();
        if (buttons & BUTTON_LEFT)  x -= 2;
        if (buttons & BUTTON_RIGHT) x += 2;
        if (buttons & BUTTON_UP)    y -= 2;
        if (buttons & BUTTON_DOWN) y += 2;
        if (x < 0) x = 0;
        if (y < 0) y = 0;
        if (x > LCD_WIDTH - 16)  x = LCD_WIDTH - 16;
        if (y > LCD_HEIGHT - 16) y = LCD_HEIGHT - 16;

        int back = shown ^ 1;
        gp_clearFramebuffer16(fb[back], COLOR_BACKGROUND);
        gp_drawSpriteH((u16 *)logo_bin, x, y, fb[back]);
        gp_setFramebuffer(fb[back], 1);
        shown = back;
    }
}
EOF

make -C "$WORK/smoke-game-one" >/dev/null || die "asset build failed"
ELF1="$WORK/smoke-game-one/build/release/smoke-game-one.elf"
FXE1="$WORK/smoke-game-one/build/release/smoke-game-one.fxe"
# the FXE payload is crunched by b2fxec, so check the uncompressed ELF for
# both the asset data (bmp2bin sprite header) and its symbol
python3 -c "import sys; d=open(sys.argv[1],'rb').read(); sys.exit(0 if b'Mr.M' in d else 1)" "$ELF1" \
    || die "ELF does not contain the converted asset data"
arm-none-eabi-nm "$ELF1" | grep -q "logo_bin$" || die "ELF has no logo_bin symbol"
make -C "$WORK/smoke-game-one" test >/dev/null || die "make test failed with the asset project"

step "8/8 SmartMedia card image boots headless (gp32-smc)"
make -C "$WORK/smoke-game-one" smc >/dev/null || die "make smc failed"
SMC1="$WORK/smoke-game-one/build/release/smoke-game-one.smc"
[ -s "$SMC1" ] || die "make smc produced no card image"
gp32-run --headless --frames 300 "$SMC1" >/dev/null || die "headless SMC boot failed"

printf '\nALL SMOKE TESTS PASSED\n'
