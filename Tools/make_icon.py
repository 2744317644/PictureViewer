"""Generate the 1024x1024 app icon used by PictureViewer.

Run from the repository root:
    python Tools/make_icon.py
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024
ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "PictureViewer" / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-1024.png"


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def main() -> None:
    random.seed(7)

    # Ocean-blue to violet diagonal gradient.
    top_left = (20, 35, 92)
    top_right = (53, 112, 205)
    bottom_left = (92, 38, 142)
    bottom_right = (24, 22, 58)
    gradient = Image.new("RGB", (SIZE, SIZE))
    pixels = gradient.load()
    for y in range(SIZE):
        for x in range(SIZE):
            tx = x / (SIZE - 1)
            ty = y / (SIZE - 1)
            r = lerp(lerp(top_left[0], top_right[0], tx), lerp(bottom_left[0], bottom_right[0], tx), ty)
            g = lerp(lerp(top_left[1], top_right[1], tx), lerp(bottom_left[1], bottom_right[1], tx), ty)
            b = lerp(lerp(top_left[2], top_right[2], tx), lerp(bottom_left[2], bottom_right[2], tx), ty)
            pixels[x, y] = (int(r), int(g), int(b))
    image = gradient.convert("RGBA")

    # Soft glow behind the photo stack.
    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((150, 160, 880, 890), fill=(126, 196, 255, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    image = Image.alpha_composite(image, glow)

    # A tiny starfield for depth.
    stars = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stars)
    for _ in range(85):
        x = random.randint(60, SIZE - 60)
        y = random.randint(40, SIZE - 220)
        radius = random.choice([1, 1, 2, 2, 3])
        alpha = random.randint(30, 120)
        sd.ellipse((x - radius, y - radius, x + radius, y + radius), fill=(240, 248, 255, alpha))
    stars = stars.filter(ImageFilter.GaussianBlur(1.4))
    image = Image.alpha_composite(image, stars)

    # Two offset cards create the "stack of photos" silhouette.
    def rounded_card(box: tuple[int, int, int, int], radius: int, fill: tuple[int, int, int, int]) -> Image.Image:
        layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
        ImageDraw.Draw(layer).rounded_rectangle(box, radius=radius, fill=fill)
        return layer

    shadow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sh = ImageDraw.Draw(shadow)
    sh.rounded_rectangle((236, 292, 838, 846), radius=74, fill=(5, 8, 24, 160))
    shadow = shadow.filter(ImageFilter.GaussianBlur(36))
    image = Image.alpha_composite(image, shadow)

    back_card = rounded_card((268, 228, 806, 762), 68, (255, 255, 255, 120))
    back_card = back_card.rotate(-10, resample=Image.Resampling.BICUBIC, center=(512, 512))
    image = Image.alpha_composite(image, back_card)

    front_card = rounded_card((228, 288, 796, 824), 72, (250, 252, 255, 255))
    front_card = front_card.rotate(5, resample=Image.Resampling.BICUBIC, center=(512, 512))
    image = Image.alpha_composite(image, front_card)

    # The little landscape print inside the front card. Build it in its own
    # canvas and rotate with the card so it stays perfectly aligned.
    art = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    ad = ImageDraw.Draw(art)
    ad.rounded_rectangle((300, 360, 722, 752), radius=42, fill=(17, 30, 66, 255))
    # Sky gradient inside the print.
    sky = Image.new("RGBA", (422, 392), (0, 0, 0, 0))
    sdp = sky.load()
    for y in range(392):
        t = y / 391
        sdp_color = (
            int(lerp(39, 17, t)),
            int(lerp(106, 30, t)),
            int(lerp(172, 66, t)),
            255,
        )
        for x in range(422):
            sdp[x, y] = sdp_color
    mask = Image.new("L", (422, 392), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, 421, 391), radius=42, fill=255)
    art.paste(sky, (300, 360), mask)
    ad = ImageDraw.Draw(art)

    # Sun.
    ad.ellipse((602, 410, 672, 480), fill=(255, 216, 135, 255))
    # Stars / clouds.
    ad.ellipse((350, 426, 420, 446), fill=(255, 255, 255, 52))
    ad.ellipse((390, 416, 470, 442), fill=(255, 255, 255, 38))
    # Mountain layers.
    ad.polygon([(300, 660), (432, 504), (538, 632), (620, 548), (722, 690), (722, 752), (300, 752)],
               fill=(27, 63, 110, 255))
    ad.polygon([(300, 696), (394, 604), (474, 678), (558, 598), (722, 732), (722, 752), (300, 752)],
               fill=(21, 46, 84, 255))
    ad.polygon([(300, 726), (386, 674), (482, 720), (590, 664), (722, 742), (722, 752), (300, 752)],
               fill=(12, 28, 53, 255))
    # Water reflection.
    ad.rectangle((300, 742, 722, 752), fill=(54, 122, 170, 255))
    art = art.rotate(5, resample=Image.Resampling.BICUBIC, center=(512, 512))
    image = Image.alpha_composite(image, art)

    # A crisp white page-turn arrow badge.
    badge = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    bd = ImageDraw.Draw(badge)
    bd.ellipse((676, 650, 900, 874), fill=(255, 193, 110, 255))
    bd.ellipse((690, 664, 886, 860), fill=(255, 208, 136, 255))
    # Chevron.
    cx, cy = 780, 758
    bd.line((cx - 34, cy - 50, cx + 22, cy, cx - 34, cy + 50), fill=(68, 36, 14, 255), width=26, joint="curve")
    image = Image.alpha_composite(image, badge)

    # Keep the icon fully opaque, as the App Store requires.
    image.convert("RGB").save(OUTPUT, "PNG", optimize=True)
    print(f"Wrote {OUTPUT}")


if __name__ == "__main__":
    main()
