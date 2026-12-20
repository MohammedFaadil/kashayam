"""Builds app/assets/art/jute_pouch.webp: a pouch shaped from a real photograph of hessian (jute) weave.

Weave photo: "Hessian 230" by Rico Cilliers (Poly Haven), CC0, from Wikimedia Commons.
Run: python make_jute_pouch.py <path to the downloaded weave photo>
The folds, light, twine, frayed edges and powder are generated here. Layout is on a 200 x 244 design grid.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 4  # design units to pixels
SS = 2  # extra supersampling for smooth edges
W, H = 200 * S * SS, 244 * S * SS
K = S * SS
rng = np.random.default_rng(7)


def cubic(p0, p1, p2, p3, n=60):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2, p3 = map(np.array, (p0, p1, p2, p3))
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3


def quad(p0, p1, p2, n=40):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2 = map(np.array, (p0, p1, p2))
    return (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t ** 2 * p2


def mask_of(points, blur=0.0):
    m = Image.new('L', (W, H), 0)
    ImageDraw.Draw(m).polygon([(x * K, y * K) for x, y in points], fill=255)
    return m.filter(ImageFilter.GaussianBlur(blur * K)) if blur else m


body = np.vstack([
    cubic((74, 74), (56, 92), (22, 118), (23, 170)),
    cubic((23, 170), (22, 214), (42, 230), (72, 231)),
    cubic((72, 231), (92, 234), (120, 229), (140, 231)),
    cubic((140, 231), (170, 229), (182, 208), (178, 166)),
    cubic((178, 166), (176, 118), (146, 94), (126, 74)),
])
# the gathered, uneven mouth above the tie
mouth = np.vstack([
    cubic((74, 76), (70, 66), (60, 56), (55, 45)),
    quad((55, 45), (66, 52), (74, 42)),
    quad((74, 42), (84, 54), (94, 40)),
    quad((94, 40), (103, 53), (115, 41)),
    quad((115, 41), (125, 52), (136, 42)),
    quad((136, 42), (140, 49), (147, 46)),
    cubic((147, 46), (140, 58), (130, 68), (126, 76)),
])

yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
dx, dy = xx / K, yy / K


def weave_layer(source):
    """The weave wrapped round a rounded bag: threads crowd towards the sides and sag a little."""
    tile = source.astype(np.float32)
    th, tw = tile.shape[:2]
    # half the cloth's real width on every row, so the weave never smears at the sides
    shape = np.asarray(mask_of(body), np.uint16) + np.asarray(mask_of(mouth), np.uint16) > 0
    reach = np.where(shape, np.abs(dx - 100), 0).max(axis=1)
    reach = np.convolve(np.pad(np.maximum(reach, 20), 40, mode='edge'), np.ones(81) / 81, mode='valid')
    half = (reach + 5)[:, None]
    u = np.clip((dx - 100) / half, -.97, .97)
    around = np.arcsin(u) * half  # design units measured along the cloth
    sag = 5.5 * (1 - u ** 2) * np.clip((dy - 78) / 150, 0, 1)
    wobble = 1.1 * np.sin(dx * .11 + dy * .05) + .7 * np.sin(dy * .17)
    sx = ((around + 130 + wobble) * 4.3).astype(int) % tw
    sy = ((dy - sag + wobble * .6) * 4.3).astype(int) % th
    return tile[sy, sx], u


def lighting(mask, u, is_mouth):
    soft = np.asarray(mask.filter(ImageFilter.GaussianBlur(9 * K)), np.float32) / 255
    height = soft * 20
    # gathers fanning out from the tie
    angle = np.arctan2(dx - 100, np.maximum(dy - 62, 4))
    reach = np.clip(1 - (dy - 76) / 92, 0, 1)
    folds = np.sin(angle * 17 + np.sin(angle * 5) * 1.6) * 2.3 * reach
    if is_mouth:
        # soft pleats that open out above the tie
        folds = np.sin((dx - 100) / (24 + np.clip(82 - dy, 0, 60) * .75) * 7.5 + .9) * 1.5
    # a few slack creases low on the bag
    creases = 1.5 * np.exp(-((dy - (196 + 7 * np.sin(dx * .05))) / 5.0) ** 2) - 1.1 * np.exp(-((dy - (207 + 6 * np.sin(dx * .06 + 1))) / 3.5) ** 2)
    height = height + folds + creases + np.sqrt(np.clip(1 - u ** 2, 0, 1)) * 15
    gy, gx = np.gradient(height, 1 / K)
    n = np.dstack([-gx, -gy, np.ones_like(gx) * 1.25])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    light = np.array([-.55, -.5, .67])
    light /= np.linalg.norm(light)
    lit = np.clip(n @ light, 0, 1)
    shade = .5 + .72 * lit
    shade *= .80 + .20 * np.clip(soft * 1.25, 0, 1)  # darker rim
    shade *= 1 - .34 * np.exp(-((dy - 82) / 7.0) ** 2)  # shadow under the twine
    shade *= 1 - .26 * np.clip((dy - 208) / 24, 0, 1)  # base
    return shade


def paint_cloth(canvas, shape, weave, shade_extra=1.0, is_mouth=False):
    mask = mask_of(shape)
    tex, u = weave
    shade = lighting(mask, u, is_mouth) * shade_extra
    # warm natural jute: lift and warm the photographed weave while keeping its thread contrast
    mean = tex.reshape(-1, 3).mean(axis=0)
    cloth = (tex - mean) * 1.35 + np.array([184, 143, 92], np.float32)
    blotch = np.asarray(Image.fromarray((rng.random((31, 26)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32) / 255
    cloth *= (.93 + .14 * blotch)[..., None]
    rgb = np.clip(cloth * shade[..., None], 0, 255).astype(np.uint8)
    layer = Image.fromarray(rgb, 'RGB').convert('RGBA')
    layer.putalpha(mask)
    canvas.alpha_composite(layer)


def fibres(canvas, shape, count, length, colours, outward=True):
    """Loose threads along the edges, which is what makes cloth read as jute."""
    d = ImageDraw.Draw(canvas)
    centre = shape.mean(axis=0)
    for _ in range(count):
        p = shape[rng.integers(len(shape))] + rng.normal(0, .5, 2)
        away = p - centre
        away /= np.linalg.norm(away) + 1e-6
        direction = (away if outward else rng.normal(0, 1, 2)) + rng.normal(0, .7, 2)
        direction /= np.linalg.norm(direction) + 1e-6
        end = p + direction * rng.uniform(.8, length)
        bend = (p + end) / 2 + rng.normal(0, .9, 2)
        pts = [(x * K, y * K) for x, y in quad(p, bend, end, 10)]
        d.line(pts, fill=colours[rng.integers(len(colours))], width=int(max(1, K * rng.uniform(.18, .34))), joint='curve')


def twine(canvas, path, width, base=(205, 170, 112)):
    """A two-strand twisted jute cord: shadow, body, then slanted strands with highlights."""
    shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).line([(x * K, (y + width * .55) * K) for x, y in path], fill=(60, 36, 8, 120), width=int(width * K * 1.05), joint='curve')
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(1.5 * K)))
    d = ImageDraw.Draw(canvas)

    def dot(p, r, fill):
        d.ellipse([(p[0] - r) * K, (p[1] - r) * K, (p[0] + r) * K, (p[1] + r) * K], fill=fill)

    steps = np.cumsum(np.r_[0, np.linalg.norm(np.diff(path, axis=0), axis=1)])
    fine = np.arange(0, steps[-1], .25)
    xs, ys = np.interp(fine, steps, path[:, 0]), np.interp(fine, steps, path[:, 1])
    for x, y in zip(xs, ys):
        dot((x, y), width / 2, (int(base[0] * .66), int(base[1] * .62), int(base[2] * .56), 255))
    for x, y in zip(xs, ys):
        dot((x - .12, y - .3), width * .36, base + (255,))
    pitch = width * .95
    for s in np.arange(pitch / 2, steps[-1], pitch):
        p = np.array([np.interp(s, steps, path[:, 0]), np.interp(s, steps, path[:, 1])])
        q = np.array([np.interp(min(s + .6, steps[-1]), steps, path[:, 0]), np.interp(min(s + .6, steps[-1]), steps, path[:, 1])])
        t = (q - p) / (np.linalg.norm(q - p) + 1e-6)
        n = np.array([-t[1], t[0]])
        a, b = p - n * width * .44 - t * width * .35, p + n * width * .44 + t * width * .35
        d.line([(a[0] * K, a[1] * K), (b[0] * K, b[1] * K)], fill=(112, 78, 40, 215), width=int(K * .75))
        d.line([((a[0] - .8) * K, (a[1] - .35) * K), ((b[0] - .8) * K, (b[1] - .35) * K)], fill=(242, 218, 168, 200), width=int(K * .7))
    fibres(canvas, np.c_[xs, ys], int(steps[-1] * .5), width * .7, [(226, 197, 142, 170), (150, 112, 66, 150)], outward=False)


def powder(canvas, cx, cy, rx, h):
    """A little heap of green herbal powder with grain and a soft shadow."""
    top = np.vstack([cubic((cx - rx, cy), (cx - rx * .55, cy - h * .2), (cx - rx * .3, cy - h), (cx - rx * .02, cy - h)),
                     cubic((cx - rx * .02, cy - h), (cx + rx * .32, cy - h), (cx + rx * .55, cy - h * .25), (cx + rx, cy)),
                     quad((cx + rx, cy), (cx, cy + h * .34), (cx - rx, cy))])
    sh = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse([(cx - rx * 1.12) * K, (cy - h * .16) * K, (cx + rx * 1.18) * K, (cy + h * .42) * K], fill=(58, 38, 10, 110))
    canvas.alpha_composite(sh.filter(ImageFilter.GaussianBlur(2.4 * K)))
    mask = mask_of(top, .35)
    ramp = np.clip(.62 + .55 * (1 - ((dx - (cx - rx * .32)) / (rx * 1.5)) ** 2 - ((dy - (cy - h * .8)) / (h * 1.7)) ** 2), .45, 1.22)
    coarse = np.asarray(Image.fromarray((rng.random((H // 6, W // 6)) * 255).astype(np.uint8)).resize((W, H), Image.BICUBIC), np.float32) / 255
    grain = .72 + .56 * coarse
    rgb = np.clip(np.array([128, 146, 66], np.float32)[None, None, :] * (ramp * grain)[..., None], 0, 255).astype(np.uint8)
    layer = Image.fromarray(rgb, 'RGB').convert('RGBA')
    layer.putalpha(mask)
    canvas.alpha_composite(layer)
    d = ImageDraw.Draw(canvas)
    for _ in range(150):  # spilled grains round the foot of the heap
        x = cx + rng.normal(0, rx * .62)
        y = cy + abs(rng.normal(0, h * .13))
        r = rng.uniform(.28, .85)
        tone = [(120, 138, 60), (150, 164, 82), (92, 108, 46)][rng.integers(3)]
        d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=tone + (235,))


def main(source_path):
    weave = np.asarray(Image.open(source_path).convert('RGB'))
    layer = weave_layer(weave)
    canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))

    ground = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(ground).ellipse([26 * K, 220 * K, 178 * K, 240 * K], fill=(72, 48, 14, 105))
    canvas.alpha_composite(ground.filter(ImageFilter.GaussianBlur(5 * K)))

    paint_cloth(canvas, mouth, layer, .9, is_mouth=True)
    fibres(canvas, mouth, 330, 5.2, [(197, 162, 108, 230), (158, 120, 74, 220), (226, 200, 150, 210)])
    paint_cloth(canvas, body, layer)
    fibres(canvas, body, 520, 2.6, [(188, 150, 98, 200), (146, 108, 66, 190), (214, 186, 138, 180)])
    fibres(canvas, body * .92 + np.array([8, 12]), 90, 3.4, [(232, 208, 160, 120), (120, 86, 46, 110)], outward=False)

    # running stitch along the base
    d = ImageDraw.Draw(canvas)
    for i in range(19):
        x = 45 + i * 6.1
        y = 217 + np.sin(i / 18 * np.pi) * 7
        d.line([(x * K, (y + .9) * K), ((x + 3.4) * K, (y + 1.7) * K)], fill=(60, 36, 10, 150), width=int(K * 1.5))
        d.line([(x * K, y * K), ((x + 3.4) * K, (y + .8) * K)], fill=(112, 76, 38, 255), width=int(K * 1.5))

    # two turns of twine, a bow and two loose ends
    twine(canvas, quad((70.5, 76), (100, 87), (130, 75.5), 80), 4.6)
    twine(canvas, quad((70, 82.5), (100, 93), (130.5, 81.5), 80), 4.0)
    knot = np.array((113, 85.0))
    twine(canvas, cubic(knot, (134, 66), (153, 92), (116, 88), 90), 3.4)
    twine(canvas, cubic(knot, (130, 104), (150, 106), (115, 89), 90), 3.4)
    twine(canvas, cubic(knot, (118, 100), (103, 106), (105, 122), 70), 3.2)
    twine(canvas, cubic(knot, (122, 99), (134, 106), (131, 121), 70), 3.2)
    for end in ((105, 122), (131, 121)):
        fibres(canvas, np.array([end, end]), 26, 5, [(222, 192, 136, 235), (162, 124, 76, 220)], outward=False)
    d = ImageDraw.Draw(canvas)
    d.ellipse([(knot[0] - 4.6) * K, (knot[1] - 3.8) * K, (knot[0] + 4.6) * K, (knot[1] + 4.4) * K], fill=(190, 152, 96, 255))
    d.arc([(knot[0] - 3.4) * K, (knot[1] - 2.8) * K, (knot[0] + 3.4) * K, (knot[1] + 3.4) * K], 200, 40, fill=(240, 216, 166, 255), width=int(K * 1.1))

    powder(canvas, 160, 229, 33, 21)

    out = canvas.resize((200 * S, 244 * S), Image.LANCZOS)
    target = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'app', 'assets', 'art')
    os.makedirs(target, exist_ok=True)
    out.save(os.path.join(target, 'jute_pouch.webp'), 'WEBP', quality=92, method=6)
    print('saved', out.size, os.path.getsize(os.path.join(target, 'jute_pouch.webp')) // 1024, 'KB')


if __name__ == '__main__':
    main(sys.argv[1])
