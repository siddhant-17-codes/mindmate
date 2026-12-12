"""Renders MindMate's full moon (assets/images/moon.png) from scratch.

The dark seas (maria), the bright young craters and Tycho's rays sit where
they really are on the Moon's near side, so it reads as our Moon and not a
cartoon. Everything else (highland texture, thousands of small craters) is
generated. No photo is used, so the app owns the image.

Run from the repository root:  python3 tools/moon/make_moon.py
Needs numpy, scipy and Pillow.
"""

import os

import numpy as np
from PIL import Image
from scipy import ndimage

SIZE = 1024  # final image, square
SS = 2  # render at 2x and scale down for smooth edges
N = SIZE * SS
rng = np.random.default_rng(3)

# --- geometry: orthographic near side ---
y, x = np.mgrid[0:N, 0:N].astype(np.float32)
u = (x - N / 2 + 0.5) / (N / 2 * 0.94)
v = -(y - N / 2 + 0.5) / (N / 2 * 0.94)
r2 = u * u + v * v
inside = r2 <= 1
z = np.sqrt(np.clip(1 - r2, 0, 1))
lat = np.degrees(np.arcsin(np.clip(v, -1, 1)))
lon = np.degrees(np.arctan2(u, z))


def fbm(scale, octaves, seed):
    """Fractal noise on the image plane, from smoothed random grids."""
    g = np.random.default_rng(seed)
    out = np.zeros((N, N), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        cells = int(scale * 2 ** o)
        grid = g.standard_normal((cells + 3, cells + 3)).astype(np.float32)
        up = ndimage.zoom(grid, N / cells, order=3)[:N, :N]
        out += amp * up
        total += amp
        amp *= 0.55
    return out / total


def ang_dist(lon0, lat0):
    """Great-circle distance in degrees from every pixel to (lon0, lat0)."""
    a, b = np.radians(lat), np.radians(lat0)
    d = np.sin(a) * np.sin(b) + np.cos(a) * np.cos(b) * np.cos(
        np.radians(lon - lon0))
    return np.degrees(np.arccos(np.clip(d, -1, 1)))


# --- maria: (lon, lat, radius deg, darkness) ---
MARIA = [
    (-16, 33, 16, 1.0),    # Imbrium
    (-27, 42, 10, 1.0),    # Imbrium north-west
    (-45, 25, 14, .95),    # Procellarum (north)
    (-58, 10, 15, .95),    # Procellarum (west)
    (-65, -5, 12, .9),     # Procellarum (south-west)
    (-45, 2, 11, .85),     # Procellarum (centre)
    (-35, 15, 9, .85),
    (-30, 6, 8, .85),      # Insularum
    (-21, -8, 7, .8),      # Cognitum
    (-16, -21, 9, .85),    # Nubium
    (-30, -15, 7, .8),
    (-39, -24, 5.5, .9),   # Humorum
    (-50, 42, 7, .85),     # Sinus Iridum / Roris
    (-60, 45, 9, .8),      # Sinus Roris
    (17, 28, 9, 1.0),      # Serenitatis
    (24, 18, 6, .9),       # Serenitatis-Tranquillitatis
    (31, 8, 10, 1.0),      # Tranquillitatis
    (24, 3, 6, .9),
    (59, 17, 7, 1.0),      # Crisium
    (52, -6, 8, .9),       # Fecunditatis
    (44, 0, 5, .85),
    (35, -15, 5, .9),      # Nectaris
    (4, 13, 4.5, .85),     # Vaporum
    (-2, 4, 3.5, .7),      # Sinus Medii
    (86, 2, 5, .8),        # Smythii
    (-5, 57, 7, .8), (12, 56, 7, .8), (30, 55, 5, .7), (-25, 55, 6, .7),
]

# Sea shapes: a soft field from the seas above, read through warped
# coordinates so coastlines wander like real ones, then cut at a soft
# threshold so nearby seas join up.
lat0, lon0 = lat.copy(), lon.copy()
lat = lat0 + 7.0 * fbm(5, 4, 31) + 1.4 * fbm(24, 3, 32)
lon = lon0 + 7.0 * fbm(5, 4, 33) + 1.4 * fbm(24, 3, 34)
field = np.zeros((N, N), np.float32)
darkness = np.zeros((N, N), np.float32)
for lo, la, rad, dark in MARIA:
    d = ang_dist(lo, la)
    f = np.exp(-(d / rad) ** 2 * 1.2)
    field = np.maximum(field, f)
    darkness = np.maximum(darkness, f * dark)
lat, lon = lat0, lon0
field = field + 0.06 * fbm(40, 3, 12)
mare = np.clip((field - 0.29) / 0.18, 0, 1) ** 1.15
mare = ndimage.gaussian_filter(mare, N / 1100)
inner = np.clip(darkness / (field.max() + 1e-6), 0.6, 1.0)  # darker cores

# --- albedo ---
highland = 0.86 + 0.09 * fbm(16, 6, 21) + 0.05 * fbm(70, 4, 22)
sea = (0.30 + 0.07 * fbm(9, 5, 23) + 0.03 * fbm(60, 4, 24)) / inner * 0.85
sea += 0.05 * np.clip(fbm(5, 3, 25), 0, 1)  # lighter patches like real seas
alb = highland * (1 - mare) + sea * mare

# Small craters: power-law sizes; bright rims and dark floors, mostly
# visible as texture on the highlands.
height = np.zeros((N, N), np.float32)
count = 4200
spots = np.zeros((N, N), np.float32)
for _ in range(count):
    rad_px = N * 0.0012 * (rng.pareto(1.9) + 1)
    rad_px = min(rad_px, N * 0.018)
    cx, cy = rng.uniform(0, N), rng.uniform(0, N)
    rr = int(rad_px * 2.2) + 2
    x0, x1 = int(max(0, cx - rr)), int(min(N, cx + rr))
    y0, y1 = int(max(0, cy - rr)), int(min(N, cy + rr))
    if x1 <= x0 or y1 <= y0:
        continue
    yy, xx = np.mgrid[y0:y1, x0:x1]
    d = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / rad_px
    bowl = -(1 - d ** 2) * (d < 1)
    rim = 0.45 * np.exp(-((d - 1.05) / 0.18) ** 2)
    height[y0:y1, x0:x1] += (bowl + rim) * rad_px / N * 60
    # Fresh craters are bright; old ones are just faint rings.
    fresh = rng.uniform(0, 1) ** 4
    halo = np.exp(-(d / 1.6) ** 2)
    spots[y0:y1, x0:x1] += halo * (0.06 + 0.25 * fresh) - 0.03 * (d < 0.8)
height = ndimage.gaussian_filter(height, 0.8)
spots = ndimage.gaussian_filter(spots, 1.0)
alb = alb + spots * (0.6 + 0.4 * (1 - mare))

# --- named bright craters and rays: (lon, lat, radius deg, brightness) ---
BRIGHT = [(-11, -43, 2.2, .30), (-20, 10, 2.0, .16), (-38, 8, 1.0, .12),
          (-47, 24, 1.0, .30), (-2, -16, 1.0, .12), (-60, -6, 1.2, .12),
          (61, -9, 1.4, .1), (37, -42, 1.2, .1)]
for lo, la, rad, b in BRIGHT:
    d = ang_dist(lo, la)
    alb += b * np.exp(-(d / rad) ** 2)
    alb += b * 0.5 * np.exp(-(d / (rad * 3)) ** 2)


def rays(lo, la, count, length, strength, seed):
    g = np.random.default_rng(seed)
    d = ang_dist(lo, la)
    # Bearing of every pixel as seen from the crater.
    a, b = np.radians(lat), np.radians(la)
    dl = np.radians(lon - lo)
    bearing = np.arctan2(np.sin(dl) * np.cos(a),
                         np.cos(b) * np.sin(a) - np.sin(b) * np.cos(a) *
                         np.cos(dl))
    out = np.zeros((N, N), np.float32)
    for _ in range(count):
        th = g.uniform(-np.pi, np.pi)
        width = g.uniform(0.03, 0.08)
        ln = length * g.uniform(0.4, 1.0)
        diff = np.angle(np.exp(1j * (bearing - th)))
        out += np.exp(-(diff / width) ** 2) * np.exp(-d / ln) * \
            g.uniform(0.5, 1.0)
    return out * strength * np.clip((d - 2) / 3, 0, 1)


alb += ndimage.gaussian_filter(rays(-11, -43, 30, 45, 0.09, 5), 2)   # Tycho
alb += ndimage.gaussian_filter(rays(-20, 10, 20, 14, 0.045, 6), 2)    # Copernicus
alb += ndimage.gaussian_filter(rays(-38, 8, 12, 8, 0.03, 7), 2)     # Kepler

# --- shading: near-full moon, light a little from the left ---
gy, gx = np.gradient(height)
nx, ny = -gx * 3, gy * 3  # height bumps tilt the surface normal
light = np.array([-0.35, 0.12, 0.93])
light /= np.linalg.norm(light)
mu0 = np.clip(u * light[0] + v * light[1] + z * light[2] +
              (nx * light[0] + ny * light[1]) * z, 0, 1)
mu = z
# Lommel-Seeliger blended with Lambert: the Moon's flat full-moon look.
ls = mu0 / (mu0 + mu + 1e-6) * 2
lam = mu0
shade = 0.72 * ls + 0.28 * lam
img = alb * shade
img = img / np.percentile(img[inside], 99.7)

# A faint warm-cool cast, like a real photo of the Moon.
rgb = np.stack([img * 1.0, img * 0.985, img * 0.955], -1)
rgb = np.clip(rgb, 0, 1) ** (1 / 1.12)

# Soft anti-aliased edge.
edge = np.clip((1 - np.sqrt(r2)) * N / 2 * 0.94 / 1.5, 0, 1)
alpha = edge
out = np.dstack([rgb, alpha[..., None]])
out = (out * 255).astype(np.uint8)
im = Image.fromarray(out).resize((SIZE, SIZE), Image.LANCZOS)
os.makedirs(os.path.join("assets", "images"), exist_ok=True)
im.save(os.path.join("assets", "images", "moon.png"))
print("assets/images/moon.png", os.path.getsize("assets/images/moon.png"))
