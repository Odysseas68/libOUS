"""Draw the Midnight Gold title-bar icons from geometric source with Pillow."""

from math import cos, radians, sin
from pathlib import Path

from PIL import Image, ImageDraw

from PrepareArtwork import resize_rgba


SIZE = 64
SUPERSAMPLE = 4
STROKE = 5


def stroke(draw, points):
    points = [(round(x * SUPERSAMPLE), round(y * SUPERSAMPLE)) for x, y in points]
    width = STROKE * SUPERSAMPLE
    radius = width / 2
    draw.line(points, fill=255, width=width, joint="curve")
    for x, y in points:
        draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)


def rounded_box(draw, bounds, radius, fill=None):
    draw.rounded_rectangle(
        tuple(value * SUPERSAMPLE for value in bounds),
        radius=radius * SUPERSAMPLE,
        outline=255 if fill is None else None,
        width=STROKE * SUPERSAMPLE,
        fill=fill,
    )


def padlock(draw, closed):
    # The left shackle stays attached while the right end lifts clear of the body.
    arc = [(32 + 11 * cos(radians(angle)), 24 + 11 * sin(radians(angle)))
           for angle in range(180, 341 if not closed else 361, 4)]
    stroke(draw, [(21, 33), *arc, *([(43, 33)] if closed else [])])
    rounded_box(draw, (11, 30, 53, 53), 6, fill=0)
    rounded_box(draw, (11, 30, 53, 53), 6)
    if closed:
        stroke(draw, [(32, 39), (32, 44)])


def pushpin(draw):
    angle = radians(43)

    def rotate(points):
        return [(29.5 + (x - 32) * cos(angle) - (y - 32) * sin(angle),
                 34 + (x - 32) * sin(angle) + (y - 32) * cos(angle)) for x, y in points]

    stroke(draw, rotate([(23, 12), (41, 12), (40, 19), (37, 22), (37, 32),
                         (44, 38), (44, 42), (20, 42), (20, 38), (27, 32),
                         (27, 22), (24, 19), (23, 12)]))
    stroke(draw, rotate([(32, 42), (32, 53)]))


def restore_maximized(draw):
    rounded_box(draw, (24, 10, 52, 39), 7)
    rounded_box(draw, (11, 23, 40, 53), 7, fill=0)
    rounded_box(draw, (11, 23, 40, 53), 7)


def close(draw):
    stroke(draw, [(17, 17), (47, 47)])
    stroke(draw, [(47, 17), (17, 47)])


def main():
    shapes = {
        "Lock": lambda draw: padlock(draw, True),
        "Unlock": lambda draw: padlock(draw, False),
        "Pin": pushpin,
        "Minimize": lambda draw: stroke(draw, [(19, 32), (45, 32)]),
        "RestoreMinimized": lambda draw: stroke(draw, [(15, 40), (32, 23), (49, 40)]),
        "Maximize": lambda draw: rounded_box(draw, (12, 12, 52, 52), 9),
        "RestoreMaximized": restore_maximized,
        "Close": close,
    }
    output = Path(__file__).resolve().parents[1] / "Themes/MidnightGold/Media/Widgets/WindowControls"
    output.mkdir(parents=True, exist_ok=True)
    canvas = (SIZE * SUPERSAMPLE, SIZE * SUPERSAMPLE)
    for name, shape in shapes.items():
        alpha = Image.new("L", canvas)
        shape(ImageDraw.Draw(alpha))
        artwork = Image.new("RGBA", canvas, "white")
        artwork.putalpha(alpha)
        resize_rgba(artwork, (SIZE, SIZE)).save(output / f"{name}.tga", format="TGA", rle=False, orientation=1)


if __name__ == "__main__":
    main()
