/*
 * GP32 hello-world / controller demo.
 *
 * A minimal libmirko program that:
 *   - initializes the CPU and the 16-bit framebuffer
 *   - shows a recognizable picture (title, help text, colored rectangle)
 *   - reads the controller every frame (D-pad moves, A cycles the rectangle
 *     color, B toggles the movement speed)
 *   - runs in a controlled main loop
 *
 * Rendering uses the classic GP32 double-buffer pattern (see the
 * devkitPro "doublebuffer" example): each frame is drawn into the hidden
 * buffer and then flipped onto the display with gp_setFramebuffer(fb, 1),
 * which waits for the vertical blank. Drawing directly into the displayed
 * framebuffer without syncing makes the LCD sample half-drawn frames,
 * which shows up as flicker and tearing - on real hardware too.
 *
 * Real hardware note: the resulting FXE runs on a European GP32 with
 * firmware 1.6.x; copy it to the SmartMedia card with your usual tool.
 */

#include "gp32.h"
#include "colors.h"

#define RECT_SIZE 16

/* The two fixed GP32 framebuffers; one is shown while the other is drawn. */
static u16 *const fb[2] = { (u16 *)FRAMEBUFFER1, (u16 *)FRAMEBUFFER2 };

static void draw_rect(int x, int y, int size, u16 color, u16 *dst)
{
    int dx, dy;
    for (dy = 0; dy < size; dy++)
        for (dx = 0; dx < size; dx++)
            gp_drawPixel16(x + dx, y + dy, color, dst);
}

int main(void)
{
    int x = (LCD_WIDTH - RECT_SIZE) / 2;
    int y = (LCD_HEIGHT - RECT_SIZE) / 2;
    int speed = 2;
    unsigned color_index = 0;
    int shown = 0; /* index of the buffer currently on display */

    gp_setCpuspeed(33);
    gp_initFramebuffer(fb[0], 16, 80);
    gp_clearFramebuffer16(fb[0], COLOR_BACKGROUND);
    gp_clearFramebuffer16(fb[1], COLOR_BACKGROUND);

    for (;;) {
        u16 buttons = gp_getButton();

        if (buttons & BUTTON_LEFT)  x -= speed;
        if (buttons & BUTTON_RIGHT) x += speed;
        if (buttons & BUTTON_UP)    y -= speed;
        if (buttons & BUTTON_DOWN)  y += speed;
        if (buttons & BUTTON_A)     color_index = (color_index + 1) % RECT_COLOR_COUNT;
        if (buttons & BUTTON_B)     speed = (speed == 2) ? 4 : 2;

        if (x < 0) x = 0;
        if (y < 0) y = 0;
        if (x > LCD_WIDTH  - RECT_SIZE) x = LCD_WIDTH  - RECT_SIZE;
        if (y > LCD_HEIGHT - RECT_SIZE) y = LCD_HEIGHT - RECT_SIZE;

        int back = shown ^ 1; /* draw the next frame into the hidden buffer */

        gp_clearFramebuffer16(fb[back], COLOR_BACKGROUND);
        gp_drawString(8,  8, 22, "GP32 devbox: hello", COLOR_TEXT_TITLE, fb[back]);
        gp_drawString(8, 24, 22, "DPAD move A color", COLOR_TEXT_HELP, fb[back]);
        gp_drawString(8, 36, 22, "B speed", COLOR_TEXT_HELP, fb[back]);
        draw_rect(x, y, RECT_SIZE, RECT_COLORS[color_index], fb[back]);

        /* tear-free flip: waits for the vertical blank, then the LCD
           scans out the new frame while the next one is drawn elsewhere */
        gp_setFramebuffer(fb[back], 1);
        shown = back;
    }
}
