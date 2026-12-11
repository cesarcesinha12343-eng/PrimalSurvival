#!/usr/bin/env python3
"""Prepara um dino NOVO (com esqueleto e animacao pronta) para o jogo:
 1) fica so com as animacoes que o jogo usa (tira as outras e o que sobra no arquivo),
 2) diminui as texturas (mesmas regras do shrink_glb.py).
Uso: python3 tools/prep_dino.py origem.glb assets/modelos/rex.glb "idle,run,bite"   (palavras das animacoes a manter, 'all' = todas; '=nome' = nome exato)
"""
import sys, struct, json, os
sys.path.insert(0, os.path.dirname(__file__))
import shrink_glb

def read(p):
    d = open(p, 'rb').read()
    jl, _ = struct.unpack('<I4s', d[12:20]); j = json.loads(d[20:20+jl])
    off = 20 + jl; bl, _ = struct.unpack('<I4s', d[off:off+8])
    return j, d[off+8:off+8+bl]

def compact(j, binc, keep_words):
    anims = j.get('animations', [])
    if keep_words != ['all']:
        words = [w.lower() for w in keep_words]
        anims = [a for a in anims if any((a.get('name', '').lower() == w[1:]) if w.startswith('=') else (w in a.get('name', '').lower()) for w in words)]
    j['animations'] = anims
    used = set()
    for m in j.get('meshes', []):
        for p in m['primitives']:
            used.update(p['attributes'].values())
            if 'indices' in p: used.add(p['indices'])
            for t in p.get('targets', []): used.update(t.values())
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s: used.add(s['inverseBindMatrices'])
    for a in anims:
        for s in a['samplers']: used.update([s['input'], s['output']])
    # so os canais/samplers que existem continuam; accessors novos
    amap = {}; acc = []
    for i in sorted(used): amap[i] = len(acc); acc.append(j['accessors'][i])
    used_bv = set(a['bufferView'] for a in acc if 'bufferView' in a)
    for im in j.get('images', []):
        if 'bufferView' in im: used_bv.add(im['bufferView'])
    bmap = {}; bvs = []; newbin = bytearray()
    for i in sorted(used_bv):
        bv = j['bufferViews'][i]
        data = binc[bv.get('byteOffset', 0): bv.get('byteOffset', 0) + bv['byteLength']]
        while len(newbin) % 4: newbin.append(0)
        nb = dict(bv); nb['byteOffset'] = len(newbin); newbin += data
        bmap[i] = len(bvs); bvs.append(nb)
    for a in acc:
        if 'bufferView' in a: a['bufferView'] = bmap[a['bufferView']]
    for im in j.get('images', []):
        if 'bufferView' in im: im['bufferView'] = bmap[im['bufferView']]
    for m in j['meshes']:
        for p in m['primitives']:
            p['attributes'] = {k: amap[v] for k, v in p['attributes'].items()}
            if 'indices' in p: p['indices'] = amap[p['indices']]
            if 'targets' in p: p['targets'] = [{k: amap[v] for k, v in t.items()} for t in p['targets']]
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s: s['inverseBindMatrices'] = amap[s['inverseBindMatrices']]
    for a in anims:
        for s in a['samplers']: s['input'] = amap[s['input']]; s['output'] = amap[s['output']]
    j['accessors'] = acc; j['bufferViews'] = bvs
    while len(newbin) % 4: newbin.append(0)
    j['buffers'] = [{'byteLength': len(newbin)}]
    return bytes(newbin)

def main(src, dst, keep):
    j, binc = read(src)
    nb = compact(j, binc, keep)
    js = json.dumps(j, separators=(',', ':')).encode()
    while len(js) % 4: js += b' '
    out = struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(js) + 8 + len(nb)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(nb), b'BIN\x00') + nb
    open(dst, 'wb').write(out)
    # modo ALTO usa a textura cheia (ate 2048); os modos leves reduzem na hora, no jogo (GlbModel._limit_textures)
    a, b = shrink_glb.shrink(dst, {'color': 2048, 'mr': 1024, 'normal': 1024, 'occ': 1024, 'emis': 1024})
    print(f"{os.path.basename(dst)}: {len(j['animations'])} animacoes, {os.path.getsize(src)//1024} KB -> {b//1024} KB")

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2], sys.argv[3].split(','))
