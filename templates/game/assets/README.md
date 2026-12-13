# Assets

Raw binary assets for the game go here. Two ways to use them:

1. Reference them from the Makefile so they are linked into the FXE.
   Add the directory to `SOURCES` (e.g. `SOURCES := src assets`) and list
   the file in `BINFILES` handling that the devkitARM rules provide
   (`.bin` files are converted to objects with `bin2s` and can be read
   from C through the generated `*_bin.h` headers).

2. Keep them out of the executable and load them from the SmartMedia
   card at runtime with libmirko file I/O (`fileio.h`).

Keep the total FXE size in mind: the GP32 work RAM is 8 MB, but the
SmartMedia deployment workflow favors compact executables.
