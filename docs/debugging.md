# Debugging

## What is available

GP32emu (as of the pinned commit) has **no GDB stub or other external
debugger protocol**. There is therefore no target-side live debugging, and
the template deliberately ships an *empty* `launch.json` instead of a fake
debug configuration that could never connect.

What the environment provides instead:

### 1. Debug builds with full symbols

```
make debug
```

produces `build/debug/<name>.elf` compiled `-O0 -g`, plus
`<name>.elf.map` from the linker.

### 2. ELF/static inspection with ARM binutils

```
arm-none-eabi-objdump -dS build/debug/mygame.elf | less   # intermixed source
arm-none-eabi-readelf -h build/debug/mygame.elf            # header
arm-none-eabi-nm build/debug/mygame.elf | sort            # symbols
arm-none-eabi-addr2line -e build/debug/mygame.elf -f 0x0c000f68
arm-none-eabi-size build/debug/mygame.elf
```

The template includes the VS Code task **GP32: Disassemble (debug ELF)**.

The image also contains `arm-none-eabi-gdb`; you can use it in batch mode
against the ELF (no live target):

```
arm-none-eabi-gdb -batch -ex "info functions" build/debug/mygame.elf
```

### 3. Emulator-side execution inspection (headless runner)

While running the FXE, the emulator can dump machine state:

```
gp32-run --headless --frames 600 --dump-regs   --fxe game.fxe   # ARM register dump
gp32-run --headless --frames 600 --dump-lcd-regs --fxe game.fxe
gp32-run --headless --frames 600 --dump-cp15 --fxe game.fxe
gp32-run --headless --cycles 48000000 --dump-mem 0c7b4000 230400 fb.bin --fxe game.fxe
gp32-run --headless --frames 600 --trace --fxe game.fxe > trace.log      # instruction trace
gp32-run --headless --frames 600 --ppm frame.ppm --fxe game.fxe          # framebuffer
gp32-run --headless --frames 600 --button-at 1000f:BUTTON_A ...           # scripted input
```

A practical debugging loop:

1. Reproduce the issue with `--frames N --dump-frame bad.ppm`.
2. Add `--dump-regs` to see the PC/CPSR; map the PC back to source with
   `arm-none-eabi-addr2line`.
3. Use `--dump-mem` to inspect the framebuffer or work RAM at a given cycle.
4. Use `--trace` (verbose) to follow execution around the failure.

### 4. Framebuffer capture

`--ppm`/`--dump-frame` writes a standard PPM that any image viewer opens;
`gp32-test` uses it to assert that programs actually draw.

## Not supported (at this commit)

- Remote/target debugging with breakpoints, stepping, or live
  memory/register inspection (no GDB stub in GP32emu).
- Debugging on real hardware from the container (no USB access by design;
  hardware validation happens by running the FXE on the console).
