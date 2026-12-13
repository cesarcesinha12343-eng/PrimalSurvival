#!/usr/bin/env python3
"""Auto-rig de dinos ANTIGOS (sem esqueleto): corta a boca na linha dos labios, poe a mandibula como osso separado,
fecha o interior da boca com uma "cobertura" escura e poe ossos no corpo (cauda, coluna, pescoco, cabeca, pernas).
As animacoes sao feitas por codigo (scripts/voxel/proc_anim.gd), so GIRANDO ossos: nada estica.
Uso: python3 tools/autorig.py tarbosaurus   ->  escreve assets/modelos/tarbosaurus.glb (a copia original fica em tools/orig/)
Modelo no espaco do arquivo: frente = +Z, cima = +Y, lado = X (se for diferente, ajuste em CFG)."""
import sys, os, json, struct, shutil
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from glbio import load_mesh
import shrink_glb

# hinge = articulacao da mandibula (z,y), tip = ponta do focinho na linha da boca (z,y)
CFG = {
    "ceratosaurus": dict(pivot=(0.62, 0.34), hinge=(0.68, 0.40), tip=(0.97, 0.41), head=(0.55, 0.50), neck=[(0.36, 0.38), (0.48, 0.46)]),
    "carcharodontosaurus": dict(pivot=(0.55, 0.22), hinge=(0.62, 0.285), tip=(0.95, 0.275), close=17, head=(0.52, 0.36), neck=[(0.34, 0.25), (0.45, 0.32)]),
    "deinonychus": dict(hinge=(0.70, 0.17), tip=(0.94, 0.18), head=(0.58, 0.28), neck=[(0.36, 0.2), (0.48, 0.25)]),
    "dilophosaur": dict(hinge=(0.66, 0.50), tip=(0.94, 0.455), head=(0.56, 0.56), neck=[(0.36, 0.4), (0.48, 0.5)]),
    "utahraptor": dict(hinge=(0.70, 0.29), tip=(0.95, 0.26), close=24, head=(0.58, 0.33), neck=[(0.36, 0.22), (0.48, 0.28)]),
    "troodon": dict(hinge=(0.72, 0.615), tip=(0.94, 0.635), head=(0.60, 0.72), neck=[(0.40, 0.5), (0.52, 0.62)]),
    "compy": dict(hinge=(0.68, 0.69), tip=(0.94, 0.685), close=17, head=(0.62, 0.74), neck=[(0.5, 0.45), (0.58, 0.6)]),
    "eoraptor": dict(hinge=(0.62, 0.50), tip=(0.93, 0.47), close=5, head=(0.55, 0.55), neck=[(0.40, 0.42), (0.48, 0.5)]),
    "ornitholestes": dict(hinge=(0.70, 0.475), tip=(0.94, 0.515), head=(0.60, 0.55), neck=[(0.42, 0.35), (0.52, 0.45)]),
    "feathered_raptor": dict(hinge=(0.72, 0.335), tip=(0.94, 0.335), head=(0.62, 0.40), neck=[(0.42, 0.28), (0.52, 0.35)]),
    "therizinosaur": dict(hinge=(0.72, 0.75), tip=(0.94, 0.73), head=(0.62, 0.80), neck=[(0.5, 0.55), (0.58, 0.7)]),
    "carnotaurus": dict(hinge=(0.54, 0.43), tip=(0.92, 0.49), pivot=(0.50, 0.37), close=3, head=(0.46, 0.5), neck=[(0.28, 0.3), (0.38, 0.4)]),
    "spinosaurus": dict(hinge=(0.70, 0.05), tip=(0.94, 0.04), pivot=(0.62, 0.0), head=(0.64, 0.1), neck=[(0.38, 0.0), (0.52, 0.08)]),
    "centrosaurus": dict(nojaw=True, hinge=(0.75, -0.1), tip=(0.95, -0.1), head=(0.70, 0.05), neck=[(0.50, 0.05), (0.62, 0.08)], frill=(0.12, 0.6, 0.30),
        spine=dict(hip=(-0.35, 0.0), tail=[(-0.55, -0.05), (-0.70, -0.12), (-0.83, -0.20), (-0.93, -0.25)], chest=(0.28, 0.05)), quad=dict(front=0.35, hind=-0.40, belly=-0.30)),
    "tarbosaurus": dict(close=20, hinge=(0.72, 0.40), tip=(0.95, 0.425), head=(0.60, 0.47), neck=[(0.38, 0.32), (0.50, 0.40)]),
}

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def auto_cfg(P):
    zmax = P[:, 2].max(); ymax = P[:, 1].max()
    sl = P[(P[:, 2] > zmax - 0.10) & (P[:, 2] < zmax - 0.02)]
    ys = np.sort(sl[:, 1]); g = np.diff(ys)
    lo, hi = int(len(ys) * 0.2), int(len(ys) * 0.8)
    k = lo + int(np.argmax(g[lo:hi])); my = float((ys[k] + ys[k + 1]) / 2)
    return dict(hinge=(zmax - 0.23, my - 0.025), tip=(zmax - 0.01, my + 0.01), head=(zmax - 0.35, my + 0.07),
                neck=[(zmax - 0.57, my - 0.09), (zmax - 0.45, my - 0.02)])

