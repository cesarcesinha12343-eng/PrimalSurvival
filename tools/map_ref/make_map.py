"""Gera o MUNDO do jogo (4 ilhas + ilha central) a partir da imagem de referência dos 4 mapas.
Saída (pasta de destino): bio.png, zone.png, hgt.png (R=alto, G=baixo, em meio-metro + 8192), meta.json.
Uso: python3 make_map.py composite_4_mapas.png saida/ """
import sys, json, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from classify import classify
from classify118 import classify118
from classify_refs import classify_island, classify_fjordur, classify_valguero

CELL = 2.0
N = 1460
REFS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "refs")
ISLAND_W_M = 1000.0
# nome, caixa na imagem (x0,y0,x1,y1), cantos de corte (bordas coladas em outro mapa), posição no mundo (x,z em metros do canto sup. esq.)
GEO = {}
ISLANDS = [
    ("The Island", "island", (), (170, 110)),
    ("Fjordur", "fjordur", (), (1750, 150)),
    ("Valguero", "valguero", (), (170, 1560)),
    ("Ragnarok", "parch", (), (1750, 1500)),
]
REL = np.array([0, 1.5, 9, 9, 20, 52, 34, 7, 13, 70, 76], float)   # relevo alvo por bioma

def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def fbm(shape, rng, scales, amps):
    out = np.zeros(shape)
    for sc, am in zip(scales, amps):
        out += ndi.gaussian_filter(rng.standard_normal(shape), sc) * am * sc ** 0.9 * 0.55
    return out

