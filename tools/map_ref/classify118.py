"""Classifica o mapa de pergaminho da The Island (foto 118) em biomas do jogo.
Oceano = papel bege ligado à borda (a tinta preta da costa fecha o desenho); terra = o resto, colorido pelos tons."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

def classify118(path):
    im = Image.open(path).convert("RGB")
    hsv = np.asarray(im.convert("HSV")).astype(float) / 255.0
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    H, W = h.shape
    paper = (h >= 0.06) & (h <= 0.17) & (s >= 0.06) & (s <= 0.34) & (v >= 0.74)
    ink = v < 0.50
    ink = ndi.binary_closing(ink, iterations=1)
    p = paper & ~ink
    p = ndi.binary_closing(p, structure=np.ones((3, 3)), iterations=1)   # apaga as linhas da grade
    p = ndi.binary_opening(p, iterations=1)
    lab, n = ndi.label(p)
    # oceano: o maior componente de papel que encosta na borda do mapa desenhado
    ocean = np.zeros((H, W), bool)
    edge = np.unique(np.concatenate([lab[110, 120:910], lab[905, 120:910], lab[110:910, 120], lab[110:910, 905]]))
    for i in edge:
        if i == 0:
            continue
        ocean |= lab == i
    land = ~ocean
    box = np.zeros((H, W), bool)
    box[105:915, 115:915] = True
    land &= box
    land = ndi.binary_opening(land, iterations=1)
    ll, ln = ndi.label(land)
    sz = ndi.sum(np.ones_like(ll), ll, index=np.arange(1, ln + 1))
    for i, a in enumerate(sz, start=1):
        if a < 120:
            land[ll == i] = False
    # buracos pequenos (rios desenhados, manchas) viram terra
    wl, wn = ndi.label(~land)
    ws = ndi.sum(np.ones_like(wl), wl, index=np.arange(1, wn + 1))
    for i, a in enumerate(ws, start=1):
        if a < 200 and not (wl[0:2] == i).any():
            land[wl == i] = True
    cls = np.zeros((H, W), np.uint8)
    sat, val, hue = s, v, h
    c = np.full((H, W), 6, np.uint8)
    c[(hue >= 0.02) & (hue < 0.125) & (sat >= 0.16) & (val >= 0.62)] = 4          # marrom claro = planalto
    c[(hue >= 0.02) & (hue < 0.125) & (sat >= 0.16) & (val < 0.62)] = 6           # marrom escuro = rochedo
    c[(hue >= 0.09) & (hue < 0.125) & (sat >= 0.30) & (val < 0.55)] = 8          # marrom-oliva escuro = mata fechada
    c[(hue >= 0.125) & (hue < 0.20) & (sat >= 0.30) & (val < 0.55)] = 8
    c[(hue >= 0.125) & (hue < 0.20) & (sat >= 0.30) & (val >= 0.55)] = 7
    c[(hue >= 0.20) & (hue < 0.46) & (sat > 0.22) & (val >= 0.48)] = 2          # verde
    c[(hue >= 0.20) & (hue < 0.46) & (sat > 0.22) & (val < 0.48)] = 8           # verde escuro = sequoias
    c[(sat < 0.16) & (val >= 0.30) & (val <= 0.74)] = 6                          # cinza/lilás
    c[(sat < 0.16) & (val > 0.76)] = 5                                           # branco = neve
    c[(sat < 0.16) & (val > 0.62) & (val <= 0.76)] = 5                           # cinza-claro/lilás do desenho = neve (parte alta das montanhas do norte)
    c[~land] = 0
    oh = np.stack([ndi.gaussian_filter((c == k).astype(np.float32), 2.2) for k in range(11)])
    c = oh.argmax(0).astype(np.uint8)
    c[~land] = 0
    c[(c == 9)] = 6
    return c

if __name__ == "__main__":
    import sys
    from classify import PALETTE
    c = classify118(sys.argv[1])
    Image.fromarray(PALETTE[c]).save(sys.argv[2])
    print({int(k): int(v) for k, v in zip(*np.unique(c, return_counts=True))})
