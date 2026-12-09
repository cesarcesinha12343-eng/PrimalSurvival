"""Classifica a imagem de referência dos 4 mapas em biomas do jogo (0 mar, 1 praia, 2 floresta, 3 pântano, 4 planalto,
5 neve, 6 rochedo, 7 campo, 8 sequoias, 9 vulcânico, 10 lava). Usado por make_map.py."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

# caixas (x0,y0,x1,y1) com NOMES/LOGOS/BÚSSOLA/NUVENS por cima do mapa: o conteúdo é refeito pelo vizinho mais próximo
LABELS = [(195, 125, 475, 255), (795, 165, 1015, 280), (210, 560, 445, 685), (800, 575, 1040, 695)]
NOT_LAND = [(1075, 5, 1200, 130), (0, 0, 95, 160), (0, 400, 70, 470), (0, 760, 70, 960), (930, 870, 1200, 960), (0, 130, 40, 175)]
SPLIT_X, SPLIT_Y = 610, 445      # divisão entre os 4 mapas

def classify(path):
    im = Image.open(path).convert("RGB")
    import cv2
    arr = np.asarray(im).copy()
    mask = np.zeros(arr.shape[:2], np.uint8)
    for (x0, y0, x1, y1) in LABELS:
        mask[y0:y1, x0:x1] = 255
    arr = cv2.inpaint(arr, mask, 7, cv2.INPAINT_TELEA)    # apaga nomes e logos refazendo o fundo
    im = Image.fromarray(arr)
    hsv = np.asarray(im.convert("HSV")).astype(float) / 255.0
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    H, W = h.shape
    cls = np.full((H, W), 2, np.uint8)
    water = ((h >= 0.46) & (h < 0.56) & (s >= 0.60)) | ((h >= 0.56) & (h <= 0.70) & (s >= 0.72))
    bluish = (h >= 0.46) & (h <= 0.70) & ~water
    snow = (s < 0.20) & (v > 0.72)
    lava = ((h < 0.07) | (h > 0.95)) & (s > 0.6) & (v > 0.62)
    rock = (s < 0.30) & (v >= 0.26) & (v <= 0.72)
    volc = (s < 0.55) & (v < 0.26)
    orange = (h >= 0.03) & (h < 0.125) & (s >= 0.32)
    sand = (h >= 0.125) & (h < 0.21) & (v > 0.62) & (s < 0.55)
    green = (h >= 0.21) & (h < 0.46)
    cls[green & (v < 0.30)] = 8          # mata bem escura = sequoias
    cls[green & (v >= 0.30) & (v < 0.60)] = 2
    cls[green & (v >= 0.60)] = 7
    cls[green & (h > 0.33) & (v >= 0.30) & (v < 0.55)] = 3   # verde azulado = pântano
    cls[orange] = 4
    cls[bluish & (v >= 0.42)] = 6
    cls[bluish & (v < 0.42)] = 2
    cls[sand] = 1
    cls[rock] = 6
    # escuro sem lava por perto é só sombra: vira rochedo/mata; vulcânico só junto da lava
    near_lava = ndi.binary_dilation(lava, iterations=40)
    cls[volc] = np.where(green[volc], 8, 6)
    cls[volc & near_lava] = 9
    cls[lava] = 10
    cls[snow] = 5
    cls[water] = 0
    for (x0, y0, x1, y1) in NOT_LAND:
        cls[y0:y1, x0:x1] = 0
    # limpeza de ruído: mediana 3x3 por classe majoritária
    # nomes/logos: preenche com manchas dos biomas vizinhos (mesma proporção do entorno), sem riscos
    rng = np.random.default_rng(7)
    for (x0, y0, x1, y1) in LABELS:
        m = 24
        ring = np.zeros((H, W), bool)
        ring[max(0, y0 - m):y1 + m, max(0, x0 - m):x1 + m] = True
        ring[y0:y1, x0:x1] = False
        vals = cls[ring]
        hist = np.bincount(vals, minlength=11).astype(float)
        hist /= hist.sum()
        order = np.argsort(-hist)
        hist[order[3:]] = 0.0
        hist /= hist.sum()
        noise = ndi.gaussian_filter(rng.random((y1 - y0, x1 - x0)), 7)
        q = (noise - noise.min()) / (noise.max() - noise.min() + 1e-9)
        ranks = np.argsort(np.argsort(q.ravel())).reshape(q.shape) / q.size
        cum = np.cumsum(hist[order])
        out = np.zeros(q.shape, np.uint8)
        for k, cl in enumerate(order):
            lo = 0.0 if k == 0 else cum[k - 1]
            out[(ranks >= lo) & (ranks < cum[k] + 1e-9)] = cl
        cls[y0:y1, x0:x1] = out
    land = cls != 0
    land = ndi.binary_opening(land, iterations=1)
    land = ndi.binary_closing(land, iterations=1)
    cls[~land] = 0
    # suaviza o "sal e pimenta": cada pixel vira a classe mais comum da vizinhança
    oh = np.stack([ndi.gaussian_filter((cls == k).astype(np.float32), 1.6) for k in range(11)])
    cls = oh.argmax(0).astype(np.uint8)
    # lagos minúsculos viram terra; ilhotas minúsculas somem
    wl, wn = ndi.label(cls == 0)
    sizes = ndi.sum(np.ones_like(wl), wl, index=np.arange(1, wn + 1))
    border = set(np.unique(np.concatenate([wl[0], wl[-1], wl[:, 0], wl[:, -1]])))
    for i, sz in enumerate(sizes, start=1):
        if sz < 160 and i not in border:
            cls[wl == i] = 2
    ll, ln = ndi.label(cls != 0)
    ls = ndi.sum(np.ones_like(ll), ll, index=np.arange(1, ln + 1))
    for i, sz in enumerate(ls, start=1):
        if sz < 35:
            cls[ll == i] = 0
    return cls, np.asarray(im)

PALETTE = np.array([(20, 70, 140), (240, 220, 150), (60, 150, 60), (80, 120, 90), (200, 170, 80), (250, 250, 255), (140, 140, 145),
                    (130, 200, 70), (20, 90, 40), (60, 55, 60), (255, 110, 20)], np.uint8)

if __name__ == "__main__":
    import sys
    cls, rgb = classify(sys.argv[1])
    Image.fromarray(PALETTE[cls]).save(sys.argv[2])
    print({int(k): int(v) for k, v in zip(*np.unique(cls, return_counts=True))})
