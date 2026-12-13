#!/usr/bin/env python3
"""Auto-rig GERAL (pescoçudos, aquáticos, voadores): acha uma coluna (s0..s9, da cauda até a cabeça) caminhando pela
malha entre a ponta da cauda e a ponta da cabeça, e põe membros (asas wing_*, nadadeiras flip_*, pernas leg_*).
Pesos por distância aos ossos (sem cortar a malha). As animações são feitas por código (ProcAnim.add_free), só girando ossos.
Uso: python3 tools/autorig2.py brachiosaurus ...   (original fica em tools/orig/)"""
import sys, os, json, struct, shutil
import numpy as np
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
sys.path.insert(0, os.path.dirname(__file__))
from glbio import load_mesh

# tail / head: dicas (x,y,z) das pontas. limbs: lista de (tipo, z, janela) -> asa/nadadeira nos dois lados; legs=True -> 4 pernas
SPEC = {
    "brachiosaurus": dict(tail=(0, -0.58, -0.92), head=(0, 0.84, 0.9), legs=True),
    "brontosaurus": dict(tail=(0, -0.58, -0.95), head=(0, 0.78, 0.95), legs=True),
    "diplodocus": dict(tail=(0.8, -0.38, -0.95), head=(-0.78, 0.78, 0.9), legs=True),
    "mamenchisaurus": dict(tail=(0, -0.55, -0.95), head=(0, 0.8, 0.95), legs=True),
    "nigersaurus": dict(tail=(0, -0.3, -0.98), head=(0, 0.62, 0.9), legs=True),
    "titanosaur": dict(tail=(0, -0.62, -0.95), head=(0, 0.82, 0.92), legs=True),
    "basilosaurus": dict(tail=(-0.88, -0.08, -0.95), head=(0.88, -0.07, 0.92), limbs=[("flip", 0.3, 0.3)]),
    "elasmosaurus": dict(tail=(0, -0.15, -0.9), head=(0, 0.72, 0.88), limbs=[("flip", 0.4, 0.25), ("flip", -0.15, 0.25)]),
    "helicoprion": dict(tail=(0, 0.0, -0.95), head=(0, -0.1, 0.95), limbs=[("flip", 0.3, 0.25)]),
    "ichthyosaurus": dict(tail=(0, 0.05, -0.95), head=(0, -0.1, 0.95), limbs=[("flip", 0.15, 0.25)]),
    "kronosaurus": dict(tail=(0.7, 0.1, -0.9), head=(-0.55, 0.2, 0.85), limbs=[("flip", 0.2, 0.25)]),
    "liopleurodon": dict(tail=(0.3, 0.1, -0.95), head=(-0.25, 0.12, 0.9), limbs=[("flip", -0.2, 0.25)]),
    "mosasaurus": dict(tail=(0.8, 0.19, -0.95), head=(-0.75, 0.12, 0.9), limbs=[]),
    "plesiosaurus": dict(tail=(0, -0.2, -0.95), head=(0, 0.22, 0.92), limbs=[("flip", -0.08, 0.25), ("flip", -0.55, 0.25)]),
    "shonisaurus": dict(tail=(0, 0.3, -0.88), head=(0, -0.2, 0.93), limbs=[("flip", -0.25, 0.25)]),
    "tylosaurus": dict(tail=(0, 0.5, -0.78), head=(0, -0.02, 0.92), limbs=[("flip", -0.25, 0.25)]),
    "pterodactyl": dict(tail=(0, -0.33, -0.5), head=(0, 0.18, 0.52), limbs=[("wing", 0.15, 0.4)]),
    "microraptor": dict(tail=(0, -0.03, -0.92), head=(0, 0.36, 0.88), limbs=[("wing", 0.4, 0.4)]),
    "meganeura": dict(tail=(0, 0.2, -0.9), head=(0, -0.2, 0.9), limbs=[("wing", 0.2, 0.7)]),
    "wyvern_ice": dict(tail=(-0.5, -0.55, -0.65), head=(0, 0.35, 0.7), limbs=[("wing", 0.1, 0.5)]),
    "wyvern_poison": dict(tail=(0, -0.15, -0.9), head=(0, 0.3, 0.9), limbs=[("wing", 0.5, 0.4)]),
    "wyvern_light": dict(tail=(0, -0.15, -0.9), head=(0, 0.3, 0.9), limbs=[("wing", 0.5, 0.4)]),
}
NJ = 10

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def seg_dist(P, a, b):
    ab = b - a; L = max(float(ab @ ab), 1e-9)
    t = np.clip(((P - a) @ ab) / L, 0, 1)
    return np.linalg.norm(P - (a + t[:, None] * ab), axis=1)

