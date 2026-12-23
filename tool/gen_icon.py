"""Generate DAYFLOW launcher icons (legacy + adaptive foreground)."""
import math, os
from PIL import Image, ImageDraw, ImageFilter

NAVY = (9, 12, 22, 255)
NAVY2 = (17, 21, 36, 255)
VIOLET = (139, 124, 246, 255)
VIOLET_DIM = (139, 124, 246, 70)
AMBER = (240, 180, 92, 255)
WHITE = (243, 244, 250, 255)


def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return m


def draw_mark(img, cx, cy, scale):
    """Sunrise arc + horizon + progress ring, drawn on top of img."""
    d = ImageDraw.Draw(img, "RGBA")
    r = 250 * scale  # outer ring radius
    # soft glow behind the mark
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow, "RGBA")
    gd.ellipse([cx - r * 1.35, cy - r * 1.35, cx + r * 1.35, cy + r * 1.35], fill=(139, 124, 246, 60))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=70 * scale))
    img.alpha_composite(glow)

    w = 34 * scale
    box = [cx - r, cy - r, cx + r, cy + r]
    # ring track
    d.arc(box, start=0, end=360, fill=(255, 255, 255, 30), width=int(w))
    # progress arc (violet) from 135deg sweeping 230deg
    d.arc(box, start=135, end=135 + 230, fill=VIOLET, width=int(w))
    # amber dot at arc end
    ang = math.radians(135 + 230)
    dx, dy = cx + r * math.cos(ang), cy + r * math.sin(ang)
    dr = w * 0.95
    d.ellipse([dx - dr, dy - dr, dx + dr, dy + dr], fill=AMBER)

    # inner sunrise: arc + horizon bar
    ir = r * 0.52
    d.arc([cx - ir, cy - ir, cx + ir, cy + ir], start=180, end=360, fill=WHITE, width=int(30 * scale))
    barw = ir * 2.0
    barh = 30 * scale
    d.rounded_rectangle([cx - barw / 2, cy + 6 * scale, cx + barw / 2, cy + 6 * scale + barh],
                        radius=barh / 2, fill=WHITE)
    # small rays
    for a in (200, 225, 250, 290, 315, 340):
        ar = math.radians(a)
        x1, y1 = cx + ir * 1.16 * math.cos(ar), cy + ir * 1.16 * math.sin(ar)
        x2, y2 = cx + ir * 1.38 * math.cos(ar), cy + ir * 1.38 * math.sin(ar)
        d.line([x1, y1, x2, y2], fill=(243, 244, 250, 170), width=int(14 * scale))


def legacy(size):
    ss = 4
    S = size * ss
    img = Image.new("RGBA", (S, S), NAVY)
    # vertical gradient
    grad = Image.new("RGBA", (1, S))
    for y in range(S):
        t = y / (S - 1)
        grad.putpixel((0, y), tuple(int(NAVY[i] + (NAVY2[i] - NAVY[i]) * t) for i in range(4)))
    img = grad.resize((S, S))
    # violet corner wash
    wash = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    wd = ImageDraw.Draw(wash)
    wd.ellipse([S * 0.45, -S * 0.35, S * 1.5, S * 0.75], fill=(139, 124, 246, 46))
    img.alpha_composite(wash.filter(ImageFilter.GaussianBlur(S * 0.08)))
    draw_mark(img, S / 2, S / 2, S / 1024.0)
    img = img.resize((size, size), Image.LANCZOS)
    img.putalpha(rounded_mask(size, int(size * 0.235)))
    return img


def foreground(size=432):
    S = size
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    draw_mark(img, S / 2, S / 2, (S / 1024.0) * 0.78)
    return img


def main():
    res = os.path.expanduser("~/app/android/app/src/main/res")
    for d, px in [("mipmap-mdpi", 48), ("mipmap-hdpi", 72), ("mipmap-xhdpi", 96),
                  ("mipmap-xxhdpi", 144), ("mipmap-xxxhdpi", 192)]:
        os.makedirs(os.path.join(res, d), exist_ok=True)
        legacy(px).save(os.path.join(res, d, "ic_launcher.png"))
        fg = foreground(int(px * 2.25))
        fg.save(os.path.join(res, d, "ic_launcher_foreground.png"))
    os.makedirs(os.path.expanduser("~/app/assets/icon"), exist_ok=True)
    legacy(1024).save(os.path.expanduser("~/app/assets/icon/dayflow_icon.png"))
    print("icons written")


main()
