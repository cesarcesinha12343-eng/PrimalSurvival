"""Paisagens das fotos (roda depois do rough.py): fiorde fundo, mesas do deserto, lava na Ragnarok, ilhotas no lago."""
import sys, json
import numpy as np
from scipy import ndimage as ndi

CELL, N = 2.0, 1460
rng = np.random.default_rng(108)
out = sys.argv[1]
raw = bytearray(open(out + "/island_base.raw", "rb").read())
n = N * N; o_h = 8; o_v = 8 + 2 * n; o_b = o_v + 2 * (N + 1) ** 2
H = np.frombuffer(raw, "<i2", n, o_h).astype(np.float32).reshape(N, N) / 2.0
VH = np.frombuffer(raw, "<i2", (N + 1) ** 2, o_v).astype(np.float32).reshape(N + 1, N + 1) / 20.0
B = np.frombuffer(raw, np.uint8, n, o_b).reshape(N, N).copy()
H0 = H.copy()
gz, gx = np.mgrid[0:N, 0:N]
def noise(sig):
    a = ndi.gaussian_filter(rng.standard_normal((N, N)).astype(np.float32), sig)
    return a / a.std()
wx, wz = gx * CELL + noise(5) * 5.0, gz * CELL + noise(5) * 5.0

# 1) FIORDE da Fjordur (fotos 10, 84, 108): canal fundo e torto entre paredões
pts = [(2180, 470), (2290, 462), (2390, 512), (2495, 496), (2640, 525)]
d = np.full((N, N), 1e9, np.float32)
for (ax, az), (bx, bz) in zip(pts, pts[1:]):
    t = np.clip(((wx - ax) * (bx - ax) + (wz - az) * (bz - az)) / ((bx - ax) ** 2 + (bz - az) ** 2), 0, 1)
    d = np.minimum(d, np.hypot(wx - ax - t * (bx - ax), wz - az - t * (bz - az)))
land = H > 0.6
parede = np.clip(1 - np.abs(d - 27) / 15.0, 0, 1) ** 0.6 * (15.0 + noise(4) * 2.0)
H = np.where(land & (d > 14) & (d < 42), H + parede, H)
H = np.where(land & (d <= 14), np.where(d < 10, -2.0, -0.5), H).astype(np.float32)
B[land & (d <= 12)] = 0
B[(d > 12) & (d < 34) & (H > 4) & (B != 5)] = 6

# 2) RAGNAROK: mesas de topo reto e a montanha dourada no deserto (fotos 79, 88, 107)
quad = (gx >= N // 2) & (gz >= N // 2)
des = quad & (B == 4) & (H > 0.6)
fundo = ndi.distance_transform_edt(H > 0.6) * CELL > 30
ys, xs = np.where(des & fundo)
feitas = []
for k in rng.permutation(len(xs)):
    cx, cz = xs[k] * CELL, ys[k] * CELL
    if all(np.hypot(cx - a, cz - b) > 95 for a, b in feitas):
        r, alt = rng.uniform(14, 30), rng.uniform(9, 20)
        dist = np.hypot(wx - cx, wz - cz)
        H = np.where(des & (dist < r), H + alt, H).astype(np.float32)
        B[des & (dist < r) & (dist > r - 5)] = 6
        feitas.append((cx, cz))
    if len(feitas) >= 11:
        break
if feitas:
    cx, cz = feitas[0]
    dist = np.hypot(wx - cx, wz - cz)
    cone = np.clip(1 - dist / 90.0, 0, 1) ** 1.3 * (36.0 + np.abs(noise(3)) * 5.0)
    H = np.where(des, H + cone, H).astype(np.float32)

# 3) RAGNAROK: rios de lava descendo o vulcão (foto 116)
meta = json.load(open(out + "/meta.json"))
vul = next(i for i in meta["islands"] if i["name"] == "Ragnarok").get("volcanoes") or [[2428, 1880, 45]]
vx, vz, vr = vul[0]
B[(np.hypot(wx - vx, wz - vz) < vr * 3.2) & (H > 6.0) & (B != 10)] = 9   # encosta vulcânica escura, sem neve
for k in range(5):
    a = k * 1.2566 + 0.9
    cx, cz = (vx + np.cos(a) * vr * 1.2) / CELL, (vz + np.sin(a) * vr * 1.2) / CELL
    dx, dz = np.cos(a), np.sin(a)
    for step in range(75):
        i, j = int(round(cx)), int(round(cz))
        if not (4 < i < N - 4 and 4 < j < N - 4) or H[j, i] < 3.0:
            break
        B[j - 1:j + 1, i - 1:i + 1] = 10
        ang = max(np.linspace(0, 6.283, 24, endpoint=False), key=lambda b: -H[int(round(cz + np.sin(b) * 3)), int(round(cx + np.cos(b) * 3))] + 4.0 * (np.cos(b) * dx + np.sin(b) * dz))
        ang += rng.uniform(-0.35, 0.35)
        dx, dz = np.cos(ang), np.sin(ang)
        cx += dx; cz += dz

# 4) VALGUERO: ilhotas de pedra com pinheiros dentro do lago grande (fotos 25, 99)
dterra = ndi.distance_transform_edt(H < -0.3) * CELL
agua = (H < -0.3) & (dterra > 22) & (gx * CELL > 300) & (gx * CELL < 1000) & (gz * CELL > 1800) & (gz * CELL < 2450)
ys, xs = np.where(agua)
ilhas = []
for k in rng.permutation(len(xs)):
    cx, cz = xs[k] * CELL, ys[k] * CELL
    if all(np.hypot(cx - a, cz - b) > 55 for a, b in ilhas):
        r = rng.uniform(8, 17)
        dist = np.hypot(wx - cx, wz - cz)
        m = dist < r
        H = np.where(m, 1.0 + (1 - dist / r) * 4.0, H).astype(np.float32)
        B[m] = 2
        B[m & (dist > r * 0.65)] = 6
        ilhas.append((cx, cz))
    if len(ilhas) >= 12:
        break

# 5) Castelo da foto 4: sobre um penhasco de rocha, acima da mata de pinheiros
dist = np.hypot(wx - 2400, wz - 224)
H = np.where((dist < 46) & (H > 0.6), H + 24.0 * np.clip(1 - dist / 46.0, 0, 1) ** 0.28, H).astype(np.float32)
B[(dist < 46) & (dist > 26) & (H > 8)] = 6
B[(dist <= 26) & (H > 8)] = 2

dif = H - H0
q = np.pad(dif, 1, mode="edge")
VH = VH + (q[:-1, :-1] + q[:-1, 1:] + q[1:, :-1] + q[1:, 1:]) * 0.25
raw[o_h:o_v] = np.clip(np.round(H * 2), -32768, 32767).astype("<i2").tobytes()
raw[o_v:o_b] = np.clip(np.round(VH * 20), -32768, 32767).astype("<i2").tobytes()
raw[o_b:o_b + n] = B.tobytes()
open(out + "/island_base.raw", "wb").write(raw)
print("ok paisagens: mesas", len(feitas), "ilhotas", len(ilhas))