def find_spine(P, tail, head):
    tree = cKDTree(P)
    d, nbr = tree.query(P, k=9)
    rows = np.repeat(np.arange(len(P)), 8); cols = nbr[:, 1:].reshape(-1); w = d[:, 1:].reshape(-1) + 1e-6
    G = coo_matrix((w, (rows, cols)), shape=(len(P), len(P))).tocsr(); G = G.maximum(G.T)
    from scipy.sparse.csgraph import connected_components
    for r in (0.03, 0.06, 0.1, 0.15, 0.25):   # junta pedacos soltos da malha
        nc, lab = connected_components(G, directed=False)
        if nc == 1: break
        pr = np.array(list(tree.query_pairs(r)))
        if len(pr):
            pw = np.linalg.norm(P[pr[:, 0]] - P[pr[:, 1]], axis=1) + 1e-6
            G2 = coo_matrix((pw, (pr[:, 0], pr[:, 1])), shape=G.shape).tocsr()
            G = G.maximum(G2).maximum(G2.T)
    a = int(tree.query(tail)[1]); b = int(tree.query(head)[1])
    dist, pred = dijkstra(G, indices=a, return_predecessors=True)
    path = [b]
    while path[-1] != a and pred[path[-1]] >= 0:
        path.append(int(pred[path[-1]]))
    pts = P[path[::-1]]
    if len(pts) < 6:   # nao achou caminho: linha reta entre as dicas
        print('  AVISO: sem caminho, usando linha reta')
        pts = np.linspace(np.array(tail, float), np.array(head, float), 40)
    # arrasta cada ponto para o centro do corpo (media dos vertices por perto), varias vezes
    for rho in (0.15, 0.2, 0.2, 0.2):
        newp = []
        for p in pts:
            idx = tree.query_ball_point(p, rho)
            newp.append(P[idx].mean(0) if idx else p)
        pts = np.array(newp)
        k = 5; pts = np.array([pts[max(0, i - k):i + k + 1].mean(0) for i in range(len(pts))])
    seg = np.linalg.norm(np.diff(pts, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(seg)])
    u = np.linspace(0, s[-1], NJ)
    return np.stack([np.interp(u, s, pts[:, i]) for i in range(3)], 1)

