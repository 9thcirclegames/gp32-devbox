#ifndef GP32_COLORS_H
#define GP32_COLORS_H

#include "gp32.h"

/* GP32RGB(r, g, b) packs 5-bit channels into a 16-bit pixel (LSB = alpha). */

#define COLOR_BACKGROUND GP32RGB(0, 0, 10)
#define COLOR_TEXT_TITLE  GP32RGB(31, 31, 31)
#define COLOR_TEXT_HELP   GP32RGB(18, 18, 18)

static const u16 RECT_COLORS[] = {
    GP32RGB(31, 0, 0),
    GP32RGB(0, 31, 0),
    GP32RGB(0, 0, 31),
    GP32RGB(31, 31, 0),
    GP32RGB(0, 31, 31),
};

#define RECT_COLOR_COUNT ((unsigned)(sizeof(RECT_COLORS) / sizeof(RECT_COLORS[0])))

#endif /* GP32_COLORS_H */
