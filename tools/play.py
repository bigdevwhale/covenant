"""Builds the Google Play graphics in docs/google-play/graphics from raw game screens.

    godot --path . --audio-driver Dummy --resolution 432x760 -s tests/store_shots.gd
    python tools/play.py

Takes build/store/<name>.png (1080x1900) and writes the 512 px icon, the 1024x500 feature
graphics, the 1600x900 launch posts and six captioned 1080x1920 screenshots per language.
The game itself is in Russian, so both languages share the screens and differ in captions.
Needs `pip install pillow`.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/google-play/graphics"
SHOTS = ROOT / "build/store"
KURALE = str(ROOT / "art/Kurale-Regular.ttf")

NIGHT = (0x0D, 0x16, 0x25)
INK = (0xF1, 0xE6, 0xD2)
SOFT = (0xBF, 0xC4, 0xCE)
GOLD = (0xE2, 0xBD, 0x86)
RED = (0xA8, 0x2E, 0x34)

NAME = {"en": "Covenant", "ru": "Завет"}
LINES = {
    "en": ("A dark card roguelike", "in the book of dead gods"),
    "ru": ("Мрачный карточный", "рогалик о мёртвых богах"),
}
PLAQUE = {"en": "Now on Google Play", "ru": "Теперь в Google Play"}

# The order in the store: screen, English caption and line, Russian caption and line, painting behind.
PAGES = [
    ("battle0", ("See the blow", "before it lands"), "and choose who will take it",
     ("Удар врага", "виден заранее"), "решите, кто его примет", "art/splash_landscape.png"),
    ("cult6", ("Nine cults,", "nine dead gods"), "each with a gift of its own",
     ("Девять культов,", "девять богов"), "у каждого свой дар", "build/store/cult6.png"),
    ("map2", ("Choose your road", "to the eclipse"), "elite foes, bargains and relics",
     ("Выберите дорогу", "к затмению"), "элитные враги, сделки и артефакты", "art/splash_landscape.png"),
    ("deck", ("Build a deck", "of twelve cards"), "and add one after each victory",
     ("Соберите колоду", "из двенадцати карт"), "и берите новую после победы", "build/store/cult6.png"),
    ("boss", ("Face the god", "in the fifth fight"), "sacrifices light the runes",
     ("Сразитесь с богом", "в пятом бою"), "жертвы зажигают руны", "build/store/boss.png"),
    ("choice", ("Wake the god", "or walk away"), "eleven endings, no ads, no internet",
     ("Разбудить бога", "или отказаться"), "11 финалов, без рекламы и интернета", "build/store/choice.png"),
]


def font(size):
    return ImageFont.truetype(KURALE, size)


def fit(text, size, width):
    while size > 20 and font(size).getlength(text) > width:
        size -= 2
    return font(size)


def rounded(im, r):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, im.width - 1, im.height - 1), r, fill=255)
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out


def backdrop(W, H, path):
    """The night sky of the game, lit from above by a blurred painting."""
    art = Image.open(ROOT / path).convert("RGB")
    art = art.crop((0, 0, art.width, min(art.height, art.width)))
    fade = round(H * .6)
    k = max(W / art.width, fade / art.height)
    art = art.resize((round(art.width * k), round(art.height * k)), Image.LANCZOS)
    x = (art.width - W) // 2
    art = ImageEnhance.Brightness(art.crop((x, 0, x + W, fade)).filter(ImageFilter.GaussianBlur(40))).enhance(.5)
    mask = Image.new("L", art.size, 0)
    d = ImageDraw.Draw(mask)
    for y in range(fade):
        d.line([(0, y), (W, y)], fill=round(255 * (1 - y / fade) ** 1.4))
    g = Image.new("RGB", (W, H), NIGHT)
    g.paste(art, (0, 0), mask)
    return g.convert("RGBA")


def ornament(d, x, y, half):
    """The thin gold rule with a diamond that the game draws under its titles."""
    d.line((x - half, y, x - 16, y), fill=GOLD, width=2)
    d.line((x + 16, y, x + half, y), fill=GOLD, width=2)
    d.polygon([(x, y - 8), (x + 8, y), (x, y + 8), (x - 8, y)], fill=GOLD)


def screenshot(src, lines, sub, art):
    W, H = 1080, 1920
    g = backdrop(W, H, art)
    d = ImageDraw.Draw(g)
    f = min((fit(l, 92, W - 120) for l in lines), key=lambda x: x.size)
    y = 78
    for l in lines:
        d.text((W / 2, y), l, font=f, fill=INK, anchor="ma")
        y += round(f.size * 1.12)
    ornament(d, W // 2, y + 40, 190)
    sf = fit(sub, 48, W - 140)
    d.text((W / 2, y + 62), sub, font=sf, fill=GOLD, anchor="ma")
    top = y + 62 + sf.size + 52
    # the whole screen fits: the hand of cards and the buttons are at its bottom
    im = Image.open(src).convert("RGB")
    h = H - top - 40
    w = round(im.width * h / im.height)
    im = im.resize((w, h), Image.LANCZOS)
    x, b, r = (W - w) // 2, 10, 44
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x - b, top + 10, x + w + b, top + h + 24), r + b, fill=(0, 0, 0, 180))
    g.alpha_composite(sh.filter(ImageFilter.GaussianBlur(26)))
    ImageDraw.Draw(g).rounded_rectangle((x - b, top - b, x + w + b, top + h + b), r + b, fill=(6, 10, 18, 255),
                                        outline=GOLD, width=2)
    g.alpha_composite(rounded(im, r), (x, top))
    return g.convert("RGB")


def icon(size):
    """The launcher icon at full sharpness: the wolf on the night of art/launcher_paper.png, at the same scale."""
    g = Image.new("RGBA", (size, size), Image.open(ROOT / "art/launcher_paper.png").convert("RGB").getpixel((8, 8)) + (255,))
    wolf = Image.open(ROOT / "art/wolf.png").convert("RGBA")
    wolf = wolf.crop(wolf.getchannel("A").point(lambda v: 255 * (v > 24)).getbbox())
    k = size * .77 / wolf.width
    wolf = wolf.resize((round(wolf.width * k), round(wolf.height * k)), Image.LANCZOS)
    g.alpha_composite(wolf, ((size - wolf.width) // 2, (size - wolf.height) // 2))
    return g.convert("RGB")


def banner(lang, W, H):
    """The splash painting to the left, the name on the night sky to the right."""
    q = W / 1024
    art = Image.open(ROOT / "art/splash_landscape.png").convert("RGB")
    k = .62 * q
    art = art.resize((round(art.width * k), round(art.height * k)), Image.LANCZOS)
    x, y = round(240 * q), round(10 * q)
    art = art.crop((x, y, min(art.width, x + W), y + H))
    mask = Image.new("L", art.size, 255)
    d = ImageDraw.Draw(mask)
    a, b = 470 * q, 700 * q
    for i in range(art.width):
        t = min(1., max(0., (i - a) / (b - a)))
        d.line([(i, 0), (i, H)], fill=round(255 * (1 - t * t * (3 - 2 * t))))
    g = Image.new("RGB", (W, H), NIGHT)
    g.paste(art, (0, 0), mask)
    d = ImageDraw.Draw(g)
    s = lambda v: round(v * q)
    cx, width = s(792), s(380)
    d.text((cx, s(196)), NAME[lang], font=fit(NAME[lang], s(118), width), fill=INK, anchor="mm")
    ornament(d, cx, s(272), s(150))
    f = min((fit(l, s(34), width) for l in LINES[lang]), key=lambda v: v.size)
    for i, l in enumerate(LINES[lang]):
        d.text((cx, s(296) + i * round(f.size * 1.25)), l, font=f, fill=GOLD if i else SOFT, anchor="ma")
    return g, d, cx


def post(lang):
    g, d, cx = banner(lang, 1600, 900)
    f = font(42)
    half, y = f.getlength(PLAQUE[lang]) / 2 + 44, 660
    d.rounded_rectangle((cx - half, y, cx + half, y + 88), 14, fill=RED, outline=GOLD, width=3)
    d.text((cx, y + 43), PLAQUE[lang], font=f, fill=INK, anchor="mm")
    return g


def build(job):
    kind, lang, i = job
    if kind == "icon":
        im, name = icon(512), "icon-512.png"
    elif kind == "feature":
        im, name = banner(lang, 1024, 500)[0], f"feature-graphic-{lang}.png"
    elif kind == "post":
        im, name = post(lang), f"post-{lang}.png"
    else:
        shot, en, en_sub, ru, ru_sub, art = PAGES[i]
        lines, sub = (en, en_sub) if lang == "en" else (ru, ru_sub)
        im, name = screenshot(SHOTS / f"{shot}.png", lines, sub, art), f"screenshots-{lang}/{i + 1}.png"
    im.save(OUT / name, optimize=True)


def main():
    jobs = [("icon", "", 0)]
    for lang in ("en", "ru"):
        (OUT / f"screenshots-{lang}").mkdir(parents=True, exist_ok=True)
        jobs += [("feature", lang, 0), ("post", lang, 0)] + [("screenshot", lang, i) for i in range(len(PAGES))]
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(build, jobs))
    print("done:", OUT)


if __name__ == "__main__":
    main()
