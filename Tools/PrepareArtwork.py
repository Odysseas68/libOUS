"""Prepare Midnight Gold artwork and export approved PNG masters to runtime TGA."""

import argparse
from pathlib import Path
from statistics import median

from PIL import Image, ImageChops, ImageColor, ImageDraw, ImageFilter


PREVIEW_COLORS = {
    "main": "#171719",
    "panel": "#202023",
    "white": "#FFFFFF",
}

# An inset inside the shield and bottom decoration protects neutral details.
LIBOUS_SHIELD = (
    (512, 81), (843, 183), (846, 302), (838, 417), (825, 492),
    (805, 564), (778, 630), (738, 704), (690, 765), (638, 814),
    (606, 863), (615, 879), (565, 916), (513, 949), (461, 917),
    (407, 880), (416, 863), (386, 817), (335, 767),
    (286, 705), (246, 633), (219, 568), (199, 496), (186, 419),
    (179, 303), (179, 184),
)

OUS_SHIELD = (
    (512, 67), (610, 107), (727, 148), (853, 174),
    (855, 324), (848, 429), (835, 505), (812, 585),
    (784, 654), (747, 719), (699, 781), (644, 836),
    (579, 890), (512, 946), (445, 890), (380, 836),
    (325, 781), (277, 719), (240, 654), (212, 585),
    (189, 505), (176, 429), (169, 324), (171, 174),
    (297, 148), (414, 107),
)

# Source-sheet coordinates with clearance around each complete symbol.
ICON_CROPS = {
    "General": (21, 100, 189, 295),
    "XPBar": (189, 107, 348, 292),
    "Reputation": (348, 100, 516, 295),
    "Delves": (516, 101, 672, 295),
    "FlightMaster": (672, 101, 836, 295),
    "FlightRouting": (836, 122, 998, 282),
    "ForeverMap": (22, 400, 193, 571),
    "Utilities": (196, 401, 347, 571),
    "Openables": (358, 386, 511, 577),
    "StatsBar": (519, 394, 672, 582),
    "AutoRemount": (680, 387, 829, 572),
    "FasterLoot": (839, 403, 1008, 570),
    "FishingTracker": (34, 673, 192, 877),
    "JunkBroker": (195, 687, 348, 876),
    "Toolbox": (352, 691, 515, 875),
    "Help": (536, 691, 655, 881),
    "FAQ": (669, 703, 831, 862),
    "Changelog": (833, 686, 1001, 878),
}

# Insets protect neutral metal and highlights that can look like paper to the
# matte. These stay within the source artwork and leave the open gaps exposed.
ICON_METAL_INSETS = {
    "General": (((98, 182), (112, 181), (121, 197), (112, 211), (96, 209), (91, 196)),),
    "Delves": (((526, 262), (529, 203), (535, 165), (549, 137), (568, 123),
                (589, 115), (615, 121), (634, 132), (649, 152), (657, 181),
                (661, 219), (661, 267), (639, 273), (584, 275), (543, 271)),),
    "FlightRouting": (
        ((850, 249), (857, 248), (861, 254), (857, 260), (850, 258)),
        ((905, 224), (912, 223), (917, 228), (913, 236), (904, 234)),
        ((970, 140), (978, 139), (980, 145), (976, 151), (969, 148)),
    ),
    "Openables": (
        ((378, 418), (383, 404), (486, 404), (492, 424), (378, 425)),
        ((373, 504), (494, 504), (494, 558), (373, 558)),
    ),
    "AutoRemount": (((702, 492), (690, 489), (692, 482), (705, 462),
                     (710, 445), (719, 433), (732, 438), (733, 452),
                     (725, 466), (718, 474), (713, 488)),),
    "FasterLoot": (((864, 436), (877, 434), (893, 437), (907, 443),
                    (923, 437), (934, 434), (929, 443), (907, 450),
                    (888, 444), (872, 447)),),
    "FishingTracker": (((119, 717), (136, 723), (149, 737), (154, 749),
                         (149, 769), (135, 780), (125, 774), (121, 748)),),
    "JunkBroker": (
        ((229, 705), (237, 702), (240, 705), (237, 713), (247, 729),
         (248, 742), (235, 740), (225, 718), (223, 712)),
        ((282, 743), (282, 731), (290, 724), (296, 711), (307, 716),
         (304, 728), (309, 741), (299, 748), (286, 746)),
    ),
    "Toolbox": (
        ((373, 737), (380, 726), (393, 727), (414, 728), (473, 728),
         (489, 727), (496, 743), (497, 830), (491, 850), (377, 853), (369, 846)),
        ((412, 718), (410, 710), (415, 708), (454, 707), (459, 713), (457, 717)),
    ),
}


