"""Seamlessly tiled cotton print, washed indigo twill and quilted canvas."""

import numpy as np, random
from scipy.ndimage import gaussian_filter
from math import sin, cos, pi, tau
from PIL import Image, ImageDraw
from surfaces import pbr


def field():
    rng = np.random.default_rng(91)
    n = 2048
    Y, X = np.mgrid[:n, :n].astype("f")
    noise = rng.standard_normal((n, n), dtype="f")
    cloud = gaussian_filter(noise, 19, mode="wrap") * 65
    grain = gaussian_filter(noise, (0.55, 16), mode="wrap") * 9
    fibers = np.sin(tau * X / 3.25 + 0.55 * np.sin(Y * 0.09)) * np.sin(
        tau * Y / 3.4 + 0.65 * np.sin(X * 0.026)
    )
    rr = random.Random(93)
    mom = Image.new("RGB", (n, n), (22, 39, 57))
    draw = ImageDraw.Draw(mom)

    def drawlet(x0, y0, a, r, w, col):
        points = [
            (r * cos(t) * (1 - 0.12 * sin(t)), w * sin(t) * (0.9 + 0.31 * cos(t)))
            for t in np.arange(13) * tau / 13
        ]
        draw.polygon(
            [(x0 + x * cos(a) - y * sin(a), y0 + y * cos(a) + x * sin(a)) for x, y in points], fill=col
        )

    def spray(x, y, angle, S, base, peak):
        # two fine branching stems before the flowers, with a pair of leaves at the fork
        def at(u, v):
            return (x + S * (u * cos(angle) - v * sin(angle)), y + S * (u * sin(angle) + v * cos(angle)))

        def leaf(u, v, ang, k):
            c = (63, 95, 87)
            drawlet(*at(u, v), ang + angle, k * S, 6 * S, c)
            drawlet(*at(u, v), ang + angle, k * S * 0.81, 1.2 * S, (115, 133, 114))

        draw.line(
            [at(-66, 36), at(-27, 24), at(0, 0), at(29, -23), at(58, -30)], fill=(79, 114, 107), width=3
        )
        draw.line([at(-27, 24), at(-30, 3), at(-24, -13)], fill=(73, 99, 94), width=2)
        draw.line([at(22, -17), at(47, -2), at(63, -6)], fill=(98, 117, 117), width=2)
        for t in [
            (-55, 20, 0.53, 19),
            (-37, 37, -1.13, 16),
            (42, -37, 0.8, 16),
            (-32, -7, -1.7, 14),
            (47, 4, 0.24, 12),
        ]:
            leaf(*t)

        def blossom(u, v, size, p):
            for i in range(6):
                a = angle + p + i * tau / 6
                rr = size * 11
                xx, yy = at(u, v)
                dx = S * rr * cos(a)
                dy = S * rr * sin(a)
                drawlet(xx + dx, yy + dy, a, 10 * size * S, 6 * size * S, base)
                drawlet(xx + dx * 1.36, yy + dy * 1.36, a, 4 * size * S, 4 * size * S, peak)
            drawlet(*at(u, v), p, S * size * 4, S * size * 4, (193, 143, 84))

        blossom(0, -9, 1.56, 1)
        blossom(24, 11, 1.07, 0.2)
        blossom(-25, -21, 0.62, 0.83)
        blossom(60, -30, 0.61, 1.22)

    for row in range(11):
        for col in range(10):
            seed = rr.choice(
                [
                    ((142, 125, 120), (206, 166, 140)),
                    ((122, 142, 148), (169, 178, 176)),
                    ((127, 141, 154), (192, 192, 178)),
                    ((78, 117, 143), (153, 168, 169)),
                ]
            )
            a = rr.random() * tau
            S = rr.uniform(0.86, 1.34)
            x = (col + 0.5 * (row % 2)) * n / 10 + rr.uniform(-34, 30)
            y = row * n / 11 + rr.uniform(-26, 34)
            for i in [-n, 0, n]:
                for j in [-n, 0, n]:
                    if -130 < x + i < n + 130 and -130 < y + j < n + 130:
                        spray(x + i, y + j, a, S, *seed)
            for i in range(4):
                X0 = x + rr.uniform(-70, 70)
                Y0 = y + rr.uniform(-80, 80)
                drawlet(X0 % n, Y0 % n, a, rr.uniform(3, 7), 3, (119, 133, 138))
    dye = gaussian_filter(np.array(mom, dtype="f"), (0.83, 0.83, 0), mode="wrap")
    grain2 = noise * 3.1 + grain * 2.3 + cloud * 2.3 + 5 * fibers
    for name, pattern, base in [
        ("calico", dye, 0.785),
        ("charcoal", (31, 31, 34), 0.81),
        ("woven_edge", (35, 46, 61), 0.74),
        ("black_canvas", (21, 20, 20), 0.785),
    ]:
        rgb = grain2[:, :, None] + pattern
        he = 0.075 * fibers + 0.034 * noise + 0.037 * grain + 0.008 * cloud
        ro = base + 0.036 * cloud + 0.039 * grain + 0.021 * noise
        if name == "charcoal":
            he += 0.036 * np.cos((X - Y) * 0.81)
            rgb += 3.5 * np.cos((X - Y) * 0.81)[:, :, None]
        pbr(name, rgb, he, ro)


if __name__ == "__main__":
    field()
