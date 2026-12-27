"""Builds the exercise illustrations in assets/exercises/illustrations.

Takes the white figures from Open Exercise Illustrations (CC0), gives them the
Gymora palette, crops every exercise the same way and paints the working muscle
in yellow. To add an exercise, add it to muscles.json with the areas to paint in
the coordinates of the 720 px result, and run the script again.

It also builds a close-up of each muscle group in assets/exercises/muscles from
groups.json: the square to cut from an exercise and, when it is not the muscle of
that exercise, what to paint instead. The movements to warm up, in
assets/exercises/warm_up, are in warm_up.json.

    python3 -m venv .venv && .venv/bin/pip install numpy pillow scipy
    .venv/bin/python tool/exercise_illustrations/build.py
"""

import json
import urllib.request
from concurrent.futures import ProcessPoolExecutor
from io import BytesIO
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

SOURCE = (
    "https://raw.githubusercontent.com/hitmanrepo/open-exercise-illustrations/"
    "2786aefa4b36a08faeca8114e0d1eb0af3ef6732/images"
)
HERE = Path(__file__).parent
CACHE = HERE / ".cache"
OUTPUT = HERE.parents[1] / "assets/exercises/illustrations"
GROUPS = HERE.parents[1] / "assets/exercises/muscles"
WARM_UP = HERE.parents[1] / "assets/exercises/warm_up"
SIZE = 720
GROUP_SIZE = 192


def ramp(stops):
    """A 256-step color table that goes through the given (lightness, hex) stops."""
    at = [lightness for lightness, _ in stops]
    rgb = np.array([[int(c[i : i + 2], 16) for i in (0, 2, 4)] for _, c in stops], float)
    return np.stack([np.interp(np.arange(256), at, rgb[:, i]) for i in range(3)], 1)


# Neutral charcoal, the color of the dark cards, up to a pure white figure.
NEUTRAL = ramp([(0, "141414"), (34, "1C1C1C"), (55, "404040"), (90, "6C6C6C"), (130, "A1A1A1"), (175, "D6D6D6"), (215, "F5F5F5"), (240, "FFFFFF")])
YELLOW = ramp([(0, "5A3C08"), (90, "A06F0A"), (140, "CE990D"), (190, "F0BE14"), (225, "FACB20"), (255, "FFDC4A")])


def load(source, frame):
    path = CACHE / f"{source}.{frame}.webp"
    if not path.exists():
        with urllib.request.urlopen(f"{SOURCE}/{source}/{frame}.webp", timeout=60) as response:
            path.write_bytes(response.read())
    return np.asarray(Image.open(path).convert("L")).astype(float)


def complete(frames, repair):
    """Adds room above and copies there the weights that the source cuts off."""
    room = repair["roomAbove"]
    taller = [np.vstack([np.full((room, f.shape[1]), np.median(f[0])), f]) for f in frames]
    for copy in repair["copies"]:
        (cx, cy), (rx, ry), (x, y) = copy["center"], copy["radius"], copy["to"]
        source, target = taller[copy["from"]], taller[copy["into"]]
        yy, xx = np.mgrid[-ry : ry + 1, -rx : rx + 1]
        weight = np.clip((1 - np.hypot(xx / rx, yy / ry)) * min(rx, ry) / 2, 0, 1)
        patch = source[cy + room - ry : cy + room + ry + 1, cx - rx : cx + rx + 1]
        area = np.s_[y + room - ry : y + room + ry + 1, x - rx : x + rx + 1]
        # Hands and arms stay in front.
        weight = weight * np.clip((110 - target[area]) / 30, 0, 1)
        target[area] = target[area] * (1 - weight) + patch * weight
    return taller


def square_around(frames):
    """The square that holds the figure and its equipment in every frame."""
    found = np.zeros(frames[0].shape, bool)
    for light in frames:
        labels, count = ndimage.label(ndimage.binary_opening(light > 58))
        sizes = ndimage.sum(np.ones_like(light), labels, range(1, count + 1))
        found |= np.isin(labels, [i for i, size in enumerate(sizes, 1) if size > 150])
    ys, xs = np.where(found)
    side = max(np.ptp(xs), np.ptp(ys)) * 1.14
    return int((xs.min() + xs.max() - side) / 2), int((ys.min() + ys.max() - side) / 2), int(side)


