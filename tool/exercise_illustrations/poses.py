"""Builds the guides to take progress photos.

Every pose has a figure to look at, in assets/poses. Front and side also have an
outline to stand in, which the app draws over the camera; from behind it is the
same one as from the front.

    .venv/bin/python tool/exercise_illustrations/poses.py
"""

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

from build import CACHE, HERE, NEUTRAL, load, tone

ROOT = HERE.parents[1]
FIGURES = ROOT / "assets/poses"
OUTLINES = ROOT / "lib/features/photos/presentation/pose_outlines.dart"
# The shape of a camera picture, so that the outline fits on it.
WIDTH, HEIGHT = 540, 960
FILL = 0.8  # Of the height, from head to feet.
SCALE = 2  # Outlines are worked out, and saved, at this size.
POINTS = 160

# The skin is lighter than `skin`. The dark shorts do not stand out from the
# background: this is where they are. Outlines have `hips` instead of them.
POSES = {
    "front": {
        "source": "jumping-jacks",
        "skin": 60,
        "shorts": [(318, 456), (443, 456), (461, 616), (387, 612), (301, 616)],
        "hips": [
            (322, 440), (444, 440), (452, 520), (449, 600), (446, 640), (398, 640), (392, 612),
            (384, 590), (375, 612), (369, 640), (318, 640), (315, 600), (313, 520),
        ],
    },
    "side": {
        "source": "wall-tibialis-raise",
        "skin": 52,
        # The wall behind the back.
        "hide": [
            (0, 0), (420, 0), (420, 48), (290, 48), (262, 50), (246, 62), (234, 78), (228, 100), (230, 130),
            (240, 155), (238, 170), (222, 190), (211, 215), (208, 240), (209, 265), (214, 300),
            (214, 340), (224, 380), (228, 410), (220, 440), (219, 500), (226, 560), (232, 592),
            (243, 600), (246, 650), (242, 680), (236, 700), (232, 735), (236, 765), (246, 800),
            (254, 850), (250, 880), (250, 915), (0, 915),
        ],
        "shorts": [(240, 408), (344, 412), (354, 591), (235, 591), (225, 480), (232, 430)],
        "hips": [
            (238, 395), (341, 395), (346, 440), (344, 520), (342, 600), (336, 640), (256, 650),
            (243, 600), (228, 520), (226, 470), (232, 430),
        ],
    },
    "back": {
        "source": "shoulder-blade-squeezes",
        "skin": 60,
        "shorts": [(351, 402), (484, 402), (497, 440), (511, 596), (400, 606), (322, 594), (336, 460)],
    },
}


def inside(polygon, shape):
    area = Image.new("L", shape[::-1])
    ImageDraw.Draw(area).polygon(polygon, fill=255)
    return np.asarray(area) > 0


def largest(mask):
    labels, count = ndimage.label(mask)
    return labels == 1 + np.argmax(ndimage.sum(mask, labels, range(1, count + 1)))


def silhouette(light, pose, middle):
    body = (light > pose["skin"]) | inside(pose[middle], light.shape)
    if "hide" in pose:
        body &= ~inside(pose["hide"], light.shape)
    return ndimage.binary_fill_holes(largest(body))


def framed(picture, figure):
    """Centers the figure in the shape of a camera picture."""
    ys, xs = np.nonzero(figure)
    scale = HEIGHT * FILL / np.ptp(ys)
    size = (round(picture.width * scale), round(picture.height * scale))
    left = WIDTH / 2 - (xs.min() + xs.max()) / 2 * scale
    top = HEIGHT / 2 - (ys.min() + ys.max()) / 2 * scale
    result = Image.new(picture.mode, (WIDTH, HEIGHT))
    result.paste(picture.resize(size, Image.LANCZOS), (round(left), round(top)))
    return result


def draw_figure(name, pose):
    light = load(pose["source"], "start")
    figure = silhouette(light, pose, "shorts")
    alone = np.asarray(framed(Image.fromarray(light.astype("uint8")), figure)).astype(float)
    edge = Image.fromarray((figure * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1))
    shape = np.asarray(framed(edge, figure)).astype(float) / 255
    # A flat background, like the darkest tone of the exercises.
    color = tone(NEUTRAL, 10 + (alone - 10) * shape)
    picture = Image.fromarray(color.round().clip(0, 255).astype("uint8"))
    picture.save(FIGURES / f"{name}.webp", quality=86, method=6)


def disk(radius):
    y, x = np.mgrid[-radius : radius + 1, -radius : radius + 1]
    return x * x + y * y <= radius * radius


def trace(mask):
    """The points around the shape, one by one (Moore neighborhood)."""
    around = [(0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1), (1, 0), (1, -1)]
    ys, xs = np.nonzero(mask)
    start = point = (ys[0], xs[0])
    direction, points = 0, []
    while point != start or len(points) < 2:
        points.append(point)
        for turn in range(8):
            towards = (direction + turn) % 8
            following = point[0] + around[towards][0], point[1] + around[towards][1]
            if mask[following]:
                point, direction = following, (towards + 5) % 8
                break
    return np.array(points, float)[:, ::-1]


def outline(name, pose):
    """A smooth line: something to fit in, not somebody else's body."""
    light = load(pose["source"], "start")
    figure = silhouette(light, pose, "hips")
    ys, xs = np.nonzero(figure)
    scale = HEIGHT * FILL / np.ptp(ys) * SCALE
    symmetric = name == "front"
    center = xs[ys < ys.min() + 40].mean() if symmetric else (xs.min() + xs.max()) / 2
    yy, xx = np.mgrid[0 : HEIGHT * SCALE, 0 : WIDTH * SCALE] + 0.5
    rows = (yy - HEIGHT * SCALE / 2) / scale + (ys.min() + ys.max()) / 2
    columns = (xx - WIDTH * SCALE / 2) / scale
    soft = ndimage.gaussian_filter(figure.astype(float), 1.2)
    large = ndimage.map_coordinates(soft, [rows, columns + center], order=1)
    if symmetric:
        large = (large + large[:, ::-1]) / 2
    # Neither the ears nor each finger.
    body = largest(ndimage.binary_opening(ndimage.binary_closing(large > 0.5, disk(9)), disk(17)))
    points = trace(body)
    closed = np.vstack([points, points[:1]])
    length = np.r_[0, np.cumsum(np.hypot(*np.diff(closed, axis=0).T))]
    at = np.linspace(0, length[-1], 2400, endpoint=False)
    even = np.stack([np.interp(at, length, closed[:, axis]) for axis in (0, 1)], 1)
    smooth = ndimage.gaussian_filter1d(even, 18 * len(even) / length[-1], axis=0, mode="wrap")
    return smooth[:: len(even) // POINTS].round().astype(int)


def main():
    FIGURES.mkdir(parents=True, exist_ok=True)
    CACHE.mkdir(exist_ok=True)
    lines = [
        "// Generated by tool/exercise_illustrations/poses.py. Do not edit.",
        "// dart format off",
        "",
        "/// The size that the outlines are measured in.",
        f"const outlineWidth = {WIDTH * SCALE}.0;",
        f"const outlineHeight = {HEIGHT * SCALE}.0;",
    ]
    for name, pose in POSES.items():
        draw_figure(name, pose)
        if "hips" in pose:
            numbers = ", ".join(str(value) for value in outline(name, pose).flatten())
            lines += ["", "/// The x and y of each point.", f"const {name}Outline = [{numbers}];"]
    OUTLINES.parent.mkdir(parents=True, exist_ok=True)
    OUTLINES.write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    main()
