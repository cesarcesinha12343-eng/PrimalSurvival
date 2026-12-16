"""Gera os ícones de interface no estilo ARK (azul-turquesa com contorno escuro): punho, setas de pular, pessoa, hexágonos, engrenagem e cristal."""
from PIL import Image, ImageDraw
import math, os
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'icons')
S = 256
FILL = (96, 215, 236, 255); DARK = (8, 46, 66, 255)

def canvas():
    return Image.new('RGBA', (S, S), (0, 0, 0, 0))

def shape(draw_fn, name, outline=14):
    base = canvas(); d = ImageDraw.Draw(base)
    draw_fn(d, DARK, outline)       # contorno (formas engrossadas)
    draw_fn(d, FILL, 0)
    base.resize((128, 128), Image.LANCZOS).save(os.path.join(OUT, name + '.png'))

def rr(d, box, r, col, g):
    x0, y0, x1, y1 = box
    d.rounded_rectangle((x0 - g, y0 - g, x1 + g, y1 + g), radius=r + g, fill=col)

def fist(d, col, g):
    rr(d, (60, 110, 190, 200), 30, col, g)                      # palma
    for i in range(4):                                          # dedos
        x = 62 + i * 33
        rr(d, (x, 62 + (0 if i in (1, 2) else 10), x + 30, 128), 14, col, g)
    rr(d, (150, 120, 215, 160), 20, col, g)                     # polegar
    rr(d, (80, 190, 180, 222), 14, col, g)                      # punho
def chevrons(d, col, g):
    for k in range(3):
        y = 150 - k * 52
        d.line([(46, y + 40), (128, y - 10), (210, y + 40)], fill=col, width=34 + 2 * g, joint='curve')
def person(d, col, g):
    d.ellipse((88 - g, 40 - g, 168 + g, 120 + g), fill=col)
    d.pieslice((40 - g, 128 - g, 216 + g, 300 + g), 180, 360, fill=col)
def hexes(d, col, g):
    def hx(cx, cy, r):
        pts = [(cx + r * math.cos(math.radians(60 * i + 30)), cy + r * math.sin(math.radians(60 * i + 30))) for i in range(6)]
        d.polygon(pts, fill=col)
    hx(128, 82, 52 + g); hx(82, 160, 52 + g); hx(174, 160, 52 + g)
def gear(d, col, g):
    cx = cy = 128
    for i in range(8):
        a = math.radians(45 * i)
        d.polygon([(cx + 100 * math.cos(a - 0.2), cy + 100 * math.sin(a - 0.2)), (cx + 100 * math.cos(a + 0.2), cy + 100 * math.sin(a + 0.2)),
                   (cx + 70 * math.cos(a + 0.3), cy + 70 * math.sin(a + 0.3)), (cx + 70 * math.cos(a - 0.3), cy + 70 * math.sin(a - 0.3))], fill=col)
    d.ellipse((cx - 78 - g, cy - 78 - g, cx + 78 + g, cy + 78 + g), fill=col)
    if g == 0:
        d.ellipse((cx - 32, cy - 32, cx + 32, cy + 32), fill=DARK)
def crystal(d, col, g):
    d.polygon([(128, 20 - g), (200 + g, 100), (160 + g // 2, 236 + g), (96 - g // 2, 236 + g), (56 - g, 100)], fill=col)
    if g == 0:
        d.polygon([(128, 20), (128, 236), (96, 236), (56, 100)], fill=(60, 170, 200, 255))
def whistle(d, col, g):
    d.ellipse((50 - g, 100 - g, 170 + g, 220 + g), fill=col)
    rr(d, (130, 90, 230, 140), 12, col, g)
    if g == 0:
        d.ellipse((90, 140, 130, 180), fill=DARK)

def pack(d, col, g):
    rr(d, (60, 70, 196, 232), 40, col, g)            # corpo
    d.arc((92 - g, 20 - g, 164 + g, 100 + g), 180, 360, fill=col, width=26 + 2 * g)   # alça
    if g == 0:
        rr(d, (84, 150, 172, 208), 16, DARK, 0)       # bolso da frente
        rr(d, (92, 158, 164, 200), 12, FILL, 0)
        d.line([(60, 126), (196, 126)], fill=DARK, width=8)

for fn, name in [(pack, 'ui_pack'), (fist, 'ui_fist'), (chevrons, 'ui_chevrons'), (person, 'ui_person'), (hexes, 'ui_hexes'), (gear, 'ui_gear2'), (crystal, 'ui_crystal'), (whistle, 'ui_whistle')]:
    shape(fn, name)
print('ok')
