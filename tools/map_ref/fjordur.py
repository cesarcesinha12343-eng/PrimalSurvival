"""Fjordur desenhada ponto a ponto pelo mapa de referência (refs/fjordur_hd.jpg = foto 110 do PDF).
Roda DEPOIS do make_map.py e só mexe na caixa da Fjordur (as outras ilhas ficam iguais).
Uso: python3 fjordur.py /tmp/saida"""
import sys, os, json, struct
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

CELL, N, M = 2.0, 1460, 500
I0, J0 = 875, 75                       # célula do canto (x=1750, z=150)
rng = np.random.default_rng(54110)     # fotos 54 e 110
yy, xx = np.mgrid[0:M, 0:M].astype(float)

def noise(sig):
    a = ndi.gaussian_filter(rng.standard_normal((M, M)), sig)
    return a / a.std()
wx = xx + noise(5) * 2.2 + noise(2) * 0.9      # entorta as formas (costa natural)
wy = yy + noise(5) * 2.2 + noise(2) * 0.9

def cell(p, south):                    # ponto do recorte ampliado 2x -> célula da ilha
    px, py = p[0] / 2.0, p[1] / 2.0 + (320 if south else 0)
    return ((px - 8) / 6.625 * 5, (py - 12) / 6.51 * 5)

def warp(m):
    return m[np.clip(np.round(wy).astype(int), 0, M - 1), np.clip(np.round(wx).astype(int), 0, M - 1)]

def poly(pts, south=False):
    im = Image.new("1", (M, M))
    ImageDraw.Draw(im).polygon([cell(p, south) for p in pts], fill=1)
    return warp(np.array(im, bool))

def ell(x, y, rx, ry, south=False):
    cx, cy = cell((x, y), south)
    ax, ay = rx / 4 / 6.625 * 5, ry / 4 / 6.51 * 5    # rx, ry = largura/altura no recorte 2x
    return ((wx - cx) / ax) ** 2 + ((wy - cy) / ay) ** 2 < 1

# ---------------- terra ----------------
north = poly([(75,45),(180,22),(300,30),(420,14),(560,22),(660,30),(720,12),(850,24),(980,40),(1100,30),(1200,28),(1290,60),(1322,140),
    (1318,260),(1325,400),(1250,430),(1240,470),(1285,540),(1334,640),(1310,700)]+[(p[0],p[1]+640) for p in
    [(1280,110),(1235,190),(1190,215),(1140,260),(1080,300),(990,315),(940,300),(900,235),(840,170),(790,80),(760,20)]]+[(730,650),(640,640),(590,590),
    (530,540),(470,500),(440,470),(330,480),(260,470),(170,465),(90,440),(30,400),(8,330),(15,250),(55,220),(40,160),(45,100)])
sw = poly([(110,150),(200,125),(300,110),(370,70),(420,45),(520,50),(550,100),(575,160),(560,230),(550,310),(625,340),(655,400),
    (640,440),(580,460),(585,540),(520,570),(520,640),(440,670),(330,690),(200,690),(40,660),(25,600),(30,480),(20,420),(20,230),(60,160)], True)
se = poly([(900,540),(925,470),(1010,430),(1060,340),(1140,300),(1200,275),(1270,290),(1320,330),(1334,450),(1325,580),(1310,640),(1200,665),(1050,680),(950,660),(900,600)], True)
small = [ell(302,500,80,90), ell(100,590,170,170), ell(855,285,130,100,True), ell(1260,205,95,85,True)]
land = north | sw | se
for s in small:
    land |= s
land[:3] = land[-3:] = False
land[:, :3] = land[:, -3:] = False

# ---------------- água doce ----------------
lake = poly([(590,175),(650,165),(680,200),(665,240),(640,278),(590,270),(570,240),(575,200)])
for a in [(775,150,48,42),(745,350,80,60),(1000,248,66,80),(690,483,36,44),(1163,366,30,34),(1120,455,36,30),(1183,488,44,40),
          (945,636,22,22),(1006,657,44,32),(1064,652,34,40)]:
    lake |= ell(*a)
