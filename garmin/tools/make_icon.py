"""Draws the launcher icon: a stylised glider climbing on a glowing thermal swirl."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter


def bezier(p0, p1, p2, p3, steps=60):
    for i in range(steps + 1):
        t = i / steps
        s = 1 - t
        yield tuple(s ** 3 * a + 3 * s * s * t * b + 3 * s * t * t * c + t ** 3 * d
                    for a, b, c, d in zip(p0, p1, p2, p3))


def gradient(side, top, bottom):
    column = Image.new("RGBA", (1, side))
    for y in range(side):
        t = y / (side - 1)
        column.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, bottom)) + (255,))
    return column.resize((side, side))


def draw(size):
    side = max(size * 8, 648)  # Draw large and shrink, for smooth edges.
    u = side / 100

    def shape(*curves):
        outline = []
        for curve in curves:
            outline += [(x * u, y * u) for x, y in bezier(*curve)]
        return outline

    def layer():
        image = Image.new("RGBA", (side, side), (0, 0, 0, 0))
        return image, ImageDraw.Draw(image)

    disc = Image.new("L", (side, side), 0)
    ImageDraw.Draw(disc).ellipse((0, 0, side - 1, side - 1), fill=255)
    icon, _ = layer()
    icon.paste(gradient(side, (20, 52, 82), (4, 8, 16)), (0, 0), disc)

    # Thermal: a swirl that thickens and brightens as it climbs to the glider.
    swirl, pen = layer()
    path = list(bezier((20, 88), (92, 96), (98, 52), (60, 50), 260))
    path += list(bezier((60, 50), (30, 48), (30, 70), (52, 68), 180))[1:]
    for i, (x, y) in enumerate(path):
        t = i / (len(path) - 1)
        r = (0.5 + 3.2 * (1 - abs(2 * t - 1) * 0.6)) * u
        color = (round(40 + 80 * t), round(200 + 40 * t), round(230 - 70 * t), round(255 * (1 - 0.65 * t)))
        pen.ellipse((x * u - r, y * u - r, x * u + r, y * u + r), fill=color)
    icon.alpha_composite(swirl.filter(ImageFilter.GaussianBlur(5 * u)))
    icon.alpha_composite(swirl)

    # Glider: swept, tapered wings with winglets, slim body and T-tail, nose up.
    mask = Image.new("L", (side, side), 0)
    pen = ImageDraw.Draw(mask)
    for flip in (False, True):
        def m(x, y):
            return (100 - x, y) if flip else (x, y)
        pen.polygon(shape((m(50, 34), m(36, 34), m(16, 36), m(2, 26)),       # Leading edge.
                          (m(2, 26), m(3, 33), m(7, 39), m(14, 41)),         # Winglet tip.
                          (m(14, 41), m(30, 43), m(42, 43), m(50, 46))), fill=255)
        pen.polygon(shape((m(50, 77), m(44, 77), m(38, 79), m(34, 84)),      # Tailplane.
                          (m(34, 84), m(42, 83), m(46, 83), m(50, 84))), fill=255)
    pen.polygon(shape(((50, 12), (57, 18), (57, 40), (52, 56)), ((52, 56), (51, 66), (51, 74), (50, 86)),
                      ((50, 86), (49, 74), (49, 66), (48, 56)), ((48, 56), (43, 40), (43, 18), (50, 12))),
                fill=255)

    def place(image):
        """Banks the glider and shrinks it so both wing tips stay inside the disc."""
        turned = image.rotate(-32, resample=Image.BICUBIC, center=(50 * u, 48 * u))
        small = turned.resize((round(side * 0.84),) * 2, Image.LANCZOS)
        out = Image.new(image.mode, image.size, 0)
        out.paste(small, (round(50 * u - 50 * u * 0.84), round(46 * u - 48 * u * 0.84)))
        return out

    mask = place(mask)

    shadow = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    shadow.paste((0, 0, 0, 150), (int(3 * u), int(4 * u)), mask)
    icon.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(2 * u)))
    glider, _ = layer()
    glider.paste(gradient(side, (255, 255, 255), (165, 208, 240)), (0, 0), mask)
    icon.alpha_composite(glider)

    canopy, pen = layer()
    pen.ellipse((47.4 * u, 19 * u, 52.6 * u, 34 * u), fill=(255, 176, 64, 255))
    icon.alpha_composite(place(canopy))

    clipped = Image.new("RGBA", icon.size, (0, 0, 0, 0))
    clipped.paste(icon, (0, 0), disc)
    return clipped.resize((size, size), Image.LANCZOS)


if __name__ == "__main__":
    draw(54).save(Path(__file__).resolve().parents[1] / "resources" / "drawables" / "launcher.png")
