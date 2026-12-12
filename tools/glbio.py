"""Leitura/escrita simples de .glb para o auto-rig (1 malha, 1 material)."""
import json, struct, numpy as np

def read_glb(path):
    d = open(path, 'rb').read()
    jl, _ = struct.unpack('<I4s', d[12:20]); j = json.loads(d[20:20 + jl])
    off = 20 + jl; bl, _ = struct.unpack('<I4s', d[off:off + 8]); b = d[off + 8:off + 8 + bl]
    return j, b

def acc(j, b, i):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    ct = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a['type']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    stride = bv.get('byteStride', 0)
    isz = np.dtype(ct).itemsize * n
    if stride and stride != isz:
        arr = np.frombuffer(b, dtype=np.uint8, count=stride * a['count'], offset=off).reshape(a['count'], stride)[:, :isz].copy().view(ct)
    else:
        arr = np.frombuffer(b, dtype=ct, count=a['count'] * n, offset=off).copy()
    return arr.reshape(a['count'], n) if n > 1 else arr

def node_matrix(n):
    m = np.eye(4)
    if 'matrix' in n:
        return np.array(n['matrix']).reshape(4, 4).T
    t = np.array(n.get('translation', [0, 0, 0])); q = n.get('rotation', [0, 0, 0, 1]); s = np.array(n.get('scale', [1, 1, 1]))
    x, y, z, w = q
    R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] = R * s; m[:3, 3] = t
    return m

def load_mesh(path):
    """devolve P, N, UV, I (triângulos), json, bin, com a transformação do nó já aplicada aos vértices"""
    j, b = read_glb(path)
    node = [n for n in j['nodes'] if 'mesh' in n][0]
    pr = j['meshes'][node['mesh']]['primitives'][0]
    P = acc(j, b, pr['attributes']['POSITION']).astype(np.float64)
    N = acc(j, b, pr['attributes']['NORMAL']).astype(np.float64)
    UV = acc(j, b, pr['attributes']['TEXCOORD_0']).astype(np.float64)
    I = acc(j, b, pr['indices']).astype(np.int64).reshape(-1, 3)
    M = node_matrix(node)
    # (se o nó tem pai, a cena do arquivo geralmente é plana nos modelos antigos)
    P = (M[:3, :3] @ P.T).T + M[:3, 3]
    N = (np.linalg.inv(M[:3, :3]).T @ N.T).T
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    return P, N, UV, I, j, b