def checkerboard_model(image, sample_margin, anchor=0):
    """Measure checker phase from clear margins on all four sides."""
    gray = image.convert("L")
    width, height = image.size
    pixels = gray.load()
    histogram = gray.crop((0, 0, width, sample_margin)).histogram()
    dark = max(range(256), key=histogram.__getitem__)
    light = max((value for value in range(256) if abs(value - dark) >= 12),
                key=histogram.__getitem__)
    dark, light = sorted((dark, light))
    midpoint = (dark + light) / 2
    amplitude = (light - dark) / 2

    def profile(length, cross_length, read):
        # Compare each sample line at a known tile interior to align its phase.
        margin_lines = (*range(sample_margin), *range(cross_length - sample_margin, cross_length))
        samples = [
            (line, 1 if read(anchor, line) > midpoint else -1)
            for line in margin_lines
            if abs(read(anchor, line) - midpoint) >= amplitude * 0.6
        ]
        if not samples:
            raise ValueError("Could not measure the checkerboard in the sample margins")
        return [
            max(-1, min(1, median((read(pos, line) - midpoint) * sign for line, sign in samples)
                        / amplitude))
            for pos in range(length)
        ]

    horizontal = profile(width, height, lambda x, y: pixels[x, y])
    vertical = profile(height, width, lambda y, x: pixels[x, y])
    origin_phase = 1 if pixels[anchor, anchor] > midpoint else -1
    checker = Image.frombytes("L", image.size, bytes(
        round(midpoint + amplitude * origin_phase * x_phase * y_phase)
        for y_phase in vertical for x_phase in horizontal
    ))
    return gray, checker


