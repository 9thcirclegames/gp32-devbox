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
 * Real hardware note: the resulting FXE runs on a European GP32 with firmware
 * 1.6.x; copy it to the SmartMedia card with your usual Windows tool.
 */

#include "gp32.h"
#include "colors.h"

#define RECT_SIZE 16

static u16 *const framebuffer = (u16 *)FRAMEBUFFER;

static void draw_rect(int x, int y, int size, u16 color)
{
    int dx, dy;
    for (dy = 0; dy < size; dy++)
        for (dx = 0; dx < size; dx++)
            gp_drawPixel16(x + dx, y + dy, color, framebuffer);
}

int main(void)
{
    int x = (LCD_WIDTH - RECT_SIZE) / 2;
    int y = (LCD_HEIGHT - RECT_SIZE) / 2;
    int speed = 2;
    unsigned color_index = 0;

    gp_setCpuspeed(33);
    gp_initFramebuffer(framebuffer, 16, 80);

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

        gp_clearFramebuffer16(framebuffer, COLOR_BACKGROUND);
        gp_drawString(8,  8, 22, "GP32 devbox: hello", COLOR_TEXT_TITLE, framebuffer);
        gp_drawString(8, 24, 22, "DPAD move A color", COLOR_TEXT_HELP, framebuffer);
        gp_drawString(8, 36, 22, "B speed", COLOR_TEXT_HELP, framebuffer);
        draw_rect(x, y, RECT_SIZE, RECT_COLORS[color_index]);
    }
}