def build_island(cls, rng, name_hint=""):
    """cls já na grade de células (2 m). Devolve altura, bioma e lista de vulcões."""
    rich = name_hint in ("The Island", "Valguero", "Ragnarok")
    land = cls != 0
    din = ndi.distance_transform_edt(land) * CELL
    dout = ndi.distance_transform_edt(~land) * CELL
    R = REL[cls] * land
    Rs = ndi.gaussian_filter(R, 14) / np.maximum(ndi.gaussian_filter(land.astype(float), 14), 1e-3)
    ramp = smoothstep(0, 70, din) * (0.55 + 0.45 * smoothstep(0, 220, din))
    h = Rs * ramp
    h += fbm(cls.shape, rng, (30, 12, 5), (0.9, 0.5, 0.25)) * (0.25 + Rs / 35.0) * ramp
    if rich:
        mt = ndi.binary_opening((cls == 5) | (cls == 6), iterations=1)
        if name_hint == "Valguero":
            mt &= (np.mgrid[0:cls.shape[0], 0:cls.shape[1]][0] < 0.40 * cls.shape[0])   # picos só no norte; o sudoeste é de mesas
        dm = ndi.distance_transform_edt(mt) * CELL
        mw = ndi.gaussian_filter(mt.astype(float), 5)
        n1 = fbm(cls.shape, rng, (38, 16, 7), (1.0, 0.6, 0.3))
        n1 = n1 / (np.abs(n1).max() + 1e-6)
        ridge = (1.0 - np.abs(n1)) ** 2
        core = smoothstep(0, 150, dm)
        h += mw * (14 + 66 * core * (0.3 + 0.7 * ridge)) * land * (1.0 if name_hint == "The Island" else 0.75)
    mesa_top = np.zeros(cls.shape, bool)
    if name_hint == "Valguero":
        # cânions de mesas (fotos 120/124/22/29): rocha cinza do oeste/sudoeste vira mesa em degraus com topo verde; vale laranja mais baixo
        Hh, Ww = cls.shape
        yy, xx = np.mgrid[0:Hh, 0:Ww]
        wmask = (xx < 0.60 * Ww) & (yy > 0.38 * Hh)
        h = np.where((cls == 4) & wmask & land, h * 0.35, h)
        mesa = ndi.gaussian_filter(((cls == 6) & wmask).astype(float), 2.2)
        mesa_n = smoothstep(0.22, 0.65, mesa)
        n2 = fbm(cls.shape, rng, (30, 12), (1.0, 0.5))
        raw = np.clip(mesa_n * 36 + n2 * 2.0, 0, None)
        step = 9.0
        q = np.floor(raw / step)
        fr = raw / step - q
        terr = (q + smoothstep(0.80, 1.0, fr)) * step
        h += terr * land
        mesa_top = land & wmask & (terr > 16)
    if name_hint == "Ragnarok":
        # deserto (fotos 88/113): dunas suaves e poucas mesas em degraus
        desert = (cls == 4) & land
        dn = fbm(cls.shape, rng, (70, 26, 10), (1.0, 0.5, 0.25))
        dn = dn / (np.abs(dn).max() + 1e-6)
        h += desert * (2.0 + 4.5 * (1.0 - np.abs(dn)) ** 2)
        n3 = fbm(cls.shape, rng, (110, 45), (1.0, 0.5))
        n3 = n3 / (np.abs(n3).max() + 1e-6)
        mmask = desert & (n3 > 0.55)
        mesa = ndi.gaussian_filter(mmask.astype(float), 2.4)
        mesa_n = smoothstep(0.30, 0.7, mesa)
        raw = mesa_n * 30
        stp = 10.0
        qq = np.floor(raw / stp)
        h += (qq + smoothstep(0.80, 1.0, raw / stp - qq)) * stp * land
    trench_zone = np.zeros(cls.shape, bool)
    if name_hint == "Ragnarok":
        # abismo do Wyvern (Dragonmalte Trench, fotos 43/90/74 a confirmar): vala funda e torta no deserto
        Hh_, Ww_ = cls.shape
        tt = np.linspace(0.0, 1.0, 400)
        px_ = (0.42 + 0.46 * tt) * Ww_
        py_ = (0.60 + 0.28 * tt + 0.035 * np.sin(tt * 11.0) + 0.02 * np.sin(tt * 27.0)) * Hh_
        pm = np.zeros(cls.shape, bool)
        pm[np.clip(py_.astype(int), 0, Hh_ - 1), np.clip(px_.astype(int), 0, Ww_ - 1)] = True
        dtr = ndi.distance_transform_edt(~pm) * CELL
        prof = 1.0 - smoothstep(13.0, 24.0, dtr)
        in_des = (cls == 4) & land
        trench_zone = in_des & (prof > 0.05)
        h = np.where(in_des & (prof > 0.0), np.maximum(h - 24.0 * prof, 2.5 + 0.0 * h), h)
    # vulcões: manchas grandes de vulcânico/lava
    volc = []
    lab, n = ndi.label((cls == 9) | (cls == 10))
    for i in range(1, n + 1):
        m = lab == i
        a = int(m.sum())
        if a < 260:
            continue
        cy, cx = ndi.center_of_mass(m)
        rad = float(np.sqrt(a / np.pi)) * CELL
        volc.append((cx, cy, rad))
    if name_hint == "Ragnarok":
        volc.append((0.68 * cls.shape[1], 0.37 * cls.shape[0], 130.0))   # Mount Gunners (cratera redonda do pergaminho, lat 39 lon 66)
    yy, xx = np.mgrid[0:cls.shape[0], 0:cls.shape[1]]
    glab, gn = ndi.label(cls == 6)
    peaks = []
    for i in range(1, gn + 1):
        mm_ = glab == i
        ar = int(mm_.sum())
        if ar < 90:
            continue
        py, px = ndi.center_of_mass(mm_)
        peaks.append((ar, px, py))
    peaks.sort(reverse=True)
    for k, (ar, px, py) in enumerate(peaks[:14] if not rich else []):
        rr_ = float(np.sqrt(ar / np.pi)) * CELL
        d = np.hypot(xx - px, yy - py) * CELL
        h += min(46.0, 14.0 + np.sqrt(ar) * 0.55) * np.exp(-(d / (1.25 * rr_)) ** 2) * land
        if name_hint == "The Island" and px > 0.55 * cls.shape[1] and py < 0.6 * cls.shape[0] and not any(v_[2] > 0 for v_ in volc[:0]):
            if not volc or True:
                pass
    if name_hint == "The Island" and peaks:
        tx_, ty_ = 0.85 * cls.shape[1], 0.30 * cls.shape[0]     # vulcão: lat 31, lon 84 da foto
        east = sorted(peaks, key=lambda p: np.hypot(p[1] - tx_, p[2] - ty_))
        if east:
            ar, px, py = east[0]
            volc.append((px, py, float(np.sqrt(ar / np.pi)) * CELL))
    crater = np.zeros(cls.shape, bool)
    lavam = np.zeros(cls.shape, bool)
    volc_zone = np.zeros(cls.shape, bool)
    for (cx, cy, rad) in volc:
        d = np.hypot(xx - cx, yy - cy) * CELL
        if name_hint in ("The Island", "Ragnarok"):
            rad = max(rad, 70.0)
            cone = (78 if name_hint == "The Island" else 100) * np.clip(1 - d / (rad * 1.5), 0, 1) ** 1.3          # cone inclinado
            wv = np.clip(1 - d / (rad * 1.6), 0, 1)
            h = np.where(land, h * (1 - 0.45 * wv) + cone, h)      # sobe o cone sem degrau na borda
            cr = rad * 0.32
            h -= np.where(land, 34 * np.exp(-(d / cr) ** 4), 0)           # cratera funda
            crater |= d < cr * 1.0
            lavam |= d < cr * 0.62
            volc_zone |= d < rad * 0.62
        else:
            h += 42 * np.exp(-(d / (rad * 1.1)) ** 2) * land
            h -= 16 * np.exp(-(d / max(rad * 0.28, 8)) ** 2) * land
    # litoral sempre baixo e suave
    h = np.where(land, np.maximum(h, 0.45 + 0.0 * h), h)
    h = np.where(land & (din < 18), np.minimum(h, 0.5 + din * 0.12 + 0.35 * (cls == 1)), h)
    # água: lagos rasos, mar com declive
    lake = (~land) & (dout < 0.0001)  # (nunca)
    sea_floor = -(0.6 + 2.4 * smoothstep(0, 160, dout))
    h = np.where(land, h, sea_floor)
    inland = np.zeros(cls.shape, bool)
    if rich:
        wl, wn = ndi.label(~land)
        border = set(np.unique(np.concatenate([wl[0], wl[-1], wl[:, 0], wl[:, -1]]))) - {0}
        inland = (~land) & ~np.isin(wl, list(border))
        dwi_in = ndi.distance_transform_edt(inland) * CELL
        bed = -(1.1 + 1.7 * smoothstep(0, 14, dwi_in) + 3.5 * smoothstep(20, 90, dwi_in))   # lago grande fica fundo
        h = np.where(inland, bed, h)
        dwi = ndi.distance_transform_edt(~inland) * CELL
        bank = land & (dwi < 10)
        h = np.where(bank, np.minimum(h, 0.45 + dwi * 0.22), h)
    bio = cls.copy()
    mask8 = (bio == 8)
    # bioma final por altura
    snow_h = 80 if rich else 50
    bio[land & (h > snow_h) & (bio != 9) & (bio != 10)] = 5
    bio[land & (h > 30) & (h <= snow_h) & ((bio == 2) | (bio == 7) | (bio == 4))] = 6
    if name_hint == "Ragnarok":
        bio[trench_zone & (h < 6.0)] = 6      # chão do abismo é rocha escura
    if name_hint == "Valguero":
        bio[mesa_top & (bio != 5)] = 7      # topo das mesas verde (campo)
    if rich:
        bio[volc_zone & land] = 9
        bio[crater & land] = 10 if False else 9
        bio[lavam & land] = 10
        bio[land & (dwi < 3.5) & (h < 3) & (bio != 5)] = 1
        if name_hint == "Valguero":
            il, inn = ndi.label(inland)
            if inn:
                big = il == (1 + int(np.argmax(ndi.sum(inland, il, range(1, inn + 1)))))
                cy = float(np.mean(np.where(big)[0]))
                dbig = ndi.distance_transform_edt(~big) * CELL
                bio[land & (dbig < 11) & (yy > cy) & (bio != 5) & (h < 6)] = 1     # faixa amarela (areia) ao sul do lago grande
    ocean = ~(land | inland)
    sea_dist = ndi.distance_transform_edt(~ocean) * CELL    # metros até o MAR (lagos e rios não contam)
    bio[land & (sea_dist < 12) & (h < 2.8) & (bio != 5)] = 1
    return h, bio, volc, din, dout, mask8

