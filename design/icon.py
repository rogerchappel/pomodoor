#!/usr/bin/env python3
"""Draws the app icon and the matching menu bar icon. Needs cairocffi and Pillow."""
import math, os
import cairocffi as cairo
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

def rgb(h, a=1):
    return tuple(int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)) + (a,)

def tomato(c, x, y, w, h):
    """Wide, slightly lobed body. x, y is the centre."""
    a, b = w / 2, h / 2
    c.move_to(x, y - b * .80)
    c.curve_to(x + a * .30, y - b * 1.08, x + a * .98, y - b * .92, x + a, y - b * .06)
    c.curve_to(x + a * 1.01, y + b * .66, x + a * .52, y + b, x, y + b * .97)
    c.curve_to(x - a * .52, y + b, x - a * 1.01, y + b * .66, x - a, y - b * .06)
    c.curve_to(x - a * .98, y - b * .92, x - a * .30, y - b * 1.08, x, y - b * .80)
    c.close_path()

def leaves(c, x, y, r):
    """Five pointed leaves and a stalk."""
    for deg, n in ((-172, 1.0), (-8, 1.0), (152, .78), (28, .78), (90, .62)):
        a = math.radians(deg); tx, ty = x + math.cos(a) * r * n, y + math.sin(a) * r * n * .72
        px, py = -math.sin(a) * r * .24, math.cos(a) * r * .24
        mx, my = (x + tx) / 2, (y + ty) / 2
        c.move_to(x - px * .4, y - py * .4); c.curve_to(mx + px, my + py, mx + px * .6, my + py * .6, tx, ty)
        c.curve_to(mx - px * .6, my - py * .6, mx - px, my - py, x + px * .4, y + py * .4); c.close_path()
    c.move_to(x - r * .10, y + r * .06); c.curve_to(x - r * .10, y - r * .25, x - r * .02, y - r * .42, x + r * .16, y - r * .56)
    c.line_to(x + r * .32, y - r * .42); c.curve_to(x + r * .16, y - r * .30, x + r * .12, y - r * .15, x + r * .12, y + r * .06); c.close_path()

def arch(c, x, base, w, h):
    r = w / 2
    c.move_to(x - r, base); c.line_to(x - r, base - h + r); c.arc(x, base - h + r, r, math.pi, 0); c.line_to(x + r, base); c.close_path()

def app_icon(n=1024):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n); c = cairo.Context(s); c.scale(n / 1024, n / 1024)
    def plate():
        r = 186; c.new_path()
        for x, y, a in ((924 - r, 100 + r, -90), (924 - r, 924 - r, 0), (100 + r, 924 - r, 90), (100 + r, 100 + r, 180)):
            c.arc(x, y, r, math.radians(a), math.radians(a + 90))
        c.close_path()
    g = cairo.LinearGradient(0, 100, 0, 924); g.add_color_stop_rgba(0, *rgb("FFF4DF")); g.add_color_stop_rgba(1, *rgb("FFD49A"))
    plate(); c.set_source(g); c.fill()
    plate(); c.clip()
    c.save(); c.translate(512, 822); c.scale(1, .13); g = cairo.RadialGradient(0, 0, 40, 0, 0, 330)          # ground shadow
    g.add_color_stop_rgba(0, *rgb("8A3A10", .45)); g.add_color_stop_rgba(1, *rgb("8A3A10", 0)); c.arc(0, 0, 330, 0, 7); c.set_source(g); c.fill(); c.restore()
    tomato(c, 512, 562, 640, 548)
    g = cairo.RadialGradient(400, 400, 40, 512, 560, 400)
    for t, h in ((0, "FF7A5C"), (.45, "EF3E2E"), (1, "B81A1C")): g.add_color_stop_rgba(t, *rgb(h))
    c.set_source(g); c.fill()
    c.save(); c.translate(322, 470); c.rotate(-.55); c.scale(1, 2.1); c.arc(0, 0, 30, 0, 7); c.set_source_rgba(1, 1, 1, .42); c.fill(); c.restore()
    arch(c, 530, 800, 236, 372); c.set_source_rgba(*rgb("7A0F12")); c.fill()                                  # frame
    arch(c, 530, 800, 196, 350); g = cairo.LinearGradient(0, 450, 0, 800)                                     # lit room
    g.add_color_stop_rgba(0, *rgb("FFF6C8")); g.add_color_stop_rgba(1, *rgb("FFC83D")); c.set_source(g); c.fill()
    c.save(); arch(c, 530, 800, 196, 350); c.clip()                                                           # door, half open
    c.move_to(432, 440); c.line_to(546, 478); c.line_to(546, 836); c.line_to(432, 802); c.close_path()
    g = cairo.LinearGradient(432, 0, 546, 0); g.add_color_stop_rgba(0, *rgb("1F7A4A")); g.add_color_stop_rgba(1, *rgb("35A866")); c.set_source(g); c.fill()
    c.arc(524, 650, 13, 0, 7); c.set_source_rgba(*rgb("FFF0B8")); c.fill(); c.restore()
    leaves(c, 512, 338, 205)
    g = cairo.LinearGradient(0, 220, 0, 450); g.add_color_stop_rgba(0, *rgb("5CC46B")); g.add_color_stop_rgba(1, *rgb("1F7F43")); c.set_source(g); c.fill()
    c.arc(514, 338, 36, 0, 7); c.fill()      # where the leaves meet
    return s

def menu_icon(n):
    """One colour. The door is a hole, so it reads on any background."""
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, n, n); c = cairo.Context(s); c.scale(n / 36, n / 36)
    tomato(c, 18, 21.6, 33, 27.6); c.set_source_rgb(0, 0, 0); c.fill()
    def top():                               # two leaves and a stalk
        c.new_path()
        for side in (-1, 1):
            c.move_to(18, 7.6); c.curve_to(18 + side * 4, 5.2, 18 + side * 8, 5.6, 18 + side * 11, 8.4)
            c.curve_to(18 + side * 8, 11.6, 18 + side * 3, 11.8, 18, 9.8); c.close_path()
        c.move_to(16.6, 9); c.curve_to(16.6, 5, 17.6, 2.6, 20.2, .8); c.line_to(22.4, 2.6); c.curve_to(20.4, 4.2, 19.6, 6, 19.6, 9); c.close_path()
    c.set_operator(cairo.OPERATOR_CLEAR); c.set_line_width(3.4); c.set_line_join(cairo.LINE_JOIN_ROUND); top(); c.stroke()
    arch(c, 18, 31.6, 9.6, 15); c.fill()
    c.set_operator(cairo.OPERATOR_OVER); top(); c.fill(); c.arc(18, 8.6, 2.2, 0, 7); c.fill()
    c.arc(20.4, 25, 1.25, 0, 7); c.fill()    # doorknob
    return s

if __name__ == "__main__":
    app_icon().write_to_png("/tmp/app.png")
    big = Image.open("/tmp/app.png"); big.save(os.path.join(ROOT, "Resources", "AppIcon.icns"))
    big.resize((256, 256), Image.LANCZOS).save(os.path.join(ROOT, "docs", "icon.png"))
    menu_icon(72).write_to_png(os.path.join(ROOT, "Resources", "MenuIcon.png"))
