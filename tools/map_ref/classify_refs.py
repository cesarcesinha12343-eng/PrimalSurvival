"""Classifica as 4 fotos de referência (1 The Island, 2 Fjordur, 3 Valguero) em biomas do jogo.
0 mar, 1 praia, 2 floresta, 3 pântano, 4 planalto, 5 neve, 6 rochedo, 7 campo, 8 mata fechada, 9 vulcânico, 10 lava."""
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

def _load(path, size=900):
    im = Image.open(path).convert("RGB").resize((size, size), Image.BICUBIC)
    hsv = np.asarray(im.convert("HSV")).astype(float) / 255.0
    return hsv[..., 0], hsv[..., 1], hsv[..., 2]

def _clean(cls, sigma=2.0, min_lake=250, min_land=300):
    oh = np.stack([ndi.gaussian_filter((cls == k).astype(np.float32), sigma) for k in range(11)])
    cls = oh.argmax(0).astype(np.uint8)
    wl, wn = ndi.label(cls == 0)
    if wn:
        sizes = ndi.sum(np.ones_like(wl), wl, index=np.arange(1, wn + 1))
        edge = set(np.unique(np.concatenate([wl[0], wl[-1], wl[:, 0], wl[:, -1]])))
        for i, sz in enumerate(sizes, start=1):
            if sz < min_lake and i not in edge:
                cls[wl == i] = 7
    ll, ln = ndi.label(cls != 0)
    if ln:
        ls = ndi.sum(np.ones_like(ll), ll, index=np.arange(1, ln + 1))
        for i, sz in enumerate(ls, start=1):
            if sz < min_land:
                cls[ll == i] = 0
    return cls

def classify_island(path):
    """Foto 1: The Island (mar azul, praia amarela, verde, neve branca, bacia marrom, montanhas cinza)."""
    h, s, v = _load(path)
    water = (h >= 0.50) & (h <= 0.70) & (s >= 0.40)
    c = np.full(h.shape, 2, np.uint8)
    c[(h >= 0.20) & (h < 0.30) & (v >= 0.45)] = 7           # verde claro = campo
    c[(h >= 0.30) & (h < 0.46)] = 2                          # verde = floresta
    c[(h >= 0.20) & (h < 0.46) & (v < 0.34)] = 8             # verde muito escuro = mata fechada
    c[(h >= 0.03) & (h < 0.13) & (s >= 0.22)] = 4            # marrom = planalto
    c[(h >= 0.03) & (h < 0.13) & (s >= 0.22) & (v < 0.42)] = 6
    c[(s < 0.22) & (v >= 0.25) & (v <= 0.78)] = 6            # cinza = montanha
    c[(h >= 0.13) & (h < 0.20) & (s >= 0.45) & (v >= 0.70)] = 1   # amarelo = praia
    c[(s < 0.16) & (v > 0.78)] = 5                           # branco = neve
    c[water] = 0
    return _clean(c)

def classify_fjordur(path):
    """Foto 2: Fjordur desenhado à mão (mar azul escuro, lagos ciano, árvores escuras, montanhas cinza)."""
    h, s, v = _load(path)
    water = (h >= 0.47) & (h <= 0.68) & (s >= 0.28)
    c = np.full(h.shape, 7, np.uint8)
    c[(v < 0.42)] = 8
    c[(h >= 0.18) & (h < 0.46) & (v < 0.60)] = 2
    c[(s < 0.22) & (v >= 0.35) & (v < 0.78)] = 6
    c[(s < 0.14) & (v >= 0.78)] = 5
    c[(h >= 0.04) & (h < 0.13) & (s >= 0.35) & (v >= 0.50)] = 4
    c[water] = 0
    return _clean(c, 2.4)

def classify_valguero(path):
    """Foto 3: Valguero (lago ciano no meio, laranja = cânions, verde oliva = campos, neve no norte)."""
    h, s, v = _load(path)
    water = (h >= 0.45) & (h <= 0.58) & (s >= 0.55) & (v >= 0.70)
    c = np.full(h.shape, 7, np.uint8)
    c[(h >= 0.15) & (h < 0.27)] = 7
    c[(h >= 0.15) & (h < 0.27) & (v < 0.55)] = 2
    c[(h >= 0.03) & (h < 0.11) & (s >= 0.45)] = 4
    c[(s < 0.25) & (v >= 0.20) & (v < 0.82)] = 6
    c[(s < 0.16) & (v >= 0.82)] = 5
    c[(h >= 0.12) & (h < 0.18) & (s >= 0.8) & (v >= 0.8)] = 1   # faixa amarela do rio
    c[(v < 0.25)] = 9
    c[water] = 0
    n = c.shape[0]
    yy, xx = np.mgrid[0:n, 0:n]
    u, w = (xx / (n - 1)) * 2 - 1, (yy / (n - 1)) * 2 - 1
    r = (np.abs(u) ** 3.2 + np.abs(w) ** 3.2) ** (1 / 3.2)
    rng = np.random.default_rng(11)
    nz = ndi.gaussian_filter(rng.standard_normal((n, n)), 28)
    nz = (nz - nz.min()) / (nz.max() - nz.min())
    c[(r + (nz - 0.5) * 0.30) > 0.90] = 0       # costa irregular: a foto é só o interior
    return _clean(c, 2.0)

if __name__ == "__main__":
    import sys
    from classify import PALETTE
    d = sys.argv[1]
    out = Image.new("RGB", (1800, 900))
    for i, (f, fn) in enumerate((("the_island.jpg", classify_island), ("fjordur.jpg", classify_fjordur), ("valguero.jpg", classify_valguero))):
        out.paste(Image.fromarray(PALETTE[fn(d + "/" + f)]).resize((600, 600)), (i * 600, 0))
        out.paste(Image.open(d + "/" + f).convert("RGB").resize((600, 300)), (i * 600, 600)) if False else None
    out.crop((0, 0, 1800, 600)).save(sys.argv[2])
