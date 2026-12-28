"""Worn blue-gray cotton and a smoke-stained domestic apron. Tile size ~34 cm."""

from surfaces import pbr
from base import T
import numpy as np
from scipy.ndimage import gaussian_filter


def cotton():
    n = 2048
    y, x = np.mgrid[:n, :n].astype("f")
    rng = np.random.default_rng(284)

    def wash(n, s=1):
        q = gaussian_filter(rng.standard_normal(x.shape, dtype="f"), (n, n * s), mode="wrap")
        return q / np.std(q)

    grain = wash(0.51)
    streaks = wash(1.3, 8)
    cloud = wash(21)
    soil = wash(57)
    weave = np.cos(2.51 * x + 0.62 * np.sin(y * 0.13)) * np.cos(2.07 * y + 0.41 * np.sin(x * 0.123))
    # Sprigs are overdyed to keep the garment almost plain at gameplay distance.
    motif = np.zeros_like(x)
    r = 2048 / 13
    for k in range(13):
        for j in range(13):
            cx = (j + 0.25 + 0.38 * (k % 2)) * r + rng.uniform(-13, 13)
            cy = (k + 0.5) * r + rng.uniform(-17, 17)
            a = rng.uniform(0, 6.28)
            w = rng.uniform(9, 15)
            reg = np.s_[int(cy) - 31 : int(cy) + 32, int(cx) - 31 : int(cx) + 32]
            X = x[reg] - cx
            Y = y[reg] - cy
            for t in a + np.arange(5) * np.pi * 0.4:
                dx = X * np.cos(t) + Y * np.sin(t)
                dy = X * np.sin(t) - Y * np.cos(t)
                motif[reg] += np.exp(-(((dx - w * 0.86) / 6) ** 2) - (dy / 3.7) ** 2) * rng.uniform(0.55, 1)
            motif[reg] += np.exp(-(X**2 + Y**2) / 19)
    height = 0.09 * weave + 0.051 * grain + 0.037 * streaks + 0.02 * cloud
    grey = weave * 3.6 + grain * 3.6 + 1.84 * streaks + 3.84 * cloud + soil * 2.8
    col = np.array([43, 56, 68]) + (grey + 21 * motif)[:, :, None]
    pbr("work_indigo", col, height, 0.8 + grain * 0.037 + soil * 0.023)
    grease = np.clip((soil + cloud * 0.39 + grain * 0.061 - 1.31) * 0.55, 0, 0.82)
    scuff = wash(2.5, 0.29)
    dust = np.clip((wash(3.1) + grain * 0.12 - 2.3) * 0.63, 0, 0.64) + 0.3 * np.clip(
        (wash(12) - 1.50) * 1.9, 0, 0.74
    )
    col = (
        np.array([111, 96, 79])
        + (grey + 1.24 * scuff)[:, :, None]
        - np.array([35, 37, 34]) * grease[:, :, None]
        + np.array([21, 22, 20]) * dust[:, :, None]
    )
    # Discoloured warp and fine checked yarn.
    lines = np.maximum(0, np.sin(x * np.pi / 16) - 0.62) - np.maximum(0, np.cos(y * np.pi / 16) - 0.41)
    col += np.array([8, 7, 6]) * lines[:, :, None]
    pbr("work_apron", col, height + 0.025 * scuff + 0.025 * lines, 0.83 - 0.12 * grease + grain * 0.033)


if __name__ == "__main__":
    cotton()
