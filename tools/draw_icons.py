#!/usr/bin/env python3
"""Desenha as fotos (ícones 128x128) dos itens que NÃO têm modelo 3D: armas, munição, poções, roupas, sementes, comidas.
Uso: python3 tools/draw_icons.py [pasta_saida]   (padrão: assets/icons). Só mexe nos itens da lista ITEMS."""
import sys, math, os
from PIL import Image, ImageDraw
import numpy as np

S = 512
OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/icons"
BROWN = (130, 82, 40); DBROWN = (88, 54, 26); STEEL = (190, 196, 210); DARK = (40, 40, 48)

def hx(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
def sh(c, f): return tuple(max(0, min(255, int(v * f))) for v in c)

class Cv:
    def __init__(s): s.im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); s.d = ImageDraw.Draw(s.im)
    def poly(s, pts, c, w=7): s.d.polygon(pts, fill=c + (255,), outline=sh(c, .45) + (255,), width=w)
    def ell(s, b, c, w=7): s.d.ellipse(b, fill=c + (255,), outline=sh(c, .45) + (255,), width=w)
    def rr(s, b, c, r=22, w=7): s.d.rounded_rectangle(b, r, fill=c + (255,), outline=sh(c, .45) + (255,), width=w)
    def line(s, p, c, w): s.d.line(p, fill=c + (255,), width=w)
    def finish(s, rot=0):
        im = s.im
        if rot: im = im.rotate(rot, resample=Image.BICUBIC, center=(S // 2, S // 2))
        a = np.array(im).astype(np.float32)
        yy, xx = np.mgrid[0:S, 0:S]
        g = 1.18 - 0.40 * (xx / S) - 0.10 * (yy / S)      # luz vem da esquerda/cima: dá volume
        a[..., :3] = np.clip(a[..., :3] * g[..., None], 0, 255)
        im = Image.fromarray(a.astype(np.uint8), "RGBA")
        bb = im.getbbox()
        if bb:
            m = 30; im = im.crop((max(bb[0] - m, 0), max(bb[1] - m, 0), min(bb[2] + m, S), min(bb[3] + m, S)))
            side = max(im.size); sq = Image.new("RGBA", (side, side), (0, 0, 0, 0)); sq.paste(im, ((side - im.size[0]) // 2, (side - im.size[1]) // 2)); im = sq
        return im.resize((128, 128), Image.LANCZOS)

def handle(c, y0=330, y1=470, col=BROWN):
    c.rr((236, y0, 276, y1), col, 12); c.ell((226, y1 - 12, 286, y1 + 34), sh(col, .8))

def guard(c, y, w=90, col=(120, 120, 130)): c.rr((256 - w, y - 14, 256 + w, y + 14), col, 8)

def blade(c, col, top=50, bot=330, wid=34, tip=60, curve=0):
    n = 14; L = []; R = []
    for i in range(n + 1):
        t = i / n; y = bot - (bot - top - tip) * t
        off = curve * math.sin(t * math.pi * .5) ** 2 * 1.0
        w = wid * (1 - .1 * t)
        L.append((256 - w + off, y)); R.append((256 + w + off, y))
    ty = top; tx = 256 + curve * 1.0 + (curve * 0.2)
    c.poly(L + [(tx, ty)] + R[::-1], col, 7)
    c.line([(256 + curve * 0.5, bot - 10), (256 + curve * 1.0, top + tip + 10)], sh(col, 1.2), 7)   # fio de luz no meio

def sword(col, length=1.0, wid=30, curve=0, gcol=(120, 120, 130), gw=90, hcol=BROWN, rot=32):
    c = Cv(); top = int(330 - 280 * length)
    blade(c, col, top, 330, wid, 70, curve); guard(c, 335, gw, gcol); handle(c, 345, 465, hcol); return c.finish(rot)

def machete(col, rot=32):
    c = Cv(); c.poly([(222, 340), (222, 120), (330, 70), (330, 340)], col, 7); c.line([(236, 330), (236, 130)], sh(col, 1.2), 6); handle(c, 345, 465); return c.finish(rot)

def trident(col, rot=25):
    c = Cv(); c.rr((240, 170, 272, 480), BROWN, 10)
    c.poly([(150, 70), (176, 70), (176, 200), (336, 200), (336, 70), (362, 70), (362, 230), (270, 250), (242, 250), (150, 230)], col, 7)
    c.poly([(238, 50), (274, 50), (274, 220), (238, 220)], col, 7); return c.finish(rot)

def halberd(col, rot=25):
    c = Cv(); c.rr((242, 80, 270, 490), BROWN, 10); c.poly([(256, 20), (278, 90), (234, 90)], col, 7)
    c.poly([(270, 120), (400, 90), (410, 230), (270, 250)], col, 7); c.poly([(242, 150), (200, 170), (242, 200)], col, 7); return c.finish(rot)

def axe2(col, rot=25):
    c = Cv(); c.rr((242, 90, 270, 490), BROWN, 10)
    c.poly([(240, 110), (130, 70), (110, 190), (240, 230)], col, 7); c.poly([(272, 110), (382, 70), (402, 190), (272, 230)], col, 7); return c.finish(rot)

def warhammer(col, rot=25):
    c = Cv(); c.rr((242, 130, 270, 490), BROWN, 10); c.rr((150, 50, 362, 170), col, 14); c.poly([(362, 80), (440, 110), (362, 140)], sh(col, .85), 7); return c.finish(rot)

def scythe(col, rot=20):
    c = Cv(); c.rr((226, 70, 254, 490), BROWN, 10)
    c.poly([(250, 60), (370, 70), (450, 130), (470, 210), (420, 170), (350, 130), (250, 120)], col, 7); return c.finish(rot)

def axe_tool(col, rot=25):
    c = Cv(); c.rr((242, 110, 270, 490), BROWN, 10); c.poly([(270, 90), (390, 70), (410, 200), (270, 210)], col, 7); c.rr((236, 100, 276, 150), (200, 220, 90), 8); return c.finish(rot)

def pick_tool(col, rot=25):
    c = Cv(); c.rr((242, 110, 270, 490), BROWN, 10); c.poly([(256, 90), (130, 140), (120, 175), (256, 130), (392, 175), (382, 140)], col, 7); c.rr((236, 100, 276, 150), (200, 220, 90), 8); return c.finish(rot)

def shell(body, band, rot=20):
    c = Cv(); c.rr((196, 110, 316, 420), body, 22); c.rr((190, 380, 322, 460), (210, 170, 70), 14); c.rr((196, 300, 316, 340), band, 4); return c.finish(rot)

def dart(col, tipc=(200, 200, 210), rot=40):
    c = Cv(); c.rr((246, 130, 266, 400), col, 6); c.poly([(256, 50), (280, 140), (232, 140)], tipc, 6)
    c.poly([(256, 380), (200, 450), (256, 420)], col, 5); c.poly([(256, 380), (312, 450), (256, 420)], col, 5); return c.finish(rot)

def bullet(col, rot=20):
    c = Cv(); c.rr((200, 190, 312, 440), (210, 170, 70), 16); c.poly([(200, 200), (200, 170), (256, 80), (312, 170), (312, 200)], col, 7); return c.finish(rot)

def bottle(liq, glass=(190, 215, 230), cork=(150, 100, 60), rot=0, wide=False):
    c = Cv(); w = 120 if wide else 90
    c.rr((256 - 30, 70, 256 + 30, 150), glass, 10); c.rr((256 - 36, 50, 256 + 36, 90), cork, 8)
    c.rr((256 - w, 180, 256 + w, 460), glass, 50); c.rr((256 - w + 16, 250, 256 + w - 16, 446), liq, 40); return c.finish(rot)

def flask(liq, rot=0):
    c = Cv(); glass = (190, 215, 230)
    c.rr((226, 60, 286, 190), glass, 10); c.poly([(226, 190), (286, 190), (400, 430), (370, 470), (142, 470), (112, 430)], glass, 7)
    c.poly([(190, 330), (322, 330), (385, 440), (365, 455), (147, 455), (127, 440)], liq, 6); c.rr((220, 40, 292, 80), (150, 100, 60), 8); return c.finish(rot)

def can(col, rot=15):
    c = Cv(); c.rr((170, 100, 342, 450), col, 26); c.rr((170, 200, 342, 330), sh(col, 1.25), 4); c.ell((196, 80, 316, 130), (200, 200, 210)); return c.finish(rot)

def pill(a, b, rot=40):
    c = Cv(); c.rr((130, 190, 382, 320), a, 64); c.rr((256, 190, 382, 320), b, 64); c.rr((256, 190, 320, 320), b, 4, 0); return c.finish(rot)

def syringe(liq, rot=40):
    c = Cv(); glass = (205, 225, 235)
    c.rr((190, 170, 380, 260), glass, 14); c.rr((200, 182, 330, 248), liq, 10); c.rr((380, 196, 450, 234), (120, 120, 130), 6)
    c.rr((110, 205, 190, 225), (120, 120, 130), 4); c.rr((100, 160, 130, 270), (120, 120, 130), 6); c.line([(380, 215), (480, 215)], (210, 210, 220), 6); return c.finish(rot)

def medkit(rot=0):
    c = Cv(); c.rr((90, 170, 422, 410), (235, 235, 238), 30); c.rr((190, 120, 322, 180), (180, 180, 186), 14)
    c.rr((226, 215, 286, 365), (200, 40, 40), 6); c.rr((181, 260, 331, 320), (200, 40, 40), 6); return c.finish(rot)

def sack(col, rot=0):
    c = Cv(); c.poly([(150, 190), (362, 190), (420, 400), (380, 460), (132, 460), (92, 400)], col, 7)
    c.poly([(190, 190), (256, 110), (322, 190)], sh(col, 1.1), 7); c.rr((170, 170, 342, 205), (140, 90, 50), 8); return c.finish(rot)

def bowl(food, rot=0, steam=True):
    c = Cv(); c.ell((90, 250, 422, 470), (170, 120, 70)); c.ell((110, 240, 402, 330), food)
    if steam:
        for x in (200, 256, 312): c.line([(x, 220), (x + 14, 170), (x - 4, 130)], (225, 225, 230), 8)
    return c.finish(rot)

def cup(col, rot=0):
    c = Cv(); c.rr((150, 220, 340, 450), (230, 225, 215), 40); c.rr((165, 232, 325, 290), col, 12); c.ell((330, 270, 420, 380), (230, 225, 215)); c.ell((350, 292, 400, 358), (0, 0, 0, 0)[:3], 0)
    for x in (210, 250): c.line([(x, 190), (x + 12, 150), (x - 4, 110)], (225, 225, 230), 8)
    return c.finish(rot)

def meat(col, rot=20):
    c = Cv(); c.ell((100, 160, 400, 420), col); c.ell((150, 210, 330, 340), sh(col, 1.25)); c.rr((380, 90, 440, 200), (240, 235, 220), 12); c.line([(380, 180), (330, 260)], (240, 235, 220), 26); return c.finish(rot)

def bandana(col, rot=0):
    c = Cv(); c.poly([(70, 170), (442, 170), (256, 440)], col, 7); c.poly([(70, 170), (442, 170), (430, 220), (82, 220)], sh(col, .8), 6)
    for p in [(190, 280), (256, 330), (320, 280)]: c.ell((p[0] - 12, p[1] - 12, p[0] + 12, p[1] + 12), (240, 240, 240), 0)
    return c.finish(rot)

def beret(col, rot=0):
    c = Cv(); c.ell((60, 190, 452, 430), col); c.ell((90, 170, 422, 330), sh(col, 1.15)); c.rr((240, 130, 272, 200), sh(col, .7), 8); return c.finish(rot)

def furhat(col, rot=0):
    c = Cv(); c.poly([(90, 400), (110, 230), (256, 100), (402, 230), (422, 400)], col, 7); c.rr((70, 360, 442, 450), (235, 225, 205), 36)
    for x in range(110, 420, 50): c.ell((x - 24, 345, x + 24, 400), (235, 225, 205), 5)
    return c.finish(rot)

def sunglasses(rot=0):
    c = Cv(); c.rr((70, 220, 240, 340), (25, 25, 30), 36); c.rr((272, 220, 442, 340), (25, 25, 30), 36); c.rr((230, 235, 282, 262), (25, 25, 30), 6)
    c.line([(70, 240), (40, 220)], (25, 25, 30), 14); c.line([(442, 240), (472, 220)], (25, 25, 30), 14); c.rr((100, 235, 160, 255), (90, 120, 160), 6, 0); return c.finish(rot)

def shirt(col, plaid=False, rot=0):
    c = Cv(); c.poly([(150, 80), (210, 100), (302, 100), (362, 80), (470, 170), (420, 240), (370, 210), (370, 460), (142, 460), (142, 210), (92, 240), (42, 170)], col, 7)
    if plaid:
        for x in range(170, 360, 46): c.line([(x, 110), (x, 450)], sh(col, .6), 10)
        for y in range(130, 450, 46): c.line([(150, y), (362, y)], sh(col, 1.3), 10)
    c.poly([(210, 100), (256, 170), (302, 100)], sh(col, .6), 6); return c.finish(rot)

def coat(col, rot=0):
    c = Cv(); c.poly([(140, 70), (210, 90), (302, 90), (372, 70), (480, 200), (430, 440), (360, 440), (360, 230), (152, 230), (152, 440), (82, 440), (32, 200)], col, 7)
    c.rr((190, 70, 322, 130), (235, 225, 205), 20)
    for x in range(60, 460, 44): c.ell((x - 22, 410, x + 22, 460), (235, 225, 205), 5)
    c.line([(256, 130), (256, 440)], sh(col, .6), 8); return c.finish(rot)

def vest(col, rot=0):
    c = Cv(); c.poly([(150, 70), (210, 90), (302, 90), (362, 70), (400, 160), (390, 460), (122, 460), (112, 160)], col, 7)
    c.poly([(210, 90), (256, 190), (302, 90)], sh(col, .55), 6)
    for b in [(140, 290, 220, 380), (292, 290, 372, 380)]: c.rr(b, sh(col, .75), 8)
    c.line([(256, 190), (256, 460)], sh(col, .55), 8); return c.finish(rot)

def pants(col, shorts=False, rot=0):
    c = Cv(); end = 300 if shorts else 480
    c.poly([(130, 60), (382, 60), (400, end), (290, end), (256, 190), (222, end), (112, end)], col, 7); c.rr((130, 60, 382, 110), sh(col, .7), 8)
    if not shorts:
        for y in (400,): c.line([(116, y), (222, y)], sh(col, .7), 8); c.line([(290, y), (396, y)], sh(col, .7), 8)
    return c.finish(rot)

def sneaker(col, rot=0):
    c = Cv(); c.poly([(80, 190), (190, 150), (230, 250), (410, 290), (450, 360), (450, 410), (80, 410)], col, 7); c.rr((70, 400, 460, 450), (240, 240, 240), 16)
    for p in [(210, 270), (250, 285), (290, 300)]: c.line([p, (p[0] - 30, p[1] - 40)], (240, 240, 240), 8)
    return c.finish(rot)

def snowboot(col, rot=0):
    c = Cv(); c.poly([(120, 80), (270, 80), (280, 300), (430, 340), (440, 430), (120, 430)], col, 7); c.rr((100, 60, 300, 130), (235, 235, 240), 20)
    c.rr((110, 420, 450, 460), (60, 60, 70), 12); return c.finish(rot)

def seeds(sc, rot=0):
    c = Cv(); c.poly([(150, 200), (362, 200), (420, 400), (380, 460), (132, 460), (92, 400)], (170, 130, 80), 7)
    c.rr((150, 180, 362, 220), (120, 90, 55), 8)
    for p in [(210, 330), (290, 320), (250, 390), (330, 390), (180, 400)]: c.ell((p[0] - 26, p[1] - 18, p[0] + 26, p[1] + 18), sc, 5)
    for p in [(230, 120), (290, 130), (260, 90)]: c.ell((p[0] - 22, p[1] - 15, p[0] + 22, p[1] + 15), sc, 5)
    return c.finish(rot)

M = {"ouro": hx("f2cc33"), "obsidiana": hx("2a2a3c"), "quitina": hx("809959"), "queratina": hx("bfb38c")}
TEK = (90, 230, 240); GOLD = hx("f2cc33")
ITEMS = {
    "cartucho": lambda: shell((200, 50, 50), (230, 230, 230)), "cartucho_narc": lambda: shell((120, 60, 170), (230, 230, 230)),
    "dardo_forte": lambda: dart((200, 60, 60)), "bala_perfurante": lambda: bullet((90, 90, 100)),
    "virote_ouro": lambda: dart(GOLD, GOLD), "flecha_tek": lambda: dart(TEK, TEK),
    "machete": lambda: machete(STEEL), "espada_curta": lambda: sword(STEEL, .6, 30), "cimitarra": lambda: sword(STEEL, .9, 36, 70),
    "tridente": lambda: trident(STEEL), "martelo_guerra": lambda: warhammer(STEEL), "espada_longa": lambda: sword(STEEL, 1.05, 28),
    "alabarda": lambda: halberd(STEEL), "katana": lambda: sword((215, 220, 235), 1.0, 20, 50, (30, 30, 36), 60, (50, 50, 60)),
    "machado_duplo": lambda: axe2(STEEL), "foice_guerra": lambda: scythe(STEEL), "espada_ouro": lambda: sword(GOLD, 1.0, 30, 0, (150, 110, 40)),
    "lamina_tek": lambda: sword(TEK, 1.0, 30, 0, (40, 60, 70), 90, (40, 60, 70)), "machado_tek": lambda: axe_tool(TEK), "picareta_tek": lambda: pick_tool(TEK),
    "caldo_ossos": lambda: bowl((220, 200, 150)), "chowder_vida": lambda: bowl((235, 215, 170)), "cha_energia": lambda: cup((200, 140, 50)),
    "chili_foco": lambda: bowl((190, 50, 30)), "bebida_vigor": lambda: bottle((90, 210, 90)), "elixir_total": lambda: flask((200, 90, 220)),
    "cura_total": lambda: bottle((230, 70, 70), wide=True), "adrenalina": lambda: syringe((230, 60, 60)), "pilula_energia": lambda: pill((240, 200, 60), (240, 240, 240)),
    "sedativo_forte": lambda: syringe((120, 90, 200)), "kit_medico": lambda: medkit(), "super_racao": lambda: sack((190, 140, 80)), "energetico": lambda: can((60, 170, 220)),
    "bandana": lambda: bandana((200, 50, 50)), "boina": lambda: beret((60, 70, 110)), "gorro_pele": lambda: furhat((150, 110, 70)), "oculos_sol": lambda: sunglasses(),
    "camisa_xadrez": lambda: shirt((190, 50, 50), True), "casaco_pele": lambda: coat((150, 110, 70)), "colete_tatico": lambda: vest((90, 100, 80)),
    "bermuda": lambda: pants((70, 130, 190), True), "calca_jeans": lambda: pants((60, 90, 150)), "tenis": lambda: sneaker((220, 70, 70)), "botas_neve": lambda: snowboot((150, 110, 70)),
    "churrasco_mix": lambda: meat((190, 100, 50)), "sopa_pele_dura": lambda: bowl((170, 130, 80)),
    "semente_mejoberry": lambda: seeds((150, 60, 200)), "semente_cenoura": lambda: seeds((240, 140, 40)), "semente_citronal": lambda: seeds((240, 220, 60)),
    "semente_batata": lambda: seeds((200, 170, 120)), "semente_azulberry": lambda: seeds((60, 110, 230)), "semente_tintoberry": lambda: seeds((210, 40, 70)),
}
for mat, col in M.items():
    ITEMS["machete_" + mat] = (lambda col=col: machete(col)); ITEMS["espada_curta_" + mat] = (lambda col=col: sword(col, .6, 30))
    ITEMS["martelo_guerra_" + mat] = (lambda col=col: warhammer(col))

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for k, f in ITEMS.items(): f().save(os.path.join(OUT, k + ".png"))
    print(len(ITEMS), "icones em", OUT)
