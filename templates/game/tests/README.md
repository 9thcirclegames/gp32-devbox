# Tests

Automated validation of this project runs with:

```
make test
```

It builds the release configuration and then runs `gp32-test`, which:

1. verifies the ELF is a 32-bit ARM EABI5 executable,
2. verifies the FXE has a valid `fxe ` header,
3. executes the FXE in the headless emulator for a configurable number of
   frames,
4. checks that the captured framebuffer actually shows drawn content.

Put project-specific test notes, extra emulator input scripts, or additional
check scripts in this directory. The generic `gp32-test` checks live in the
development image; see the gp32-devbox repository documentation.