lake |= ell(1078,118,76,66,True) | ell(1028,18,56,30,True) | ell(268,405,96,80,True)
river = Image.new("1", (M, M)); d = ImageDraw.Draw(river)
for line, s in [([(75,185),(150,190),(220,176),(290,188),(330,195)], False), ([(100,165),(180,153),(260,156),(330,168),(330,195)], False),
                ([(150,190),(190,205),(260,202),(330,195)], False), ([(955,20),(965,60),(975,105)], True)]:
    d.line([cell(p, s) for p in line], fill=1, width=4)
lake |= warp(np.array(river, bool))
lake &= land & (ndi.distance_transform_edt(land) > 3)
dry = land & ~lake

# ---------------- relevo ----------------
din = ndi.distance_transform_edt(land) * CELL
def ss(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
h = 0.5 + ss(0, 45, din) * 2.2 + ss(40, 200, din) * 2.5 + noise(9) * 0.5 * ss(10, 60, din)
ridge = 1.0 - np.abs(noise(6)) / 3.0
def peak(a, b, rad, top, south=False):
    ax, ay = cell(a, south); bx, by = cell(b, south)
    vx, vy = bx - ax, by - ay
    t = np.clip(((wx - ax) * vx + (wy - ay) * vy) / (vx * vx + vy * vy + 1e-6), 0, 1)
    dist = np.hypot(wx - ax - t * vx, wy - ay - t * vy) * CELL
    return top * np.clip(1 - dist / (rad * 0.8), 0, 1) ** 1.05 * np.clip(0.55 + 0.5 * ridge, 0.6, 1.05)
gray = np.zeros((M, M)); white = np.zeros((M, M)); rock_se = np.zeros((M, M))
# Midgard noroeste: montanhas cinza (sem neve, ficam abaixo de 27 m)
for a, b, r, t in [((140,75),(190,55),62,25),((290,50),(300,80),50,21),((390,55),(420,110),66,26),((360,140),(440,170),52,19),
    ((560,135),(610,95),55,24),((625,110),(660,130),45,18),((95,230),(140,250),58,23),((300,240),(350,290),72,26),((200,320),(290,300),66,24),
    ((340,310),(400,340),55,20),((545,375),(590,355),48,18),((625,345),(670,390),62,25),((700,280),(730,300),40,16),((850,215),(880,250),62,25),
    ((800,395),(850,400),42,14)]:
    gray = np.maximum(gray, peak(a, b, r, t))
# montanhas claras com pico nevado (centro/nordeste)
for a, b, r, t in [((955,140),(1000,170),62,36),((1000,345),(1040,385),74,40),((940,385),(965,390),45,22)]:
    white = np.maximum(white, peak(a, b, r, t))
# ilha sudoeste: espinha nevada no centro + montanhas cinza
for a, b, r, t in [((470,105),(415,190),95,58),((415,190),(340,285),85,48),((440,140),(500,130),60,30),((300,270),(250,295),55,30)]:
    white = np.maximum(white, peak(a, b, r, t, True))
for a, b, r, t in [((90,250),(150,330),75,26),((110,440),(175,470),72,26),((190,520),(240,560),55,20),((420,440),(470,490),78,26),
    ((330,510),(380,530),52,24),((40,450),(70,480),45,18)]:
    gray = np.maximum(gray, peak(a, b, r, t, True))
# ilhota sudeste (reino sombrio): rocha
for a, b, r, t in [((1100,470),(1160,520),95,30),((1200,540),(1260,590),75,26),((990,470),(1050,500),55,18),((1060,570),(1110,600),50,14)]:
    rock_se = np.maximum(rock_se, peak(a, b, r, t, True))
rel = np.maximum.reduce([gray, white, rock_se])
h = h + rel * ss(4, 40, din)
h = np.where(dry, np.maximum(h, 0.5), h)
h = np.where(dry & (din < 16), np.minimum(h, 0.5 + din * 0.14), h)
dlk = ndi.distance_transform_edt(lake) * CELL
h = np.where(lake, -(1.1 + 1.7 * ss(0, 14, dlk)), h)
dsh = ndi.distance_transform_edt(~lake) * CELL
h = np.where(dry & (dsh < 14), np.minimum(h, 0.5 + dsh * 0.25), h)
dout = ndi.distance_transform_edt(~land) * CELL
h = np.where(land, h, -(0.6 + 2.4 * ss(0, 160, dout))).astype(np.float32)

# ---------------- biomas ----------------
autumn = poly([(20,30),(440,12),(660,30),(680,140),(720,200),(700,300),(640,330),(540,350),(490,400),(470,440),(440,475),(260,475),(10,420)])
dark = poly([(1000,60),(1070,35),(1150,28),(1245,35),(1295,100),(1305,240),(1270,330),(1215,360),(1180,400),(1095,412),(1042,335),(1020,285),(1048,200),(1030,110)])
brown = poly([(970,35),(1325,40),(1334,420),(1230,430),(1180,410),(1000,200)])
B = np.zeros((M, M), np.uint8)
B[dry] = 7                                   # campo verde
pines = [(730,70,60),(800,60,55),(860,90,70),(915,45,45),(960,65,40),(780,220,45),(780,300,55),(860,330,60),(900,290,45),(940,230,50),
    (530,450,55),(620,440,60),(670,420,45),(740,400,55),(770,440,70),(870,450,60),(660,530,45),(720,540,50),(790,520,60),(860,540,45),
    (930,520,55),(1000,500,50),(1060,450,55),(1110,520,60),(880,600,50),(940,590,45),(1040,600,55),(1150,570,60),(1210,600,55),(1250,500,40),
    (1220,400,40),(920,665,50),(1140,660,45),(302,500,40),(1310,480,40)]
pines_s = [(230,190,90),(150,220,80),(290,250,60),(330,340,70),(520,380,85),(590,390,55),(400,575,80),(500,530,70),(280,600,75),(390,610,60),
    (210,630,70),(90,240,45),(220,450,50),(520,200,55),(845,260,60),(880,300,55),(1260,200,45),(960,200,45),(1030,185,40),(900,140,50),(905,60,45)]
for x, y, r in pines:
    B[dry & ell(x, y, r * 2, r * 2)] = 2
for x, y, r in pines_s:
    B[dry & ell(x, y, r * 2, r * 2, True)] = 2
B[dry & ell(100,590,170,170)] = 2            # ilhota do oeste (mata)
B[dry & autumn] = 4                          # chão dourado com árvores de outono
B[dry & brown] = 4
B[dry & dark] = 8                            # mata escura do nordeste
snowg = poly([(330,120),(470,40),(560,110),(540,200),(460,230),(380,300),(300,330),(250,310),(300,230),(300,160)], True) \
      | poly([(20,300),(130,330),(200,480),(330,480),(430,520),(420,620),(330,640),(220,580),(100,570),(20,520)], True)
B[dry & snowg & (h > 6)] = 5                 # manchas brancas da ilha sudoeste
B[dry & se] = 6
B[dry & (rel > 7)] = 6
B[dry & (white > 22)] = 5
B[dry & (din < 12) & (h < 2.8) & (B != 8)] = 1
B[dry & (dsh < 3.5) & (h < 2.5) & (B != 5) & (B != 8)] = 1

# ---------------- junta no mundo ----------------
out = sys.argv[1]
raw = bytearray(open(out + "/island_base.raw", "rb").read())
o = 8; n = N * N
H = np.frombuffer(raw, "<i2", n, o).reshape(N, N).astype(np.float32) / 2.0; o += 2 * n
VH = np.frombuffer(raw, "<i2", (N + 1) ** 2, o).reshape(N + 1, N + 1).astype(np.float32) / 20.0; o += 2 * (N + 1) ** 2
BB = np.frombuffer(raw, np.uint8, n, o).reshape(N, N).copy(); o += n
Z = np.frombuffer(raw, np.uint8, n, o).reshape(N, N).copy()
sl_ = (slice(J0, J0 + M), slice(I0, I0 + M))
H[sl_] = np.round(h * 2) / 2
BB[sl_] = B
# vértices suavizados só da caixa
p = np.pad(H, 1, mode="edge")
v = (p[:-1, :-1] + p[:-1, 1:] + p[1:, :-1] + p[1:, 1:]) * 0.25
for _ in range(2):
    t = v.copy()
    v[1:-1, 1:-1] = (t[1:-1, 1:-1] * 4 + (t[1:-1, :-2] + t[1:-1, 2:] + t[:-2, 1:-1] + t[2:, 1:-1]) * 2 + t[:-2, :-2] + t[:-2, 2:] + t[2:, :-2] + t[2:, 2:]) / 16.0
VH[J0:J0 + M + 1, I0:I0 + M + 1] = np.maximum(v, -3.4)[J0:J0 + M + 1, I0:I0 + M + 1]
slope = np.hypot(*np.gradient(H, CELL))
sea = (~land)
sdist = np.full((M, M), 0.0); sdist = ndi.distance_transform_edt(~sea) * CELL
z = np.zeros((M, M), np.uint8)
z[dry & ((B == 2) | (B == 7) | (B == 4))] = 2
z[dry & (B == 8)] = 3
z[dry & (B == 6) & (h > 12)] = 5
z[dry & (h > 40)] = 8
z[dry & (B == 5)] = 6
z[dry & ((B == 1) | (sdist < 40)) & (z != 6)] = 1
Z[sl_] = z
head = bytes(raw[:8])
open(out + "/island_base.raw", "wb").write(head + np.clip(np.round(H * 2), -32768, 32767).astype("<i2").tobytes()
    + np.clip(np.round(VH * 20), -32768, 32767).astype("<i2").tobytes() + BB.tobytes() + Z.tobytes() + struct.pack("<I", 0))

meta = json.load(open(out + "/meta.json"))
def inbox(x, zz): return 1750 <= x < 2750 and 150 <= zz < 1150
for zid, nm in {1: "LITORAL", 2: "CAMPO", 3: "SEQUOIA", 5: "MONTANHA", 6: "NEVE", 8: "PICOS", 9: "VULCAO"}.items():
    old = meta["zones"][nm]
    keep = [q for q in old if not inbox(q[0], q[1])]
    want = len(old) - len(keep)
    ys, xs = np.where(z == zid)
    new = []
    for k in rng.permutation(len(xs)):
        if len(new) >= want: break
        px, pz = 1750 + xs[k] * CELL, 150 + ys[k] * CELL
        if all(np.hypot(px - q[0], pz - q[1]) > 70 for q in new):
            new.append([int(px), int(pz), 45 if nm in ("PICOS", "VULCAO") else 70])
    meta["zones"][nm] = keep + new

def land_at(lat, lon):                       # chão seco e plano mais perto de (lat, lon)
    ok = dry & (slope[sl_] < 0.5) & (h > 1.4) & (sdist > 10)
    ys, xs = np.where(ok)
    k = np.argmin((xs - lon * 5) ** 2 + (ys - lat * 5) ** 2)
    return int(1750 + xs[k] * CELL), int(150 + ys[k] * CELL)
for ob in meta["obelisks"]:
    if ob[0] == "Fjordur":
        lat, lon = {"Vermelho": (79.3, 96.3), "Verde": (17.7, 80.7), "Azul": (74.6, 7.4)}[ob[1]]
        ob[2], ob[3] = land_at(lat, lon)
# cavernas nos marcadores roxos do mapa
cv = {"Caverna 1": (30.3, 67.0), "Caverna 2": (83.5, 30.5), "Caverna 3": (4.5, 29.0), "Caverna Tek": (12.0, 72.0)}
moved = {}
for c in meta["caves_named"]:
    if c[0] == "Fjordur" and c[1] in cv:
        nx, nz = land_at(*cv[c[1]])
        moved[(c[2], c[3])] = (nx, nz)
        c[2], c[3] = nx, nz
for key in ("caves", "caves_tek"):
    for c in meta[key]:
        if (c[0], c[1]) in moved:
            c[0], c[1] = moved[(c[0], c[1])]
beach = (B == 1) & (h > 0.6) & (slope[sl_] < 0.35) & (sdist < 16)
ys, xs = np.where(beach)
regs = [r for r in meta["regions"] if r[0] != "Fjordur"]
for side, label in (("S", "Sul"), ("W", "Oeste"), ("N", "Norte"), ("E", "Leste")):
    sel = {"S": ys > np.percentile(ys, 70), "N": ys < np.percentile(ys, 30), "W": xs < np.percentile(xs, 30), "E": xs > np.percentile(xs, 70)}[side]
    sx, sy = xs[sel], ys[sel]
    order = np.argsort(sx if side in "SN" else sy)
    for t in range(3):
        k = order[int(len(order) * (t + 0.5) / 3)]
        regs.append(["Fjordur", "Zona %s %d" % (label, t + 1), int(1750 + sx[k] * CELL), int(150 + sy[k] * CELL)])
meta["regions"] = regs
meta["geo"]["Fjordur"] = [1750.0, 10.0, 150.0, 10.0]
for i in meta["islands"]:
    if i["name"] == "Fjordur":
        i.update(x=1750, z=150, w=1000.0, h=1000.0, volcanoes=[])
json.dump(meta, open(out + "/meta.json", "w"))

# mapa da tela: cola só a Fjordur
here = os.path.dirname(os.path.abspath(__file__))
assets = os.path.join(here, "..", "..", "assets", "map")
BC = np.array([(0.18,0.4,0.5),(0.91,0.86,0.66),(0.2,0.45,0.22),(0.3,0.55,0.32),(0.8,0.66,0.34),(0.95,0.97,1.0),(0.56,0.55,0.55),(0.42,0.66,0.28),(0.08,0.24,0.14),(0.3,0.27,0.28),(1.0,0.42,0.1)])
gy, gx = np.gradient(h, CELL)
col = BC[B] * np.clip(0.95 + (gx + gy) * 0.45, 0.55, 1.3)[..., None]
col[dry & autumn & (B == 4) & (noise(1.2) > 1.0)] = (0.78, 0.3, 0.14)        # árvores vermelhas/laranja
col[dry & (B == 2) & (noise(0.8) > 0.8)] = (0.07, 0.24, 0.13)                # pinheiros
col = np.where((B == 0)[..., None], np.where(land[..., None], (0.16, 0.55, 0.68), (0.06, 0.22, 0.34)), col)
mm = np.array(Image.open(assets + "/minimap.png").convert("RGB"))
ly = np.array(Image.open(assets + "/mapa_trancado.png").convert("RGBA"))
ps = (slice(J0 + 48, J0 + 48 + M), slice(I0 + 48, I0 + 48 + M))
mm[ps] = (np.clip(col, 0, 1) * 255).astype(np.uint8)
ly[ps] = np.where(land[..., None], (238, 196, 70, 255), (0, 0, 0, 0))
Image.fromarray(mm).save(assets + "/minimap.png", optimize=True)
Image.fromarray(ly).save(assets + "/mapa_trancado.png", optimize=True)
Image.fromarray(mm[ps]).save(out + "/fjordur_topo.png")
print("ok fjordur", int(dry.sum()), "celulas de terra")
