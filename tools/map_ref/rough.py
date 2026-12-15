"""Relevo imperfeito em todas as ilhas: ondulações, morrotes de rocha e degraus. Roda no fim do make_map.py."""
import sys, json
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
# Valguero sudoeste: cânions brancos em degraus (fotos 22, 29, 120, 124): blocos de rocha com mata no topo
box = np.zeros((N, N), bool); box[950:1300, 70:420] = True          # linhas = z/2, colunas = x/2
soft = ndi.gaussian_filter(box.astype(np.float32), 12)
bloco = np.floor(np.clip(noise(7) + 0.45, 0, 2.2) * 1.7) * 6.0       # 0, 6, 12, 18 m
bloco = np.where(land & (din > 14), bloco * np.clip((soft - 0.35) * 3.0, 0, 1), 0).astype(np.float32)
H0 = H2.copy()
H2 = H2 + bloco
# topos RETOS: dentro do cânion a altura anda só em degraus de 6 m
plano = box & land & (din > 14) & (soft > 0.6) & (B != 5)
largo = ndi.grey_dilation(np.where(plano, H2, 0), size=9)
alto = plano & (largo > 9.0)
H2 = np.where(alto, np.minimum(largo, 27.0), H2).astype(np.float32)          # picos finos viram blocos largos
degrau = np.where(plano, np.maximum(np.round((H2 - 3.0) / 6.0) * 6.0 + 3.0, 1.5) - H2, 0).astype(np.float32)
H2 = H2 + degrau
bloco = H2 - H0
q = np.pad(bloco, 1, mode="edge")
VH2 = VH2 + (q[:-1, :-1] + q[:-1, 1:] + q[1:, :-1] + q[1:, 1:]) * 0.25
gy, gx = np.gradient(H2, CELL)
topo = box & (bloco >= 6) & (np.hypot(gx, gy) <= 0.6) & (B != 5)
B[topo] = 2                                                         # mata em cima
B[box & land & (np.hypot(gx, gy) > 0.6) & (B != 5)] = 6             # paredes de pedra clara
raw[8 + 2 * n + 2 * (N + 1) ** 2: 8 + 3 * n + 2 * (N + 1) ** 2] = B.tobytes()
# The Island: picos mais altos com cristas, e rios de lava descendo o vulcão
isl = np.zeros((N, N), bool); isl[:600, :700] = True
pico = np.where(isl & land, np.clip(H2 - 14.0, 0, None) * (0.18 + 0.4 * ridge), 0).astype(np.float32)
H2 = H2 + pico
q = np.pad(pico, 1, mode="edge")
VH2 = VH2 + (q[:-1, :-1] + q[:-1, 1:] + q[1:, :-1] + q[1:, 1:]) * 0.25
meta = json.load(open(out + "/meta.json"))
vx, vz, vr = next(i for i in meta["islands"] if i["name"] == "The Island")["volcanoes"][0]
lava = np.zeros((N, N), bool)
for k in range(5):
    a = k * 1.2566 + 0.4
    cx, cz = (vx + np.cos(a) * vr * 1.2) / CELL, (vz + np.sin(a) * vr * 1.2) / CELL
    dx, dz = np.cos(a), np.sin(a)
    for step in range(70):
        i, j = int(round(cx)), int(round(cz))
        if H2[j, i] < 3.0:
            break
        lava[j - 1:j + 1, i - 1:i + 1] = True
        best = max(((-H2[int(round(cz + np.sin(b) * 3)), int(round(cx + np.cos(b) * 3))] + 4.0 * (np.cos(b) * dx + np.sin(b) * dz), b)
                    for b in np.linspace(0, 6.283, 24, endpoint=False)))[1]
        best += rng.uniform(-0.35, 0.35)
        dx, dz = np.cos(best), np.sin(best)
        cx += dx; cz += dz