def build(name):
    src = os.path.join(os.path.dirname(__file__), 'orig', name + '.glb')
    dst = os.path.join(os.path.dirname(__file__), '..', 'assets', 'modelos', name + '.glb')
    if not os.path.exists(src):
        os.makedirs(os.path.dirname(src), exist_ok=True); shutil.copy(dst, src)
    P, N, UV, I, j, b = load_mesh(src)
    spec = SPEC[name]
    sp = find_spine(P, np.array(spec['tail']), np.array(spec['head']))
    print(name, 'coluna:', np.round(sp, 2).tolist())
    bones = []   # (nome, pai, pos)
    root = NJ // 2 - 1
    for i in range(NJ):
        par = None if i == root else ('s%d' % (i + 1) if i < root else 's%d' % (i - 1))
        bones.append(('s%d' % i, par, sp[i]))
    segs = []    # (bone name, a, b)
    for i in range(NJ):
        a = sp[i]; e = sp[i + 1] if i < NJ - 1 else sp[i] + (sp[i] - sp[i - 1]) * 0.5
        segs.append(('s%d' % i, a, e))
    def spine_at(z):
        i = int(np.argmin(np.abs(sp[:, 2] - z))); return i
    up = np.array([0, 1.0, 0])
    def tang(i):
        t = sp[min(i + 1, NJ - 1)] - sp[max(i - 1, 0)]; t[1] = 0; return t / max(np.linalg.norm(t), 1e-6)
    def add_limb(prefix, tag, i0, p0, p1, p2):
        names = ['%s_%s_%d' % (prefix, tag, k + 1) for k in range(3)]
        bones.append((names[0], 's%d' % i0, p0)); bones.append((names[1], names[0], p1)); bones.append((names[2], names[1], p2))
        segs.append((names[0], p0, p1)); segs.append((names[1], p1, p2)); segs.append((names[2], p2, p2 + (p2 - p1) * 0.4))
    ymin = float(P[:, 1].min())
    if spec.get('legs'):
        low = P[P[:, 1] < ymin + 0.08]
        # 4 pes: kmeans simples em (x,z)
        from scipy.cluster.vq import kmeans2
        xz = low[:, [0, 2]]
        best = None
        for seed in range(6):
            np.random.seed(seed); cen, lab = kmeans2(xz, 4, minit='++', seed=seed)
            if len(set(lab)) == 4:
                cost = sum(np.linalg.norm(xz[lab == k] - cen[k], axis=1).sum() for k in range(4))
                if best is None or cost < best[0]: best = (cost, cen)
        feet = best[1]
        fw = sp[-1] - sp[0]; fw[1] = 0; fw /= np.linalg.norm(fw); lat = np.cross(up, fw)
        proj = [(float(np.dot([f[0], 0, f[1]], fw)), float(np.dot([f[0], 0, f[1]], lat)), f) for f in feet]
        proj.sort(key=lambda t: -t[0])
        front = sorted(proj[:2], key=lambda t: -t[1]); hind = sorted(proj[2:], key=lambda t: -t[1])
        tags = {'LF': front[0][2], 'RF': front[1][2], 'LH': hind[0][2], 'RH': hind[1][2]}
        for tag, f in tags.items():
            fx, fz = f
            i0 = spine_at(fz)
            add_limb('leg', tag, i0, np.array([fx, ymin + 0.62, fz]), np.array([fx, ymin + 0.32, fz]), np.array([fx, ymin + 0.04, fz]))
    for li, (kind, z0, win) in enumerate(spec.get('limbs', [])):
        i0 = spine_at(z0)
        fw = tang(i0); lat = np.cross(up, fw)
        tips = {}
        for sd in (1, -1):
            rel = P - sp[i0]
            side = rel @ lat * sd
            m = (side > 0.12) & (np.abs(P[:, 2] - z0) < win + (0.45 if kind == 'wing' else 0.0))
            near = np.argmin(np.linalg.norm(P[:, None, :] - sp[None, :, :], axis=2), axis=1)
            m &= np.abs(near - i0) <= (3 if kind == 'wing' else 2)
            if m.sum() < 20: continue
            top = np.argsort(-side[m])[:max(8, int(0.04 * m.sum()))]
            tip = P[m][top].mean(0)
            nt = int(np.argmin(np.linalg.norm(sp - tip, axis=1)))
            if abs(nt - i0) > (3 if kind == 'wing' else 2) or abs(tip[1] - sp[i0][1]) > 0.6: continue   # pegou a cauda/cabeca
            tips[sd] = tip
        if not tips: continue
        for sd, tag in ((1, 'L'), (-1, 'R')):
            if sd in tips: tip = tips[sd]
            else:   # espelha o outro lado em volta da coluna
                o = tips[-sd]; r = o - sp[i0]; l = lat * (r @ lat); tip = o - 2 * l
            root_p = sp[i0] + lat * sd * 0.08
            add_limb(kind, '%s%d' % (tag, li), i0, root_p, (root_p + tip) / 2, tip)
            print('  ', kind, tag, li, 'ponta', np.round(tip, 2).tolist())
    names = [x[0] for x in bones]; idx = {n: i for i, n in enumerate(names)}; nb = len(bones)
    # ---- pesos por distancia ----
    D = np.zeros((len(P), nb))
    for bn, a, e in segs:
        D[:, idx[bn]] = seg_dist(P, a, e)
    Wt = 1.0 / (D + 0.02) ** 4
    # a ponta do corpo (mais de 1 junta de distancia) nao deve ser puxada por membro longe: ja e tratado pelo peso
    Wt /= Wt.sum(1, keepdims=True)
    order = np.argsort(-Wt, axis=1)[:, :4]
    J = order.astype(np.uint16); Wf = np.take_along_axis(Wt, order, 1); Wf /= Wf.sum(1, keepdims=True)
    # ---- escreve o glb ----
    old_bin = bytearray(b)
    def push(arr, ct, typ, target=None):
        nonlocal old_bin
        data = arr.tobytes()
        while len(old_bin) % 4: old_bin.append(0)
        bv = {'buffer': 0, 'byteOffset': len(old_bin), 'byteLength': len(data)}
        if target: bv['target'] = target
        old_bin += data
        j['bufferViews'].append(bv)
        a = {'bufferView': len(j['bufferViews']) - 1, 'componentType': ct, 'count': len(arr), 'type': typ}
        if typ == 'VEC3' and ct == 5126 and len(arr):
            a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
        j['accessors'].append(a); return len(j['accessors']) - 1
    f32 = np.float32
    A = {'POSITION': push(P.astype(f32), 5126, 'VEC3', 34962), 'NORMAL': push(N.astype(f32), 5126, 'VEC3', 34962),
         'TEXCOORD_0': push(UV.astype(f32), 5126, 'VEC2', 34962), 'JOINTS_0': push(J, 5123, 'VEC4', 34962),
         'WEIGHTS_0': push(Wf.astype(f32), 5126, 'VEC4', 34962)}
    ind = push(I.reshape(-1).astype(np.uint32), 5125, 'SCALAR', 34963)
    old = j['meshes'][0]['primitives'][0]
    j['meshes'][0]['primitives'] = [{'attributes': A, 'indices': ind, 'material': old.get('material', 0), 'mode': 4}]
    nodes = [{'mesh': 0, 'name': 'Mesh', 'skin': 0}]
    jn = {}
    pos = {n: p for n, _, p in bones}
    for n, p, ps in bones:
        loc = ps - (pos[p] if p else 0)
        nodes.append({'name': n, 'translation': [float(x) for x in loc]}); jn[n] = len(nodes) - 1
    for n, p, ps in bones:
        if p: nodes[jn[p]].setdefault('children', []).append(jn[n])
    ibm = np.zeros((nb, 16), f32)
    for i, (n, p, ps) in enumerate(bones):
        m = np.eye(4); m[:3, 3] = -ps; ibm[i] = m.T.reshape(-1)
    ib = push(ibm, 5126, 'MAT4')
    j['nodes'] = nodes
    j['skins'] = [{'inverseBindMatrices': ib, 'joints': [jn[n] for n in names], 'skeleton': jn['s%d' % root]}]
    j['scenes'] = [{'nodes': [0, jn['s%d' % root]]}]; j['scene'] = 0
    j['animations'] = []
    j['buffers'] = [{'byteLength': len(old_bin)}]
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