def auto_quad(P, frill=True):
    zmin, zmax = P[:, 2].min(), P[:, 2].max(); ymin = P[:, 1].min(); yr = P[:, 1].max() - ymin
    belly = ymin + 0.35 * yr
    low = P[P[:, 1] < ymin + 0.15]
    zs = low[:, 2]; m = np.median(zs)
    for _ in range(10):
        a = zs[zs < m].mean(); b = zs[zs >= m].mean(); m = (a + b) / 2
    hind, front = float(a), float(b)
    def top(z0, w=0.12):
        sl = P[np.abs(P[:, 2] - z0) < w]; return float(np.percentile(sl[:, 1], 97))
    hipy = (top(hind) + belly) / 2; chesty = (top(front) + belly) / 2
    tipy = float(P[P[:, 2] < zmin + 0.05][:, 1].mean())
    hz = hind + 0.05; zt = zmin + 0.04
    tail = [(hz + (zt - hz) * f, hipy + (tipy - hipy) * g) for f, g in ((0.25, 0.15), (0.5, 0.4), (0.75, 0.7), (1.0, 1.0))]
    hy = float(P[P[:, 2] > zmax - 0.1][:, 1].mean())
    c = dict(nojaw=True, hinge=(zmax - 0.2, hy), tip=(zmax - 0.01, hy), head=(zmax - 0.28, hy + 0.03),
             neck=[(zmax - 0.46, (chesty + hy) / 2 + 0.03), (zmax - 0.35, (chesty + hy) / 2)],
             spine=dict(hip=(hind + 0.05, hipy), tail=tail, chest=(front + 0.0, chesty)), quad=dict(front=front, hind=hind, belly=belly))
    if frill: c['frill'] = (front - 0.1, zmax - 0.3, top(front - 0.3) + 0.03)
    return c

NOJAW_BIPEDS = ['terror_bird', 'eoraptor', 'therizinosaur', 'deinocheirus']   # cabeca/bico estranhos: sem mandibula, so pescoco/cabeca mexem
QUADS = {"woolly_rhino": False, "paraceratherium": False, "direwolf": False, "smilodon": False, "cave_bear": False, "einiosaurus": True, "kosmoceratops": True, "pachyrhinosaurus": True, "ankylosaurus": False, "nodosaurus": False}