zz, xx2 = np.mgrid[0:N, 0:N]
cone = np.hypot(xx2 * CELL - vx, zz * CELL - vz)
B[land & (cone < vr * 3.0) & (H2 > 9.0)] = 9          # encosta vulcânica escura
B[land & (cone < vr * 0.3)] = 10                       # lago de lava na cratera
B[lava & land] = 10
raw[8 + 2 * n + 2 * (N + 1) ** 2: 8 + 3 * n + 2 * (N + 1) ** 2] = B.tobytes()
# Todas as partes MARROM escuro dos mapas viram Redwood (pedido do dono). Deserto/laranja continuam como eram.
meta = json.load(open(out + "/meta.json"))
B = np.frombuffer(raw, np.uint8, n, 8 + 2 * n + 2 * (N + 1) ** 2).reshape(N, N).copy()
Z = np.frombuffer(raw, np.uint8, n, 8 + 3 * n + 2 * (N + 1) ** 2).reshape(N, N).copy()
ty, tx = np.mgrid[0:N, 0:N]
wx_, wz_ = tx * CELL + noise(6) * 9.0, ty * CELL + noise(6) * 9.0
livre = land & (din > 8) & (B != 0) & (B != 5) & (B != 9) & (B != 10)
def oval(x, z, ax, az):
    return ((wx_ - x) / ax) ** 2 + ((wz_ - z) / az) ** 2 < 1.0
nova = np.zeros((N, N), bool)
g = meta["geo"]["Ragnarok"]
for lon, lat, a, b in [(19, 21, 7, 7), (37, 21, 9, 8), (47, 33, 7, 6), (57, 18, 6, 6), (80, 39, 8, 5)]:
    nova |= oval(g[0] + lon * g[1], g[2] + lat * g[3], a * g[1], b * g[3])
for x, z, a, b in [(320, 1895, 130, 90), (955, 2215, 75, 55)]:      # Valguero: manchas marrom-escuras
    nova |= oval(x, z, a, b)
nova &= livre
B[nova] = 8
Z[nova] = 3
raw[8 + 2 * n + 2 * (N + 1) ** 2: 8 + 3 * n + 2 * (N + 1) ** 2] = B.tobytes()
raw[8 + 3 * n + 2 * (N + 1) ** 2: 8 + 4 * n + 2 * (N + 1) ** 2] = Z.tobytes()
ys, xs = np.where(nova)
for k in rng.permutation(len(xs)):
    px, pz = int(xs[k] * CELL), int(ys[k] * CELL)
    if all(np.hypot(px - p[0], pz - p[1]) > 90 for p in meta["zones"]["SEQUOIA"]):
        meta["zones"]["SEQUOIA"].append([px, pz, 50])
    if len(meta["zones"]["SEQUOIA"]) >= 48:
        break
# paredão de pedra em volta da Redwood da The Island, com passagens
miolo = (B == 8) & (tx < 700) & (ty < 600)
miolo = ndi.binary_opening(miolo, iterations=2)
if miolo.sum() > 500:
    fora = ndi.distance_transform_edt(~miolo) * CELL
    cy, cx = np.argwhere(miolo).mean(0)
    ang = np.arctan2(ty - cy, tx - cx)
    passagem = np.zeros((N, N), bool)
    for a in (0.2, 1.75, 3.35, 4.85):
        passagem |= np.abs(np.angle(np.exp(1j * (ang - a)))) < 0.2
    anel = np.where(livre & (B != 8) & (fora > 4) & (fora < 30) & ~passagem,
                    np.sin(np.clip((fora - 4) / 26.0, 0, 1) * np.pi) ** 0.6 * (9.0 + noise(4) * 2.0), 0).astype(np.float32)
    anel *= np.clip((din - 8) / 12.0, 0, 1)
    H2 = H2 + anel
    q = np.pad(anel, 1, mode="edge")
    VH2 = VH2 + (q[:-1, :-1] + q[:-1, 1:] + q[1:, :-1] + q[1:, 1:]) * 0.25
    gy, gx = np.gradient(H2, CELL)
    B[(anel > 1.0) & (np.hypot(gx, gy) > 0.55)] = 6
    raw[8 + 2 * n + 2 * (N + 1) ** 2: 8 + 3 * n + 2 * (N + 1) ** 2] = B.tobytes()
json.dump(meta, open(out + "/meta.json", "w"))
raw[o:o + 2 * n] = np.clip(np.round(H2 * 2), -32768, 32767).astype("<i2").tobytes(); o += 2 * n
raw[o:o + 2 * (N + 1) ** 2] = np.clip(np.round(VH2 * 20), -32768, 32767).astype("<i2").tobytes()
open(out + "/island_base.raw", "wb").write(raw)
print("ok relevo imperfeito, max +%.1f m" % d.max())
