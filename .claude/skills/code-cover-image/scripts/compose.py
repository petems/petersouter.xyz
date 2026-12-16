"""Composite a freeze-rendered code window onto a Carbon-style gradient.

Usage: python compose.py WINDOW_PNG OUTPUT_PNG [--gradient NAME] [--width PX]
"""
import argparse

from PIL import Image, ImageFilter

GRADIENTS = {
    # name: list of (position 0..1, (r, g, b)) stops along the diagonal
    "sunset": [(0.0, (120, 87, 255)), (0.55, (232, 92, 180)), (1.0, (255, 166, 102))],
    "ocean": [(0.0, (33, 147, 176)), (0.5, (56, 189, 248)), (1.0, (109, 213, 237))],
    "forest": [(0.0, (19, 78, 94)), (0.5, (52, 168, 83)), (1.0, (180, 230, 120))],
    "candy": [(0.0, (255, 95, 109)), (0.5, (255, 140, 180)), (1.0, (255, 195, 113))],
    "midnight": [(0.0, (15, 32, 39)), (0.5, (44, 83, 100)), (1.0, (93, 120, 170))],
    "grey": [(0.0, (171, 184, 195)), (1.0, (171, 184, 195))],  # Carbon's default
}


def colour_at(stops, t):
    for (a, ca), (b, cb) in zip(stops, stops[1:]):
        if t <= b:
            f = 0.0 if b == a else (t - a) / (b - a)
            return tuple(int(ca[i] + (cb[i] - ca[i]) * f) for i in range(3))
    return stops[-1][1]


def gradient(stops, width, height):
    # Draw a tiny gradient and upscale it: smooth, and fast (no per-pixel loop
    # over millions of pixels).
    sw = 64
    sh = max(2, round(sw * height / width))
    small = Image.new("RGB", (sw, sh))
    px = small.load()
    for y in range(sh):
        for x in range(sw):
            px[x, y] = colour_at(stops, (x / (sw - 1) + y / (sh - 1)) / 2)
    return small.resize((width, height), Image.BICUBIC)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("window")
    p.add_argument("output")
    p.add_argument("--gradient", default="sunset", choices=sorted(GRADIENTS))
    p.add_argument("--width", type=int, default=1800, help="final image width in px")
    args = p.parse_args()

    win = Image.open(args.window).convert("RGBA")
    pad_x = round(args.width / 12)
    pad_y = round(pad_x * 0.8)
    win_w = args.width - 2 * pad_x
    win = win.resize((win_w, round(win.height * win_w / win.width)), Image.LANCZOS)
    w, h = args.width, win.height + 2 * pad_y

    canvas = gradient(GRADIENTS[args.gradient], w, h).convert("RGBA")
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    alpha = win.split()[3].point(lambda a: int(a * 0.55))
    shadow.paste((0, 0, 0, 255), (pad_x, pad_y + round(pad_y / 5)), alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(round(pad_x / 4)))
    canvas = Image.alpha_composite(canvas, shadow)
    canvas.alpha_composite(win, (pad_x, pad_y))
    canvas.convert("RGB").save(args.output, optimize=True)
    print(f"{args.output} {w}x{h}")


if __name__ == "__main__":
    main()