def build(name):
    src = os.path.join(os.path.dirname(__file__), 'orig', name + '.glb')
    dst = os.path.join(os.path.dirname(__file__), '..', 'assets', 'modelos', name + '.glb')
    if not os.path.exists(src):
        os.makedirs(os.path.dirname(src), exist_ok=True); shutil.copy(dst, src)
    P, N, UV, I, j, b = load_mesh(src)
    c = CFG.get(name) or (auto_quad(P, QUADS[name]) if name in QUADS else auto_cfg(P))
    if name in NOJAW_BIPEDS: c = dict(c, nojaw=True)
    print(name, c)
    S = -float(P[:, 1].min()) / 0.66   # escala vertical em relacao ao tarbosaurus
    Hz, Hy = c['hinge']; Tz, Ty = c['tip']
    # ---- corta de verdade os triangulos que cruzam a linha da boca (sem buracos): cada lado ganha copia do vertice do corte ----
    def ly0(zz): return Hy + (zz - Hz) / (Tz - Hz) * (Ty - Hy)
    d0 = P[:, 1] - ly0(P[:, 2])
    Pl, Nl, UVl = [P], [N], [UV]
    nv = len(P); cache = {}; newP = []; newN = []; newUV = []; up_ids = []; lo_ids = []
    def cutv(a, b):
        nonlocal nv
        key = (min(a, b), max(a, b))
        if key not in cache:
            t = d0[a] / (d0[a] - d0[b])
            p = P[a] + t * (P[b] - P[a]); nn = N[a] + t * (N[b] - N[a]); nn /= max(np.linalg.norm(nn), 1e-9); uv = UV[a] + t * (UV[b] - UV[a])
            for _ in range(2):
                newP.append(p); newN.append(nn); newUV.append(uv)
            cache[key] = (nv, nv + 1); up_ids.append(nv); lo_ids.append(nv + 1); nv += 2
        return cache[key]   # (copia de cima, copia de baixo)
    newI = []; seam = []
    for tri in I:
        ds = d0[tri]
        cz_ = P[tri, 2].mean()
        if c.get('nojaw') or not (ds.min() < 0 <= ds.max()) or cz_ <= Hz + 0.04:
            newI.append(tri); continue
        up = ds >= 0
        k = [i for i in range(3) if up[i] != up[(i + 1) % 3] and up[i] != up[(i + 2) % 3]][0]   # vertice sozinho
        X, Y1, Y2 = tri[k], tri[(k + 1) % 3], tri[(k + 2) % 3]
        p1 = cutv(X, Y1); p2 = cutv(X, Y2)
        xs = 0 if up[k] else 1      # lado do vertice sozinho (0 = copia de cima)
        ys = 1 - xs
        newI.append([X, p1[xs], p2[xs]])
        newI.append([p1[ys], Y1, Y2]); newI.append([p1[ys], Y2, p2[ys]])
        seam.append((p1, p2))
    P = np.vstack([P, np.array(newP).reshape(-1, 3)]); N = np.vstack([N, np.array(newN).reshape(-1, 3)]); UV = np.vstack([UV, np.array(newUV).reshape(-1, 2)])
    I = np.array(newI, dtype=np.int64)
    zmin, zmax = P[:, 2].min(), P[:, 2].max()
    # ---- esqueleto (posicoes no espaco do modelo) ----
    lowv = P[P[:, 1] < P[:, 1].min() + 0.25]
    legx = float(np.abs(lowv[:, 0]).mean())
    ymin = float(P[:, 1].min())
    bones = []  # (nome, pai, pos)
    def add(n, p, pos): bones.append((n, p, np.array(pos, float)))
    sp = c.get('spine') or dict(hip=(-0.05, 0.18 * S), tail=[(-0.30, 0.15 * S), (-0.52, 0.06 * S), (-0.72, -0.01 * S), (-0.88, -0.04 * S)], chest=(0.28, 0.26 * S))
    add('back1', None, (0, sp['hip'][1], sp['hip'][0]))
    for k, (z, y) in enumerate(sp['tail']):
        add('tail%d' % (k + 1), 'back1' if k == 0 else 'tail%d' % k, (0, y, z))
    add('back2', 'back1', (0, sp['chest'][1], sp['chest'][0]))
    add('neck1', 'back2', (0, c['neck'][0][1], c['neck'][0][0]))
    add('neck2', 'neck1', (0, c['neck'][1][1], c['neck'][1][0]))
    add('head', 'neck2', (0, c['head'][1], c['head'][0]))
    PZ, PY = c.get('pivot', (Hz - 0.04, Hy - 0.08))
    add('jaw', 'head', (0, PY, PZ))
    add('jaw_tip', 'jaw', (0, Ty - 0.06, Tz))
    quad = c.get('quad')
    if quad:
        qlegs = [('LF', 1, quad['front'], 'back2'), ('RF', -1, quad['front'], 'back2'), ('LH', 1, quad['hind'], 'back1'), ('RH', -1, quad['hind'], 'back1')]
        ymin_q = float(P[:, 1].min()); legxs = {}
        for sn, sg, zc, par in qlegs:
            m = (P[:, 1] < ymin_q + 0.25) & (np.abs(P[:, 2] - zc) < 0.2) & (P[:, 0] * sg > 0)
            legxs[sn] = float(np.abs(P[m, 0]).mean()) if m.sum() else 0.2
            add('upleg_' + sn, par, (sg * legxs[sn], quad['belly'] + 0.12, zc))
            add('loleg_' + sn, 'upleg_' + sn, (sg * legxs[sn], (quad['belly'] + ymin_q) / 2, zc))
            add('foot_' + sn, 'loleg_' + sn, (sg * legxs[sn], ymin_q + 0.06, zc))
    for s, sn in (() if quad else ((1, 'L'), (-1, 'R'))):
        add('upleg_' + sn, 'back1', (s * legx * 0.8, 0.12 * S, 0.02))
        add('loleg_' + sn, 'upleg_' + sn, (s * legx, ymin * 0.45, 0.08))
        add('foot_' + sn, 'loleg_' + sn, (s * legx, ymin + 0.06, 0.1))
    names = [x[0] for x in bones]; idx = {n: i for i, n in enumerate(names)}
    nb = len(bones)
    W = np.zeros((len(P), nb))
    # ---- pesos do corpo: interpola ao longo da coluna (cauda -> costas -> pescoco -> cabeca) ----
    chain = ['tail4', 'tail3', 'tail2', 'tail1', 'back1', 'back2', 'neck1', 'neck2', 'head']
    cz = np.array([bones[idx[n]][2][2] for n in chain]); cz[0] = min(cz[0], zmin)
    z = P[:, 2]
    for v in range(len(P)):
        zz = z[v]
        if zz <= cz[0]: W[v, idx[chain[0]]] = 1
        elif zz >= cz[-1]: W[v, idx[chain[-1]]] = 1
        else:
            k = np.searchsorted(cz, zz) - 1
            t = (zz - cz[k]) / (cz[k + 1] - cz[k]); t = t * t * (3 - 2 * t)
            W[v, idx[chain[k]]] = 1 - t; W[v, idx[chain[k + 1]]] = t
    if c.get('frill'):
        fz, fz2, fy = c['frill']
        fr = smooth(fy - 0.05, fy + 0.05, P[:, 1]) * smooth(fz - 0.03, fz + 0.05, z) * smooth(fz2 + 0.05, fz2 - 0.03, z)
        W *= (1 - fr)[:, None]; W[:, idx['head']] += fr
    # ---- pernas ----
    if quad:
        belly = quad['belly']
        for sn, sg, zc, par in qlegs:
            side = smooth(0.0, 0.05, P[:, 0] * sg)
            wl = smooth(belly + 0.05, belly - 0.10, P[:, 1]) * side * smooth(0.30, 0.18, np.abs(z - zc))
            kn = (belly + ymin) / 2
            wlo = smooth(kn + 0.10, kn - 0.10, P[:, 1])
            ft = smooth(ymin + 0.20, ymin + 0.05, P[:, 1])
            W *= (1 - wl)[:, None]
            W[:, idx['upleg_' + sn]] += wl * (1 - wlo)
            W[:, idx['loleg_' + sn]] += wl * wlo * (1 - ft)
            W[:, idx['foot_' + sn]] += wl * wlo * ft
    else:
        hipy = 0.12 * S; kneey = bones[idx['loleg_L']][2][1]
        for sgn, sn in ((1, 'L'), (-1, 'R')):
            side = (P[:, 0] * sgn > 0.04)
            wl = smooth(0.18 * S, -0.02 * S, P[:, 1]) * side * smooth(-0.40, -0.25, z) * smooth(0.45, 0.30, z)
            wl = wl * smooth(0.03, 0.12, np.abs(P[:, 0]))
            wlo = smooth(kneey + 0.12, kneey - 0.12, P[:, 1])  # parte de baixo da perna -> osso da canela
            wlo = np.where(P[:, 1] < ymin + 0.14, 1.0, wlo)
            ftb = smooth(ymin + 0.20, ymin + 0.06, P[:, 1])
            W *= (1 - wl)[:, None]
            W[:, idx['upleg_' + sn]] += wl * (1 - wlo)
            W[:, idx['loleg_' + sn]] += wl * wlo * (1 - ftb)
            W[:, idx['foot_' + sn]] += wl * wlo * ftb

    # ---- bracinhos: seguem so o peito (senao esticam quando o pescoco gira) ----
    if not quad:
        arm = smooth(0.03, 0.07, np.abs(P[:, 0])) * smooth(0.28 * S, 0.20 * S, P[:, 1]) * smooth(0.26, 0.32, z) * smooth(0.62, 0.56, z) * smooth(-0.40 * S, -0.25 * S, P[:, 1])
        W *= (1 - arm)[:, None]; W[:, idx['back2']] += arm

    # ---- mandibula ----
    def ly(zz): return Hy + (zz - Hz) / (Tz - Hz) * (Ty - Hy)
    d = P[:, 1] - ly(z)
    d[up_ids] = 1e-6; d[lo_ids] = -1e-6
    inh = z > Hz - 0.02
    jaw_hard = (d < 0) & (z > Hz + 0.03) & (P[:, 1] > Hy - 0.25)
    wj = np.where(d < 0, smooth(Hz - 0.03, Hz + 0.10, z), 0.0) * inh
    if c.get('nojaw'): wj[:] = 0
    # tudo que era 'head'/'neck2' abaixo da linha passa para a mandibula
    keep = 1 - wj
    hs = W[:, idx['head']] + W[:, idx['neck2']] * 0  # so o peso da cabeca vira mandibula
    W[:, idx['jaw']] = W[:, idx['head']] * wj
    W[:, idx['head']] *= keep
    # ---- corta os triangulos que cruzam a linha da boca (so na ponta, onde os pesos sao duros) ----
    Ik = I
    edges = []
    seam_edges = seam
    # apice no meio da boca
    ap = np.array([0.0, Hy, Hz + 0.04])
    cap_v = [ap, ap.copy()]; cap_w = [None, None]
    cp = []; cn = []; ci = []
    def newv(p, nrm, w):
        cp.append(p); cn.append(nrm); cw.append(w); return len(cp) - 1
    cw = []
    wjaw = np.zeros(nb); wjaw[idx['jaw']] = 1
    whead = np.zeros(nb); whead[idx['head']] = 1
    up_i = newv(ap, np.array([0, -1.0, 0]), whead)
    lo_i = newv(ap, np.array([0, 1.0, 0]), wjaw)
    for p1, p2 in seam_edges:
        va = newv(P[p1[0]], np.array([0, -1.0, 0]), whead); vb = newv(P[p2[0]], np.array([0, -1.0, 0]), whead)
        ci += [up_i, va, vb]
        va = newv(P[p1[1]], np.array([0, 1.0, 0]), wjaw); vb = newv(P[p2[1]], np.array([0, 1.0, 0]), wjaw)
        ci += [lo_i, va, vb]
    print(name, 'cortes', len(seam_edges))
    close = np.radians(c.get('close', 0))
    def rot(p, w):
        if close == 0: return p
        dz = p[..., 2] - PZ; dy = p[..., 1] - PY; a = close * w
        q = p.copy(); q[..., 2] = PZ + np.cos(a) * dz - np.sin(a) * dy; q[..., 1] = PY + np.sin(a) * dz + np.cos(a) * dy
        return q
    if close:
        P = rot(P, W[:, idx['jaw']]); cp = [rot(np.array(p), 1.0 if np.allclose(cw[i], wjaw) else 0.0) for i, p in enumerate(cp)]
    # ---- escreve o glb ----
    Wn = W / np.maximum(W.sum(1, keepdims=True), 1e-9)
    order = np.argsort(-Wn, axis=1)[:, :4]
    J = order.astype(np.uint16); Wt = np.take_along_axis(Wn, order, 1)
    Wt /= np.maximum(Wt.sum(1, keepdims=True), 1e-9)
    # cobertura: pesos
    cwa = np.array(cw) if cw else np.zeros((0, nb))
    cJ = np.argsort(-cwa, axis=1)[:, :4].astype(np.uint16) if len(cw) else np.zeros((0, 4), np.uint16)
    cW = np.take_along_axis(cwa, cJ.astype(np.int64), 1).astype(np.float32) if len(cw) else np.zeros((0, 4), np.float32)
    # junta
    old_bin = bytearray(b)
    while len(old_bin) % 4: old_bin.append(0)
    def push(arr, ct, typ, target=None):
        nonlocal old_bin
        data = arr.tobytes()
        while len(old_bin) % 4: old_bin.append(0)
        bv = {'buffer': 0, 'byteOffset': len(old_bin), 'byteLength': len(data)}
        if target: bv['target'] = target
        old_bin += data
        j['bufferViews'].append(bv)
        a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': ct, 'count': len(arr), 'type': typ}
        if typ in ('VEC3',) and ct == 5126 and len(arr):
            a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
        j['accessors'].append(a); return len(j['accessors']) - 1
    f32 = np.float32
    A = {}
    A['POSITION'] = push(P.astype(f32), 5126, 'VEC3', 34962)
    A['NORMAL'] = push(N.astype(f32), 5126, 'VEC3', 34962)
    A['TEXCOORD_0'] = push(UV.astype(f32), 5126, 'VEC2', 34962)
    A['JOINTS_0'] = push(J, 5123, 'VEC4', 34962)
    A['WEIGHTS_0'] = push(Wt.astype(f32), 5126, 'VEC4', 34962)
    ind = push(Ik.reshape(-1).astype(np.uint32), 5125, 'SCALAR', 34963)
    old = j['meshes'][0]['primitives'][0]
    prim0 = {'attributes': A, 'indices': ind, 'material': old.get('material', 0), 'mode': 4}
    prims = [prim0]
    # material escuro da boca
    j.setdefault('materials', [])
    j['materials'].append({'name': 'boca', 'doubleSided': True, 'pbrMetallicRoughness': {'baseColorFactor': [0.035, 0.012, 0.012, 1], 'metallicFactor': 0, 'roughnessFactor': 0.9}})
    if cp and ci:
        B = {}
        B['POSITION'] = push(np.array(cp, f32), 5126, 'VEC3', 34962)
        B['NORMAL'] = push(np.array(cn, f32), 5126, 'VEC3', 34962)
        B['JOINTS_0'] = push(cJ, 5123, 'VEC4', 34962)
        B['WEIGHTS_0'] = push(cW, 5126, 'VEC4', 34962)
        ci2 = push(np.array(ci, np.uint32), 5125, 'SCALAR', 34963)
        prims.append({'attributes': B, 'indices': ci2, 'material': len(j['materials']) - 1, 'mode': 4})
    j['meshes'][0]['primitives'] = prims
    # nos: malha + juntas
    mesh_node = {'mesh': 0, 'name': 'Mesh', 'skin': 0}
    nodes = [mesh_node]
    jn = {}
    for n, p, pos in bones:
        loc = pos - (bones[idx[p]][2] if p else 0)
        nodes.append({'name': n, 'translation': [float(x) for x in loc]})
        jn[n] = len(nodes) - 1
    for n, p, pos in bones:
        if p:
            nodes[jn[p]].setdefault('children', []).append(jn[n])
    ibm = np.zeros((nb, 16), f32)
    for i, (n, p, pos) in enumerate(bones):
        m = np.eye(4); m[:3, 3] = -pos; ibm[i] = m.T.reshape(-1)
    ib = push(ibm, 5126, 'MAT4')
    j['nodes'] = nodes
    j['skins'] = [{'inverseBindMatrices': ib, 'joints': [jn[n] for n in names], 'skeleton': jn['back1']}]
    j['scenes'] = [{'nodes': [0, jn['back1']]}]; j['scene'] = 0
    j['animations'] = []
    j['buffers'] = [{'byteLength': len(old_bin)}]
    # compacta (tira o que nao e usado)
    tmp = dst + '.tmp'
    jj = json.dumps(j, separators=(',', ':')).encode()
    while len(jj) % 4: jj += b' '
    out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(jj) + 8 + len(old_bin)) + struct.pack('<I4s', len(jj), b'JSON') + jj + struct.pack('<I4s', len(old_bin), b'BIN\0') + bytes(old_bin)
    open(tmp, 'wb').write(out)
    import prep_dino
    prep_dino.main(tmp, dst, ['all'])
    os.remove(tmp)
    print('ok', dst, os.path.getsize(dst) // 1024, 'KB')

if __name__ == '__main__':
    for n in sys.argv[1:]:
        build(n)