def main(src, outdir):
    os.makedirs(outdir, exist_ok=True)
    cls_all, _ = classify(src)
    cls_island = classify118(os.path.join(os.path.dirname(os.path.abspath(src)), "the_island_pergaminho.png"))
    rng = np.random.default_rng(2024)
    H = np.full((N, N), -3.0, np.float32)
    B = np.zeros((N, N), np.uint8)
    M8 = np.zeros((N, N), bool)
    Z = np.zeros((N, N), np.uint8)
    meta = {"islands": [], "N": N, "cell": CELL}
    allcells = {}
    for name, box, cuts, (wx, wz) in ISLANDS:
        if box == "parch":
            c = cls_island.copy()
        elif box == "island":
            c = classify_island(REFS + "/the_island.jpg")
        elif box == "fjordur":
            c = classify_fjordur(REFS + "/fjordur.jpg")
        else:
            c = classify_valguero(REFS + "/valguero.jpg")
        c_full_h, c_full_w = c.shape
        ys, xs = np.where(c != 0)
        bx0, bx1, by0, by1 = xs.min() - 6, xs.max() + 7, ys.min() - 6, ys.max() + 7
        c = c[max(by0, 0):by1, max(bx0, 0):bx1]
        scale = (ISLAND_W_M / CELL) / c.shape[1]
        nw, nh = int(round(c.shape[1] * scale)), int(round(c.shape[0] * scale))
        cs = np.asarray(Image.fromarray(c).resize((nw, nh), Image.NEAREST))
        cs = ndi.median_filter(cs, size=3)
        if name == "Ragnarok":
            _h, _w = cs.shape
            _yy, _xx = np.mgrid[0:_h, 0:_w]
            _desert = (ndi.gaussian_filter((cs == 4).astype(float), 16) > 0.33) & (_yy > 0.30 * _h) & ~ndi.binary_dilation(cs == 5, iterations=10)   # segue a borda marrom do desenho
            cs = np.where((cs == 6) & (_desert | ((_xx > 0.58 * _w) & (_yy > 0.30 * _h) & ~ndi.binary_dilation(cs == 5, iterations=10))), 4, cs).astype(np.uint8)
            _sn = ndi.binary_dilation(ndi.binary_closing(cs == 5, iterations=5), iterations=1) & (cs != 0) & (cs != 4) & (cs != 8)
            cs = np.where(_sn, 5, cs).astype(np.uint8)
            for _lt, _ln, _rc in ((31, 78, 24), (52, 50, 22)):      # lago da neve (lat 31) e lago do meio do deserto
                _cy, _cx = (_lt - 8) / 84.0 * _h, (_ln - 10) / 82.0 * _w
                cs = np.where((np.hypot(_xx - _cx, _yy - _cy) < _rc) & (cs != 0), 0, cs).astype(np.uint8)
            #    # a massa branca do norte-centro do desenho   # o marrom escuro do desenho no deserto é sombra, não rocha
        if name == "The Island":
            Hh, Ww = cs.shape
            yy_, xx_ = np.mgrid[0:Hh, 0:Ww]
            # Redwood = oval inteira no CENTRO (lat 38-58, lon 23-53 do ARK), inclinada como a bacia do desenho
            ex, ey = (38 - 10) / 82.0 * Ww, (49 - 8) / 84.0 * Hh
            ca, sa = np.cos(np.deg2rad(-22)), np.sin(np.deg2rad(-22))
            u = (xx_ - ex) * ca + (yy_ - ey) * sa
            w_ = -(xx_ - ex) * sa + (yy_ - ey) * ca
            _nz = fbm(cs.shape, rng, (46, 18), (1.0, 0.5))
            _nz = _nz / (np.abs(_nz).max() + 1e-6)
            oval = ((u / (15.5 / 82.0 * Ww)) ** 2 + (w_ / (10.5 / 84.0 * Hh)) ** 2 + 0.32 * _nz) < 1.0     # borda irregular, não oval perfeito
            basin = oval & ((cs == 2) | (cs == 4) | (cs == 7))
            ring = (ndi.distance_transform_edt(~oval) < max(8, int(0.05 * Ww))) & ~oval & ((cs == 2) | (cs == 7) | (cs == 4))
            cs = np.where(basin, 8, cs).astype(np.uint8)       # chão marrom morto da Redwood (montanhas e água dentro dela ficam)
            cs = np.where(ring, 3, cs).astype(np.uint8)        # mata escura em volta (bioma 3, só aqui)
        h, bio, volc, din, dout, m8 = build_island(cs, rng, name)
        cx0, cz0 = int(wx / CELL), int(wz / CELL)
        sl = (slice(cz0, cz0 + nh), slice(cx0, cx0 + nw))
        H[sl] = h
        B[sl] = bio
        M8[sl] = m8
        # lat/lon do ARK (0 a 100) -> metros do nosso mundo
        bxc, byc = max(bx0, 0), max(by0, 0)
        if box == "parch":
            pxa, pxb = 17.5, 10.05           # grade do pergaminho: lon 10 em x=118, 10,05 px por unidade
            pza, pzb = 119 - 10 * 9.96, 9.96   # lat 10 em y=119
            qx0, qy0 = 0, 0
        else:
            pxa, pxb = 0.0, c_full_w / 100.0      # a foto inteira vai de 0 a 100
            pza, pzb = 0.0, c_full_h / 100.0
        gx_ = wx + (pxa - bxc) * scale * CELL
        gxs = pxb * scale * CELL
        gz_ = wz + (pza - byc) * scale * CELL
        gzs = pzb * scale * CELL
        GEO[name] = (gx_, gxs, gz_, gzs)
        meta["islands"].append({"name": name, "x": wx, "z": wz, "w": nw * CELL, "h": nh * CELL, "volcanoes": [[float(wx + vx * CELL), float(wz + vy * CELL), float(r)] for (vx, vy, r) in volc]})
        allcells[name] = (cx0, cz0, nw, nh)
    # ilha central (a da Indominus)
    cxm, czm = 1460.0, 1320.0
    yy, xx = np.mgrid[0:N, 0:N]
    d = np.hypot(xx * CELL - cxm, yy * CELL - czm)
    ang = np.arctan2(yy * CELL - czm, xx * CELL - cxm)
    rr = 150 + 22 * np.sin(ang * 3 + 1.0) + 12 * np.sin(ang * 7)
    isl = d < rr
    dd = ndi.distance_transform_edt(isl) * CELL
    hc = np.where(isl, np.minimum(dd * 0.18, 5.0) + 9 * smoothstep(0, 110, dd) + 6 * np.exp(-(d / 60) ** 2) + fbm((N, N), rng, (8,), (0.6,)), -3.0)
    H = np.where(isl, hc, H).astype(np.float32)
    bc = np.where(isl, np.where(dd < 12, 1, np.where(d < 60, 6, 2)), 0).astype(np.uint8)
    B = np.where(isl, bc, B).astype(np.uint8)
    # inclinação para zonas
    gy, gx = np.gradient(H, CELL)
    slope = np.hypot(gx, gy)
    land = H > 0.0
    sea_dist = ndi.distance_transform_edt(land) * CELL
    land_dist = ndi.distance_transform_edt(~land) * CELL
    Z = np.zeros((N, N), np.uint8)
    Z[land & (B == 2) | (B == 7)] = 2
    Z[land & ((B == 6) | (B == 4)) & (H > 12)] = 5
    Z[land & (B == 4) & (H <= 12)] = 2
    Z[land & M8] = 3
    Z[land & (B == 3)] = 3      # mata escura em volta da Redwood = zona SEQUOIA
    Z[land & (H > 40) & (B != 5) & (B != 9) & (B != 10)] = 8
    Z[land & (B == 5)] = 6
    Z[land & ((B == 9) | (B == 10))] = 9
    Z[land & ((B == 1) | (sea_dist < 40)) & (Z != 6) & (Z != 9)] = 1
    Z[~land] = 0
    # zonas -> círculos de nascimento
    names = {1: "LITORAL", 2: "CAMPO", 3: "SEQUOIA", 4: "PANTANO", 5: "MONTANHA", 6: "NEVE", 8: "PICOS", 9: "VULCAO"}
    zones = {}
    for zid, nm in names.items():
        ys, xs = np.where(Z == zid)
        pts = []
        if len(xs):
            idx = rng.permutation(len(xs))
            spacing = 90.0
            for k in idx[:6000]:
                p = (xs[k] * CELL, ys[k] * CELL)
                if all(np.hypot(p[0] - q[0], p[1] - q[1]) > spacing for q in pts):
                    pts.append(p)
                if len(pts) >= 28:
                    break
        zones[nm] = [[round(px), round(pz), 70 if nm not in ("PICOS", "VULCAO") else 45] for (px, pz) in pts]
    # cavernas: em montanha/picos, longe da costa, 3 por ilha (+1 tek na Ragnarok e Fjordur)
    caves, tek = [], []
    for name, (cx0, cz0, nw, nh) in allcells.items():
        sub = (slice(cz0, cz0 + nh), slice(cx0, cx0 + nw))
        zz = Z[sub]
        ok = ((zz == 5) | (zz == 8)) & (slope[sub] < 0.7) & (sea_dist[sub] > 60)
        ys, xs = np.where(ok)
        picked = []
        for k in rng.permutation(len(xs)):
            p = ((xs[k] + cx0) * CELL, (ys[k] + cz0) * CELL)
            if all(np.hypot(p[0] - q[0], p[1] - q[1]) > 150 for q in picked):
                picked.append(p)
            if len(picked) >= 4:
                break
        caves += [[round(p[0]), round(p[1]), 25] for p in picked[:3]]
        if name in ("Fjordur", "Ragnarok", "Valguero", "The Island") and len(picked) > 3:
            tek.append([round(picked[3][0]), round(picked[3][1]), 25])
    def ll(name, lat, lon):
        gx_, gxs, gz_, gzs = GEO[name]
        return gx_ + gxs * lon, gz_ + gzs * lat
    def nearest_land(x, z, rmax=260.0):
        ci, cj = int(x / CELL), int(z / CELL)
        best, bd = None, 1e9
        R = int(rmax / CELL)
        for dj in range(-R, R + 1, 2):
            for di in range(-R, R + 1, 2):
                i, j = ci + di, cj + dj
                if 0 <= i < N and 0 <= j < N and H[j, i] > 1.8 and slope[j, i] < 0.6 and sea_dist[j, i] > 10:
                    d = (di * di + dj * dj)
                    if d < bd:
                        bd, best = d, (i * CELL, j * CELL)
        return best if best else (x, z)
    OB = {"The Island": [("Vermelho", 79.8, 17.4), ("Verde", 59.0, 72.3), ("Azul", 25.5, 25.6)],
          "Ragnarok": [("Vermelho", 35.0, 85.7), ("Verde", 57.0, 38.2), ("Azul", 18.1, 17.3)],
          "Valguero": [("Vermelho", 76.1, 17.1), ("Verde", 48.8, 76.1), ("Azul", 9.3, 17.3)],
          "Fjordur": [("Vermelho", 79.3, 96.3), ("Verde", 17.7, 80.7), ("Azul", 74.6, 7.4)]}
    obelisks = []
    for isl, lst in OB.items():
        for (cor, lat, lon) in lst:
            x, z = ll(isl, lat, lon)
            x, z = nearest_land(x, z)
            obelisks.append([isl, cor, round(x), round(z)])
    meta["obelisks"] = obelisks
    # cavernas reais da The Island (nome, lat, lon): artefatos e chefes entram depois
    CV = [("Caverna do Meio (Pântano)", 39.5, 45.9), ("Caverna do Céu (Noroeste)", 19.5, 18.3), ("Caverna do Caçador (Sul Inferior)", 83.5, 56.0),
          ("Caverna da Neve", 29.1, 31.8), ("Cavernas da Esperança Perdida", 45.9, 88.9), ("Cavernas da Fé Perdida", 53.7, 10.4),
          ("Caverna Nordeste", 14.7, 85.4), ("Caverna de Lava", 70.6, 86.1), ("Caverna do Brejo", 62.7, 37.3), ("Caverna Sul Superior", 68.2, 56.2)]
    named = []
    caves = []
    for nm, lat, lon in CV:
        x, z = ll("The Island", lat, lon)
        x, z = nearest_land(x, z, 320.0)
        named.append(["The Island", nm, round(x), round(z)])
        caves.append([round(x), round(z), 25])
    tx, tz = nearest_land(*ll("The Island", 43.1, 39.1), 320.0)
    tek = [[round(tx), round(tz), 25]]
    named.append(["The Island", "Caverna Tek", round(tx), round(tz)])
    for name, (cx0, cz0, nw, nh) in allcells.items():
        if name == "The Island":
            continue
        sub = (slice(cz0, cz0 + nh), slice(cx0, cx0 + nw))
        ok = ((Z[sub] == 5) | (Z[sub] == 8)) & (slope[sub] < 0.7) & (sea_dist[sub] > 60)
        ys, xs = np.where(ok)
        picked = []
        for k in rng.permutation(len(xs)):
            p = ((xs[k] + cx0) * CELL, (ys[k] + cz0) * CELL)
            if all(np.hypot(p[0] - q[0], p[1] - q[1]) > 150 for q in picked):
                picked.append(p)
            if len(picked) >= 4:
                break
        for i, p in enumerate(picked[:3]):
            caves.append([round(p[0]), round(p[1]), 25])
            named.append([name, "Caverna %d" % (i + 1), round(p[0]), round(p[1])])
        if len(picked) > 3:
            tek.append([round(picked[3][0]), round(picked[3][1]), 25])
            named.append([name, "Caverna Tek", round(picked[3][0]), round(picked[3][1])])
    meta["caves"] = caves
    meta["caves_tek"] = tek
    meta["caves_named"] = named
    # regiões para renascer: 3 praias em cada lado (Sul, Oeste, Norte, Leste) de cada ilha
    regions = []
    for name, (cx0, cz0, nw, nh) in allcells.items():
        sub = (slice(cz0, cz0 + nh), slice(cx0, cx0 + nw))
        beach = (B[sub] == 1) & (H[sub] > 0.6) & (slope[sub] < 0.35) & (sea_dist[sub] < 16)
        ys, xs = np.where(beach)
        if len(xs) == 0:
            continue
        for side, label in (("S", "Sul"), ("W", "Oeste"), ("N", "Norte"), ("E", "Leste")):
            if side == "S": sel = ys > np.percentile(ys, 70)
            elif side == "N": sel = ys < np.percentile(ys, 30)
            elif side == "W": sel = xs < np.percentile(xs, 30)
            else: sel = xs > np.percentile(xs, 70)
            sx, sy = xs[sel], ys[sel]
            if len(sx) < 3:
                continue
            key = sx if side in ("S", "N") else sy
            order = np.argsort(key)
            for t in range(3):
                idx = order[int(len(order) * (t + 0.5) / 3.0)]
                regions.append([name, "Zona %s %d" % (label, t + 1), round((sx[idx] + cx0) * CELL), round((sy[idx] + cz0) * CELL)])
    meta["regions"] = regions
    meta["geo"] = {k: [float(a) for a in v] for k, v in GEO.items()}
    meta["zones"] = zones
    meta["caves"] = caves
    meta["caves_tek"] = tek
    # ponto de nascer: praia ao sul da The Island
    cx0, cz0, nw, nh = allcells["The Island"]
    best = None
    for zi in range(cz0 + nh - 1, cz0, -1):
        for xi in range(cx0 + nw // 2 - 120, cx0 + nw // 2 + 120, 2):
            if B[zi, xi] == 1 and H[zi, xi] > 0.6 and slope[zi, xi] < 0.25 and land_dist[zi, xi] == 0 and sea_dist[zi, xi] < 14:
                best = (xi * CELL, zi * CELL)
                break
        if best:
            break
    meta["spawn"] = [float(best[0]), float(best[1])] if best else [900.0, 800.0]
    meta["center_islet"] = [cxm, czm, 150.0]
    # vértices suavizados (igual ao jogo fazia no carregamento, agora já assado para abrir rápido)
    Hp = np.pad(H, 1, mode="edge")
    VN = N + 1
    vh = np.zeros((VN, VN), np.float32)
    ci = np.clip(np.arange(VN), 0, N - 1)
    cim = np.clip(np.arange(VN) - 1, 0, N - 1)
    vh = (H[np.ix_(cim, cim)] + H[np.ix_(cim, ci)] + H[np.ix_(ci, cim)] + H[np.ix_(ci, ci)]) * 0.25
    for _ in range(2):
        t = vh.copy()
        vh[1:-1, 1:-1] = (t[1:-1, 1:-1] * 4 + (t[1:-1, :-2] + t[1:-1, 2:] + t[:-2, 1:-1] + t[2:, 1:-1]) * 2 + t[:-2, :-2] + t[:-2, 2:] + t[2:, :-2] + t[2:, 2:]) / 16.0
    vh = np.maximum(vh, -3.4).astype(np.float32)
    import struct
    hg = np.clip(np.round(H * 2.0), -32768, 32767).astype("<i2")
    vq = np.clip(np.round(vh * 20.0), -32768, 32767).astype("<i2")
    raw = b"ISL2" + struct.pack("<I", N) + hg.tobytes() + vq.tobytes() + B.tobytes() + Z.tobytes() + struct.pack("<I", 0)
    open(os.path.join(outdir, "island_base.raw"), "wb").write(raw)
    Image.fromarray(B).save(os.path.join(outdir, "bio.png"))
    Image.fromarray(Z).save(os.path.join(outdir, "zone.png"))
    q = np.clip(np.round(H * 2.0).astype(np.int32) + 8192, 0, 16383)
    rgb = np.zeros((N, N, 3), np.uint8)
    rgb[..., 0] = q >> 8
    rgb[..., 1] = q & 255
    Image.fromarray(rgb).save(os.path.join(outdir, "hgt.png"))
    json.dump(meta, open(os.path.join(outdir, "meta.json"), "w"))
    # minimapa já pronto (o jogo antes montava pixel por pixel e demorava)
    BC = np.array([(0.18, 0.4, 0.5), (0.95, 0.85, 0.58), (0.34, 0.7, 0.24), (0.13, 0.36, 0.17), (0.78, 0.68, 0.42), (0.97, 0.98, 1.0), (0.5, 0.5, 0.52), (0.45, 0.78, 0.26), (0.46, 0.28, 0.15), (0.82, 0.3, 0.08), (1.0, 0.55, 0.08)])   # 3 mata escura, 4 planalto/deserto, 5 neve, 6 pedra CINZA, 8 REDWOOD MARROM, 9/10 vulcão LARANJA
    Hq = np.round(H * 2.0) / 2.0
    colm = BC[B]
    _yy, _xx = np.mgrid[0:N, 0:N]
    colm = np.where(((B == 4) & (_xx >= N // 2) & (_yy >= N // 2))[..., None], np.array([0.84, 0.5, 0.26]), colm)   # deserto laranja da Ragnarok
    shm = (0.85 + np.clip(Hq / 40.0, 0, 0.3))[..., None]
    seac = np.array([0.1, 0.32, 0.45])[None, None, :] * (1 - np.clip(-Hq / 8.0, 0, 1))[..., None] + np.array([0.03, 0.12, 0.2])[None, None, :] * np.clip(-Hq / 8.0, 0, 1)[..., None]
    colm = np.where((B == 0)[..., None], seac, colm * shm)
    PAD = 48
    mm = np.full((N + 2 * PAD, N + 2 * PAD, 3), np.array([0.03, 0.12, 0.2]))
    mm[PAD:PAD + N, PAD:PAD + N] = colm
    MAPDIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "map")
    os.makedirs(MAPDIR, exist_ok=True)
    Image.fromarray((np.clip(mm, 0, 1) * 255).astype(np.uint8)).save(os.path.join(MAPDIR, "minimap.png"), optimize=True)
    # silhueta amarela (ilhas ainda não descobertas aparecem só com o formato)
    PADY = 48
    ly = np.zeros((N + 2 * PADY, N + 2 * PADY, 4), np.uint8)
    landm = H > 0.0
    ly[PADY:PADY + N, PADY:PADY + N, 0] = np.where(landm, 238, 0)
    ly[PADY:PADY + N, PADY:PADY + N, 1] = np.where(landm, 196, 0)
    ly[PADY:PADY + N, PADY:PADY + N, 2] = np.where(landm, 70, 0)
    ly[PADY:PADY + N, PADY:PADY + N, 3] = np.where(landm, 255, 0)
    Image.fromarray(ly, "RGBA").save(os.path.join(MAPDIR, "mapa_trancado.png"), optimize=True)
    # pré-visualização
    pal = np.array([(20, 70, 140), (240, 220, 150), (60, 150, 60), (80, 120, 90), (200, 170, 80), (250, 250, 255), (140, 140, 145), (130, 200, 70), (20, 90, 40), (60, 55, 60), (255, 110, 20)], np.uint8)
    col = pal[B].astype(float)
    shade = np.clip(0.75 + 0.5 * (gx - gy) * 0.8, 0.45, 1.3)[..., None]
    col = np.where((H > 0)[..., None], col * shade, col)
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((900, 900)).save(os.path.join(outdir, "preview.png"))
    print("ok", {k: len(v) for k, v in zones.items()}, "cavernas", len(caves), "spawn", meta["spawn"])

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

# A Fjordur é desenhada à parte (fjordur.py). Roda sempre aqui para ninguém apagar sem querer.
if __name__ == "__main__":
    import subprocess
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "fjordur.py"), sys.argv[2]], check=True)
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "rough.py"), sys.argv[2]], check=True)
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "paisagens.py"), sys.argv[2]], check=True)
