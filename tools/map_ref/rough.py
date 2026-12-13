"""Relevo imperfeito em todas as ilhas: ondulações, morrotes de rocha e degraus. Roda no fim do make_map.py."""
import sys
import numpy as np
from scipy import ndimage as ndi

CELL, N = 2.0, 1460
rng = np.random.default_rng(87)
out = sys.argv[1]
raw = bytearray(open(out + "/island_base.raw", "rb").read())
o = 8; n = N * N
H = np.frombuffer(raw, "<i2", n, o).astype(np.float32).reshape(N, N) / 2.0; o += 2 * n
VH = np.frombuffer(raw, "<i2", (N + 1) ** 2, o).astype(np.float32).reshape(N + 1, N + 1) / 20.0

def noise(sig):
    a = ndi.gaussian_filter(rng.standard_normal((N, N)).astype(np.float32), sig)
    return a / a.std()

land = H > 0.6
din = ndi.distance_transform_edt(land) * CELL            # longe da água: praias e margens ficam lisas
amp = np.clip((din - 6) / 30.0, 0, 1) * np.clip((H - 0.8) / 2.0, 0, 1)
ondas = noise(9) * 1.3 + noise(3.5) * 0.55
ridge = np.clip(1.0 - np.abs(noise(7)), 0, 1) ** 3       # veios de rocha
morro = np.clip(noise(12) - 0.6, 0, 2.0)                 # morrotes aqui e ali
d = amp * (ondas + ridge * 2.2 + morro * 2.4 + noise(1.4) * 0.22)
# Fjordur: paredões na beira do mar (fiordes)
fj = np.zeros((N, N), bool); fj[75:575, 875:1375] = True
cliff = np.clip((din - 7) / 4.0, 0, 1) * np.clip(1 - (din - 24) / 30.0, 0, 1) * np.clip((noise(20) + 0.5) * 1.5, 0, 1)
d += fj * land * cliff * (13.0 + noise(5) * 2.5)   # paredões dos fiordes (com brechas para subir)
# nada de relevo debaixo das construções da Fjordur
yy, xx = np.mgrid[0:N, 0:N]
for x, z, r in [(2436, 644, 46), (2400, 224, 30), (2404, 400, 30), (1940, 992, 34), (2053, 312, 32)]:
    dist = np.hypot(xx * CELL - x, yy * CELL - z)
    d *= np.clip((dist - r) / 20.0, 0, 1)
d = np.where(land, d, 0).astype(np.float32)
H2 = np.where(land, np.maximum(H + d, 0.8), H)
# mesma soma nos vértices (média das 4 células vizinhas)
p = np.pad(d, 1, mode="edge")
VH2 = VH + (p[:-1, :-1] + p[:-1, 1:] + p[1:, :-1] + p[1:, 1:]) * 0.25
o = 8
# encosta muito inclinada na Fjordur vira rocha (paredão cinza, não grama)
B = np.frombuffer(raw, np.uint8, n, 8 + 2 * n + 2 * (N + 1) ** 2).reshape(N, N).copy()
gy, gx = np.gradient(H2, CELL)
B[land & (np.hypot(gx, gy) > 0.75) & ((B == 2) | (B == 7) | (fj & (B == 4)))] = 6
raw[8 + 2 * n + 2 * (N + 1) ** 2: 8 + 3 * n + 2 * (N + 1) ** 2] = B.tobytes()
raw[o:o + 2 * n] = np.clip(np.round(H2 * 2), -32768, 32767).astype("<i2").tobytes(); o += 2 * n
raw[o:o + 2 * (N + 1) ** 2] = np.clip(np.round(VH2 * 20), -32768, 32767).astype("<i2").tobytes()
open(out + "/island_base.raw", "wb").write(raw)
print("ok relevo imperfeito, max +%.1f m" % d.max())