def silhouette(image, evidence, tolerance, opaque_polygon):
    """Keep the center-connected emblem and protect its neutral interior."""
    width, height = image.size
    candidates = evidence.point(lambda value: 255 if value > tolerance else 0)
    if opaque_polygon:
        ImageDraw.Draw(candidates).polygon(opaque_polygon, fill=255)

    # Keep narrow tips next to coherent edges and reject isolated JPEG specks.
    guide = candidates.filter(ImageFilter.MedianFilter(3))
    candidates = ImageChops.multiply(candidates, guide.filter(ImageFilter.MaxFilter(3)))
    linked = candidates.filter(ImageFilter.MaxFilter(3))
    seed = (width // 2, height // 2)
    if not linked.getpixel(seed):
        raise ValueError("Expected the emblem to cover the center of the canvas")
    ImageDraw.floodfill(linked, seed, 128)
    connected = linked.point(lambda value: 255 if value == 128 else 0)
    return ImageChops.multiply(connected, candidates)


def refine_edges(image, checker, evidence, mask, tolerance):
    """Estimate opacity and remove the checker color only in the narrow edge band."""
    width, height = image.size
    solid = mask.filter(ImageFilter.MinFilter(3))
    edge = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), solid)
    smooth = mask.filter(ImageFilter.GaussianBlur(0.65)).load()
    matte = image.copy()
    alpha = mask.copy()
    pixels = image.load()
    background = checker.load()
    core = solid.load()
    outline = edge.load()
    signal = evidence.load()
    colors = matte.load()
    opacity = alpha.load()
    offsets = sorted(((dx, dy) for dx in range(-4, 5) for dy in range(-4, 5)),
                     key=lambda offset: offset[0] ** 2 + offset[1] ** 2)
    for y in range(height):
        for x in range(width):
            if not outline[x, y]:
                continue
            sample = signal[x, y]
            if sample <= tolerance:
                continue
            reference = next((pixels[x + dx, y + dy] for dx, dy in offsets
                              if 0 <= x + dx < width and 0 <= y + dy < height
                              and core[x + dx, y + dy]), None)
            if reference is None:
                opacity[x, y] = min(opacity[x, y], smooth[x, y])
                continue

            backdrop = background[x, y]
            observed = [channel - backdrop for channel in pixels[x, y]]
            foreground = [channel - backdrop for channel in reference]
            separation = sum(channel ** 2 for channel in foreground)
            if separation < 400:
                continue

            coverage = sum(a * b for a, b in zip(observed, foreground)) / separation
            warmth = reference[0] - reference[2]
            if warmth > 30:
                coverage = min(coverage, (observed[0] - observed[2]) / warmth)
            confidence = min(1, (sample - tolerance) / tolerance)
            edge_alpha = min(coverage * confidence, smooth[x, y] / 255)
            if edge_alpha <= 0.12:
                opacity[x, y] = 0
            elif edge_alpha < 0.98:
                opacity[x, y] = round(255 * edge_alpha)
                # Limit inverse compositing when the edge signal is weak.
                coverage = max(0.35, min(1, coverage))
                colors[x, y] = tuple(
                    max(0, min(255, round(backdrop + channel / coverage)))
                    for channel in observed
                )
            else:
                opacity[x, y] = 255

    # Keep only attached pixels after subpixel refinement.
    connected = alpha.point(lambda value: 255 if value else 0)
    ImageDraw.floodfill(connected, (width // 2, height // 2), 128)
    matte.putalpha(ImageChops.multiply(alpha, connected.point(lambda value: 255 if value == 128 else 0)))
    return matte


def resize_rgba(image, size):
    """Premultiply so transparent RGB cannot bleed into a filtered edge."""
    return image.convert("RGBa").resize(size, Image.Resampling.LANCZOS).convert("RGBA")


def export_tga(source_path, output_path, size=512):
    """Downsample a square transparent master without shifting its canvas."""
    with Image.open(source_path) as source:
        if source.format != "PNG" or source.mode != "RGBA" or source.getchannel("A").getextrema()[0] == 255:
            raise ValueError("TGA export requires a PNG master with RGBA transparency")
        if source.width != source.height:
            raise ValueError("TGA export requires a square canvas to preserve proportions")
        texture = resize_rgba(source, (size, size))

    output_path.parent.mkdir(parents=True, exist_ok=True)
    texture.save(output_path, format="TGA", rle=False, orientation=1)


def remove_specks(mask, minimum=5):
    """Discard tiny JPEG specks while keeping disconnected artwork."""
    width, height = mask.size
    remaining = bytearray(mask.tobytes())
    cleaned = remaining.copy()
    for start, pixel in enumerate(remaining):
        if not pixel:
            continue
        remaining[start] = 0
        region = [start]
        for index in region:
            y, x = divmod(index, width)
            for row in range(max(y - 1, 0), min(y + 2, height)):
                for col in range(max(x - 1, 0), min(x + 2, width)):
                    neighbor = row * width + col
                    if remaining[neighbor]:
                        remaining[neighbor] = 0
                        region.append(neighbor)
        if len(region) < minimum:
            for index in region:
                cleaned[index] = 0
    return Image.frombytes("L", mask.size, cleaned)


def extract_icon(crop, neutral_contrast, insets):
    """Matte one metallic symbol from the sheet's pale neutral paper."""
    width, height = crop.size
    red, green, blue = crop.split()
    paper = tuple(round(median(band.crop((0, 0, width, 5)).get_flattened_data()))
                  for band in (red, green, blue))
    warmth = ImageChops.subtract(red, blue)
    darkness = ImageChops.subtract(Image.new("L", crop.size, min(paper)), crop.convert("L"))
    # Warm gold and deep neutral metal both qualify. Pale neutral cast shadows
    # have little color and insufficient contrast to form solid foreground.
    mask = ImageChops.lighter(warmth.point(lambda v: 255 if v >= 23 else 0),
                              darkness.point(lambda v: 255 if v >= neutral_contrast else 0))
    draw = ImageDraw.Draw(mask)
    for inset in insets:
        draw.polygon(inset, fill=255)
    # Reconnect narrow seams in dark metal without filling paper-colored gaps.
    closed = mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    seams = ImageChops.multiply(closed, darkness.point(lambda v: 255 if v >= 43 else 0))
    mask = ImageChops.lighter(mask, seams)
    mask = remove_specks(mask)
    solid = mask.filter(ImageFilter.MinFilter(3))
    outline = ImageChops.subtract(mask.filter(ImageFilter.MaxFilter(3)), solid)
    smooth = mask.filter(ImageFilter.GaussianBlur(0.65))
    offsets = sorted(((dx, dy) for dx in range(-2, 3) for dy in range(-2, 3)),
                     key=lambda offset: offset[0] ** 2 + offset[1] ** 2)
    matte = crop.copy()
    alpha = mask.copy()
    pixels, colors = crop.load(), matte.load()
    core, edge, guide = solid.load(), outline.load(), smooth.load()
    gold, shade = warmth.load(), darkness.load()
    opacity = alpha.load()

    for y in range(height):
        for x in range(width):
            if not edge[x, y]:
                continue
            sample = pixels[x, y]
            reference = next((pixels[x + dx, y + dy] for dx, dy in offsets
                              if 0 <= x + dx < width and 0 <= y + dy < height
                              and core[x + dx, y + dy]), None)
            if reference is None:
                # Thin symbols may have no eroded core, including motion lines.
                opacity[x, y] = min(opacity[x, y], guide[x, y] + 45)
                continue
            observed = [base - channel for base, channel in zip(paper, sample)]
            foreground = [base - channel for base, channel in zip(paper, reference)]
            coverage = sum(a * b for a, b in zip(observed, foreground)) / sum(v * v for v in foreground)
            chroma = foreground[2] - foreground[0]
            if chroma > 20:
                coverage = min(coverage, (observed[2] - observed[0]) / chroma)
            confidence = max((gold[x, y] - 5) / 13, (shade[x, y] - neutral_contrast + 12) / 18)
            edge_alpha = min(coverage * min(1, confidence), guide[x, y] / 255)
            if edge_alpha < 0.1:
                opacity[x, y] = 0
            elif edge_alpha < 0.98:
                opacity[x, y] = round(255 * edge_alpha)
                coverage = max(0.35, min(1, coverage))
                colors[x, y] = tuple(max(0, min(255, round(base - channel / coverage)))
                                     for base, channel in zip(paper, observed))
            else:
                opacity[x, y] = 255

    matte.putalpha(alpha)
    bounds = alpha.getbbox()
    if not bounds or bounds[0] == 0 or bounds[1] == 0 or bounds[2] == width or bounds[3] == height:
        raise ValueError("The icon crop must contain the entire symbol with clearance")
    symbol = matte.crop(bounds)
    scale = 216 / max(symbol.size)
    fitted = resize_rgba(symbol, tuple(round(side * scale) for side in symbol.size))
    canvas = Image.new("RGBA", (256, 256))
    canvas.paste(fitted, tuple((256 - side) // 2 for side in fitted.size))
    return canvas


def save_icon_previews(icons, directory):
    sizes = (24, 32, 40)
    for name, color in (*PREVIEW_COLORS.items(), ("sizes", PREVIEW_COLORS["main"])):
        small = name == "sizes"
        cell_width, cell_height = (198, 108) if small else (166, 172)
        sheet = Image.new("RGBA", (cell_width * 6, cell_height * 3), ImageColor.getrgb(color))
        draw = ImageDraw.Draw(sheet)
        ink = "#303033" if name == "white" else "#E0DEDA"
        for index, (label, icon) in enumerate(icons.items()):
            x = index % 6 * cell_width + cell_width // 2
            y = index // 6 * cell_height
            if small:
                for offset, size in zip((-56, 0, 56), sizes):
                    rendered = resize_rgba(icon, (size, size))
                    sheet.alpha_composite(rendered, (x + offset - size // 2, y + 44 - size // 2))
                    draw.text((x + offset, y + 72), f"{size} px", fill=ink, anchor="mm", font_size=12)
                label_y = y + 95
            else:
                sheet.alpha_composite(resize_rgba(icon, (144, 144)), (x - 72, y + 2))
                label_y = y + 153
            draw.text((x, label_y), label, fill=ink, anchor="mm", font_size=16)
        sheet.convert("RGB").save(directory / f"Module_Icons_{name}.png")


def prepare_icons(sheet, output, previews):
    if sheet.size != (1024, 1024):
        raise ValueError("Icon crop coordinates require the original 1024 x 1024 sheet")
    icons = {}
    for name, bounds in ICON_CROPS.items():
        try:
            # Delves has neutral stone highlights along the arch's outside edge.
            neutral_contrast = 115 if name == "Delves" else 150
            left, top = bounds[:2]
            insets = [[(x - left, y - top) for x, y in inset] for inset in ICON_METAL_INSETS.get(name, ())]
            icons[name] = extract_icon(sheet.crop(bounds), neutral_contrast, insets)
        except ValueError as error:
            raise ValueError(f"{name}: {error}") from error
    output.mkdir(parents=True, exist_ok=True)
    previews.mkdir(parents=True, exist_ok=True)
    for name, icon in icons.items():
        icon.save(output / f"{name}.png")
    save_icon_previews(icons, previews)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path, help="emblem image, approved PNG, or original icon sheet")
    parser.add_argument("output", type=Path, help="PNG or TGA path, or directory for icon masters")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--previews", type=Path, help="prepare a PNG master and write previews here")
    mode.add_argument("--export-tga", action="store_true", help="export a runtime TGA from an approved PNG")
    mode.add_argument("--icons", type=Path, metavar="PREVIEW_DIR", help="extract icon PNGs and write contact sheets")
    parser.add_argument("--tga-size", type=int, choices=(128, 512), default=512,
                        help="runtime TGA size in pixels (default: 512)")
    parser.add_argument("--sample-margin", type=int, default=48, help="clear border width in pixels")
    parser.add_argument("--tolerance", type=int, default=12, help="background residual tolerance")
    shield = parser.add_mutually_exclusive_group()
    shield.add_argument("--libous-shield", dest="polygon", action="store_const", const=LIBOUS_SHIELD,
                        help="protect the libOUS emblem interior")
    shield.add_argument("--ous-shield", dest="polygon", action="store_const", const=OUS_SHIELD,
                        help="protect the OUS emblem interior")
    args = parser.parse_args()

    if args.icons is not None:
        if args.source.resolve() == args.output.resolve() or args.source.resolve() == args.icons.resolve():
            parser.error("icon output directories must differ from the input sheet")
        try:
            with Image.open(args.source) as source:
                prepare_icons(source.convert("RGB"), args.output, args.icons)
        except ValueError as error:
            parser.error(str(error))
        return

    if args.export_tga:
        if args.output.suffix.lower() != ".tga" or args.source.resolve() == args.output.resolve():
            parser.error("TGA export requires a distinct .tga output path")
        try:
            export_tga(args.source, args.output, args.tga_size)
        except ValueError as error:
            parser.error(str(error))
        return

    previews = {name: args.previews / f"{args.output.stem}_{name}.png" for name in PREVIEW_COLORS}
    if args.output.suffix.lower() != ".png":
        parser.error("output must be a PNG path")
    paths = (args.source, args.output, *previews.values())
    if len({path.resolve() for path in paths}) != len(paths):
        parser.error("the input, master and previews require distinct paths")

    with Image.open(args.source) as source:
        image = source.convert("RGB")
    if not 4 <= args.sample_margin < min(image.size) // 2 or not 1 <= args.tolerance <= 40:
        parser.error("use a clear border of at least four pixels and a tolerance from 1 to 40")

    if args.polygon and image.size != (1024, 1024):
        parser.error("shield protection requires the original 1024 x 1024 composition")

    pale_checker = args.polygon is OUS_SHIELD
    gray, checker = checkerboard_model(image, args.sample_margin, anchor=6 if pale_checker else 0)
    red, _, blue = image.split()
    # Darkened checkerboard in tight gaps stays neutral. Prefer warm gold or a
    # highlight brighter than the expected tile outside the shield interior.
    warmth = ImageChops.subtract(red, blue)
    highlight = ImageChops.subtract(gray, checker, scale=2)
    evidence = ImageChops.lighter(warmth, highlight)
    if pale_checker:
        # Preserve the nearly black recessed metal beside the OUS laurels.
        shadow = ImageChops.subtract(checker, gray, scale=2)
        evidence = ImageChops.lighter(evidence, shadow)
    mask = silhouette(image, evidence, args.tolerance, args.polygon)
    master = refine_edges(image, checker, evidence, mask, args.tolerance)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.previews.mkdir(parents=True, exist_ok=True)
    master.save(args.output)
    for name, path in previews.items():
        preview = Image.new("RGBA", master.size, ImageColor.getrgb(PREVIEW_COLORS[name]))
        preview.alpha_composite(master)
        preview.convert("RGB").save(path)


if __name__ == "__main__":
    main()
