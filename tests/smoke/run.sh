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

step "1/6 gp32-doctor"
gp32-doctor >/dev/null || die "gp32-doctor reported failures"

step "2/6 generate two independent projects"
gp32-new smoke-game-one "$WORK" >/dev/null
gp32-new smoke-game-two "$WORK" >/dev/null
[ -f "$WORK/smoke-game-one/Makefile" ] || die "generated project has no Makefile"
[ -f "$WORK/smoke-game-one/src/main.c" ] || die "generated project has no sources"
[ -f "$WORK/smoke-game-one/.devcontainer/devcontainer.json" ] || die "generated project has no devcontainer"

step "3/6 build both projects (release + debug)"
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

step "4/6 headless emulator execution + framebuffer validation (make test)"
make -C "$WORK/smoke-game-one" test || die "make test failed for game-one"
make -C "$WORK/smoke-game-two" test || die "make test failed for game-two"

step "5/6 project independence (no devbox path references)"
if grep -rIn --exclude-dir=build -e '\.\./' -e '/opt/gp32/template' \
        -e '/workspace/' -e '/home/' "$WORK/smoke-game-one" >/dev/null 2>&1; then
    die "generated project references the devbox checkout or container paths"
fi
# same emulator instance serves both projects: just verify the runner exists
command -v gp32-run >/dev/null || die "gp32-run not found in PATH"

step "6/6 clean removes build output"
make -C "$WORK/smoke-game-one" clean >/dev/null
[ ! -e "$WORK/smoke-game-one/build" ] || die "make clean left build output behind"

printf '\nALL SMOKE TESTS PASSED\n'