def crop(light, square):
    """Cuts the square, scales it to SIZE and fades what the source cuts off."""
    left, top, side = square
    height, width = light.shape
    x0, y0, x1, y1 = max(left, 0), max(top, 0), min(left + side, width), min(top + side, height)
    result, fade = np.full((side, side), 10.0), np.zeros((side, side))
    area = np.s_[y0 - top : y1 - top, x0 - left : x1 - left]
    result[area] = light[y0:y1, x0:x1]
    yy, xx = np.mgrid[y0:y1, x0:x1]
    edge = np.minimum(np.minimum(xx - x0, x1 - 1 - xx), np.minimum(yy - y0, y1 - 1 - yy))
    # Equipment keeps its shape almost up to the border, the floor fades sooner.
    solid = np.clip((ndimage.gaussian_filter(light, 1)[y0:y1, x0:x1] - 34) / 10, 0, 1)
    fade[area] = np.clip(edge / (side * (0.05 - 0.035 * solid)), 0, 1)
    result = 10 + (result - 10) * fade
    return np.asarray(Image.fromarray(result.astype("float32")).resize((SIZE, SIZE), Image.LANCZOS)).astype(float)


def mask(polygons):
    image = Image.new("L", (SIZE * 2, SIZE * 2))
    draw = ImageDraw.Draw(image)
    for polygon in polygons:
        draw.polygon([(x * 2, y * 2) for x, y in polygon], fill=255)
    image = image.resize((SIZE, SIZE), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2.2))
    return np.asarray(image).astype(float) / 255


def tone(table, light):
    light = np.clip(light, 0, 255)
    low = np.floor(light).astype(int)
    part = (light - low)[..., None]
    return table[low] * (1 - part) + table[np.minimum(low + 1, 255)] * part


def render(light, areas):
    soft = ndimage.gaussian_filter(light, 1)
    skin = mask(areas.get("muscle", [])) * np.clip((soft - 80) / 35, 0, 1)
    # The shorts cover some muscles: paint those over the fabric.
    fabric = mask(areas.get("underShorts", [])) * np.clip((soft - 24) / 12, 0, 1) * np.clip((130 - soft) / 40, 0, 1)
    relief = light - 12 + 1.1 * (light - ndimage.gaussian_filter(light, 16))
    # Calms the floor so that every picture shares the same background.
    calm = np.where(light < 34, 10 + (light - 10) * 0.45, light)
    calm = calm + (light - calm) * np.clip((light - 30) / 14, 0, 1)
    color = tone(NEUTRAL, calm)
    for area, table_light, strength in ((fabric, light * 2.7, 0.8), (skin, relief, 1.0)):
        amount = (area * strength)[..., None]
        color = color * (1 - amount) + tone(YELLOW, table_light) * amount
    return Image.fromarray(color.round().clip(0, 255).astype("uint8"))


def frames_of(entry):
    """Every frame of an exercise, cut the same way, with its areas to paint."""
    frames = [load(entry["source"], frame) for frame in entry["frames"]]
    if "repair" in entry:
        frames = complete(frames, entry["repair"])
    square = square_around(frames)
    return [(crop(light, square), areas) for light, areas in zip(frames, entry["frames"].values())]


def hide(light, polygons):
    return 10 + (light - 10) * (1 - mask(polygons))


def build(item):
    folder, exercise, entry = item
    for index, (light, areas) in enumerate(frames_of(entry)):
        # Some floors are lit and would show where the source ends.
        light = hide(light, entry.get("hide", []))
        render(light, areas).save(folder / f"{exercise}.{index}.webp", quality=84, method=6)


def build_group(item):
    name, group, entry = item
    light, areas = frames_of(entry)[group["frame"]]
    if "muscle" in group or "underShorts" in group:
        areas = group
    left, top, side = group["square"]
    picture = render(hide(light, group.get("hide", [])), areas)
    picture = picture.crop((left, top, left + side, top + side))
    picture.resize((GROUP_SIZE, GROUP_SIZE), Image.LANCZOS).save(GROUPS / f"{name}.webp", quality=88, method=6)


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    GROUPS.mkdir(parents=True, exist_ok=True)
    WARM_UP.mkdir(parents=True, exist_ok=True)
    CACHE.mkdir(exist_ok=True)
    exercises = json.loads((HERE / "muscles.json").read_text())
    groups = json.loads((HERE / "groups.json").read_text())
    warm_up = json.loads((HERE / "warm_up.json").read_text())
    with ProcessPoolExecutor(4) as pool:
        list(pool.map(build, [(OUTPUT, name, entry) for name, entry in exercises.items()]))
        list(pool.map(build, [(WARM_UP, name, entry) for name, entry in warm_up.items()]))
        list(pool.map(build_group, [(n, g, exercises[g["exercise"]]) for n, g in groups.items()]))


if __name__ == "__main__":
    main()
