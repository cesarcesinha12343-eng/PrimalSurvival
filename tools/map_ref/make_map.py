"""Gera o MUNDO do jogo (4 ilhas + ilha central) a partir da imagem de referência dos 4 mapas.
Saída (pasta de destino): bio.png, zone.png, hgt.png (R=alto, G=baixo, em meio-metro + 8192), meta.json.
Uso: python3 make_map.py composite_4_mapas.png saida/ """
import sys, json, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from classify import classify
from classify118 import classify118

CELL = 2.0
N = 1460
ISLAND_W_M = 1000.0
# nome, caixa na imagem (x0,y0,x1,y1), cantos de corte (bordas coladas em outro mapa), posição no mundo (x,z em metros do canto sup. esq.)
ISLANDS = [
    ("The Island", None, (), (170, 110)),
    ("Fjordur", (610, 0, 1200, 445), ("l", "b"), (1750, 150)),
    ("Valguero", (0, 445, 610, 960), ("r", "t"), (170, 1590)),
    ("Ragnarok", (610, 445, 1200, 960), ("l", "t"), (1750, 1520)),
]
REL = np.array([0, 1.5, 9, 3.5, 20, 52, 34, 7, 13, 70, 76], float)   # relevo alvo por bioma

def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def fbm(shape, rng, scales, amps):
    out = np.zeros(shape)
    for sc, am in zip(scales, amps):
        out += ndi.gaussian_filter(rng.standard_normal(shape), sc) * am * sc ** 0.9 * 0.55
    return out

def build_island(cls, rng):
    """cls já na grade de células (2 m). Devolve altura, bioma e lista de vulcões."""
    land = cls != 0
    din = ndi.distance_transform_edt(land) * CELL
    dout = ndi.distance_transform_edt(~land) * CELL
    R = REL[cls] * land
    Rs = ndi.gaussian_filter(R, 14) / np.maximum(ndi.gaussian_filter(land.astype(float), 14), 1e-3)
    ramp = smoothstep(0, 70, din) * (0.55 + 0.45 * smoothstep(0, 220, din))
    h = Rs * ramp
    h += fbm(cls.shape, rng, (30, 12, 5), (0.9, 0.5, 0.25)) * (0.25 + Rs / 35.0) * ramp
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
    yy, xx = np.mgrid[0:cls.shape[0], 0:cls.shape[1]]
    for (cx, cy, rad) in volc:
        d = np.hypot(xx - cx, yy - cy) * CELL
        h += 42 * np.exp(-(d / (rad * 1.1)) ** 2) * land
        h -= 16 * np.exp(-(d / max(rad * 0.28, 8)) ** 2) * land
    # litoral sempre baixo e suave
    h = np.where(land, np.maximum(h, 0.45 + 0.0 * h), h)
    h = np.where(land & (din < 18), np.minimum(h, 0.5 + din * 0.12 + 0.35 * (cls == 1)), h)
    # água: lagos rasos, mar com declive
    lake = (~land) & (dout < 0.0001)  # (nunca)
    sea_floor = -(0.6 + 2.4 * smoothstep(0, 160, dout))
    h = np.where(land, h, sea_floor)
    bio = cls.copy()
    # bioma final por altura
    bio[land & (h > 50) & (bio != 9) & (bio != 10)] = 5
    bio[land & (h > 30) & (h <= 50) & ((bio == 2) | (bio == 7) | (bio == 4))] = 6
    sea_dist = ndi.distance_transform_edt(~land) * CELL
    bio[land & (sea_dist < 12) & (h < 2.8) & (bio != 5)] = 1
    return h, bio, volc, din, dout

