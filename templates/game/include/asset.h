/*
 * asset.h - uniform access to game assets, independent of where they live.
 *
 * The same game source builds in two asset modes (Makefile: ASSET_SRC):
 *
 *   ASSET_SRC=embedded (default)  assets are compiled into the FXE
 *                                 (bin2s objects + generated lookup table);
 *                                 works everywhere, including the emulator.
 *
 *   ASSET_SRC=smc                 assets are read at runtime from the
 *                                 SmartMedia card (\\gpmm\\<app>\\<name>),
 *                                 through libmirko's smc_* file I/O; use for
 *                                 data too big to keep in RAM, on hardware.
 *
 * In both modes the bytes behind a given name are identical: gp32-smc
 * converts .bmp files with bmp2bin exactly like the embedded pipeline,
 * so "logo.bin" is the same data in either mode.
 *
 * The embedded mode is the default because the emulator does not
 * implement the low-level card protocol used by libmirko's smc_* API.
 * The smc_* calls work on real hardware.
 */

#ifndef GP32_ASSET_H
#define GP32_ASSET_H

typedef struct {
    const char *name;             /* e.g. "logo.bin" */
    const unsigned char *data;    /* embedded mode only */
    unsigned size;                /* size in bytes */
} gp32_asset_entry;

/* Copy up to max bytes of the asset into dst.
   Returns the number of bytes copied, or -1 if the asset does not exist. */
int asset_read(const char *name, void *dst, unsigned max);

/* Size of the asset in bytes, or -1 if the asset does not exist. */
int asset_size(const char *name);

#endif /* GP32_ASSET_H */
