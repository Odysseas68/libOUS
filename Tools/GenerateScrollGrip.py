"""Draw the Midnight Gold scrollbar grip from geometric source with Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw

from PrepareArtwork import resize_rgba


def main():
    size, sample = 32, 4
    alpha = Image.new("L", (size * sample, size * sample))
    draw = ImageDraw.Draw(alpha)
    for y in (6, 14, 22):
        bounds = (3, y, 29, y + 4)
        draw.rounded_rectangle(tuple(value * sample for value in bounds), radius=2 * sample, fill=255)
    grip = Image.new("RGBA", alpha.size, "white")
    grip.putalpha(alpha)
    output = Path(__file__).resolve().parents[1] / "Themes/MidnightGold/Media/Widgets/ScrollGrip.tga"
    resize_rgba(grip, (size, size)).save(output, format="TGA", rle=False, orientation=1)


if __name__ == "__main__":
    main()