def main(src, outdir):
    os.makedirs(outdir, exist_ok=True)
    cls_all, _ = classify(src)
    cls_island = classify118(os.path.join(os.path.dirname(os.path.abspath(src)), "the_island_pergaminho.png"))
    rng = np.random.default_rng(2024)
    H = np.full((N, N), -3.0, np.float32)
    B = np.zeros((N, N), np.uint8)
    Z = np.zeros((N, N), np.uint8)
    meta = {"islands": [], "N": N, "cell": CELL}
    allcells = {}
    for name, box, cuts, (wx, wz) in ISLANDS:
        if box is None:
            c = cls_island.copy()
        else:
            x0, y0, x1, y1 = box
            c = cls_all[y0:y1, x0:x1].copy()
        # bordas coladas em outro mapa: a terra some aos poucos com uma costa irregular (ruído), sem corte reto
        hh, ww = c.shape
        dcut = np.full((hh, ww), 9999.0)
        yy0, xx0 = np.mgrid[0:hh, 0:ww]
        if "r" in cuts: dcut = np.minimum(dcut, ww - 1 - xx0)
        if "l" in cuts: dcut = np.minimum(dcut, xx0)
        if "b" in cuts: dcut = np.minimum(dcut, hh - 1 - yy0)
        if "t" in cuts: dcut = np.minimum(dcut, yy0)
        nz = ndi.gaussian_filter(rng.standard_normal((hh, ww)), 9)
        nz = (nz - nz.min()) / (nz.max() - nz.min())
        keep = smoothstep(4, 70, dcut) > (0.15 + 0.7 * nz) * 0.9
        c[~keep] = 0
        ys, xs = np.where(c != 0)
        bx0, bx1, by0, by1 = xs.min() - 6, xs.max() + 7, ys.min() - 6, ys.max() + 7
        c = c[max(by0, 0):by1, max(bx0, 0):bx1]
        scale = (ISLAND_W_M / CELL) / c.shape[1]
        nw, nh = int(round(c.shape[1] * scale)), int(round(c.shape[0] * scale))
        cs = np.asarray(Image.fromarray(c).resize((nw, nh), Image.NEAREST))
        cs = ndi.median_filter(cs, size=3)
        h, bio, volc, din, dout = build_island(cs, rng)
        cx0, cz0 = int(wx / CELL), int(wz / CELL)
        sl = (slice(cz0, cz0 + nh), slice(cx0, cx0 + nw))
        H[sl] = h
        B[sl] = bio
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
    Z[land & (B == 8)] = 3
    Z[land & (B == 3)] = 4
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
    BC = np.array([(0.18, 0.4, 0.5), (0.95, 0.85, 0.58), (0.34, 0.7, 0.24), (0.3, 0.55, 0.32), (0.76, 0.72, 0.32), (0.95, 0.97, 1.0), (0.56, 0.55, 0.58), (0.45, 0.78, 0.26), (0.22, 0.5, 0.22), (0.3, 0.27, 0.28), (1.0, 0.42, 0.1)])
    Hq = np.round(H * 2.0) / 2.0
    colm = BC[B]
    shm = (0.85 + np.clip(Hq / 40.0, 0, 0.3))[..., None]
    seac = np.array([0.1, 0.32, 0.45])[None, None, :] * (1 - np.clip(-Hq / 8.0, 0, 1))[..., None] + np.array([0.03, 0.12, 0.2])[None, None, :] * np.clip(-Hq / 8.0, 0, 1)[..., None]
    colm = np.where((B == 0)[..., None], seac, colm * shm)
    PAD = 48
    mm = np.full((N + 2 * PAD, N + 2 * PAD, 3), np.array([0.03, 0.12, 0.2]))
    mm[PAD:PAD + N, PAD:PAD + N] = colm
    os.makedirs("/tmp/ps/assets/map", exist_ok=True)
    Image.fromarray((np.clip(mm, 0, 1) * 255).astype(np.uint8)).save("/tmp/ps/assets/map/minimap.png", optimize=True)
    # silhueta amarela (ilhas ainda não descobertas aparecem só com o formato)
    PADY = 48
    ly = np.zeros((N + 2 * PADY, N + 2 * PADY, 4), np.uint8)
    landm = H > 0.0
    ly[PADY:PADY + N, PADY:PADY + N, 0] = np.where(landm, 238, 0)
    ly[PADY:PADY + N, PADY:PADY + N, 1] = np.where(landm, 196, 0)
    ly[PADY:PADY + N, PADY:PADY + N, 2] = np.where(landm, 70, 0)
    ly[PADY:PADY + N, PADY:PADY + N, 3] = np.where(landm, 255, 0)
    Image.fromarray(ly, "RGBA").save("/tmp/ps/assets/map/mapa_trancado.png", optimize=True)
    # pré-visualização
    pal = np.array([(20, 70, 140), (240, 220, 150), (60, 150, 60), (80, 120, 90), (200, 170, 80), (250, 250, 255), (140, 140, 145), (130, 200, 70), (20, 90, 40), (60, 55, 60), (255, 110, 20)], np.uint8)
    col = pal[B].astype(float)
    shade = np.clip(0.75 + 0.5 * (gx - gy) * 0.8, 0.45, 1.3)[..., None]
    col = np.where((H > 0)[..., None], col * shade, col)
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8)).resize((900, 900)).save(os.path.join(outdir, "preview.png"))
    print("ok", {k: len(v) for k, v in zones.items()}, "cavernas", len(caves), "spawn", meta["spawn"])

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
