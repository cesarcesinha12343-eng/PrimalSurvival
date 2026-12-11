#!/usr/bin/env python3
"""Diminui as texturas dos modelos .glb (cada um tinha 3 texturas de 2048x2048 = 67 MB de memória por dino: isso fazia o celular CRASHAR).
Novo tamanho: cor 1024, normal 512, rugosidade/metal 256 (JPEG, ou PNG se tiver transparência).
Uso: python3 tools/shrink_glb.py assets/modelos            (reescreve os .glb no lugar)
"""
import sys, struct, json, glob, io, os
from PIL import Image

def shrink(path, sizes=None):
    sizes = sizes or {'color': 1024, 'mr': 256, 'normal': 512, 'occ': 256, 'emis': 512}
    d = open(path, 'rb').read()
    magic, ver, total = struct.unpack('<4sII', d[:12])
    jl, jt = struct.unpack('<I4s', d[12:20])
    j = json.loads(d[20:20+jl])
    off = 20 + jl
    bl, bt = struct.unpack('<I4s', d[off:off+8])
    binc = d[off+8:off+8+bl]
    roles = {}
    for m in j.get('materials', []):
        pbr = m.get('pbrMetallicRoughness', {})
        for key, size in (('baseColorTexture', sizes['color']),):
            if key in pbr: roles[pbr[key]['index']] = size
        if 'metallicRoughnessTexture' in pbr: roles.setdefault(pbr['metallicRoughnessTexture']['index'], sizes['mr'])
        if 'normalTexture' in m: roles.setdefault(m['normalTexture']['index'], sizes['normal'])
        if 'occlusionTexture' in m: roles.setdefault(m['occlusionTexture']['index'], sizes['occ'])
        if 'emissiveTexture' in m: roles.setdefault(m['emissiveTexture']['index'], sizes['emis'])
    img_size = {}
    for ti, t in enumerate(j.get('textures', [])):
        if 'source' in t and ti in roles:
            img_size[t['source']] = max(img_size.get(t['source'], 0), roles[ti])
    new_images = {}
    for ii, im in enumerate(j.get('images', [])):
        bv = j['bufferViews'][im['bufferView']]
        raw = binc[bv.get('byteOffset', 0): bv.get('byteOffset', 0) + bv['byteLength']]
        img = Image.open(io.BytesIO(raw)); img.load()
        target = img_size.get(ii, sizes['normal'])
        if max(img.size) > target:
            r = target / max(img.size)
            img = img.resize((max(1, round(img.width*r)), max(1, round(img.height*r))), Image.LANCZOS)
        out = io.BytesIO()
        has_alpha = img.mode in ('RGBA', 'LA') and img.getchannel('A').getextrema()[0] < 250
        if has_alpha:
            img.convert('RGBA').save(out, 'PNG', optimize=True); im['mimeType'] = 'image/png'
        else:
            img.convert('RGB').save(out, 'JPEG', quality=86, optimize=True); im['mimeType'] = 'image/jpeg'
        new_images[im['bufferView']] = out.getvalue()
    # remonta o BIN
    newbin = bytearray()
    for bi, bv in enumerate(j['bufferViews']):
        data = new_images.get(bi, binc[bv.get('byteOffset', 0): bv.get('byteOffset', 0) + bv['byteLength']])
        while len(newbin) % 4: newbin.append(0)
        bv['byteOffset'] = len(newbin)
        bv['byteLength'] = len(data)
        newbin += data
    while len(newbin) % 4: newbin.append(0)
    j['buffers'][0]['byteLength'] = len(newbin)
    js = json.dumps(j, separators=(',', ':')).encode()
    while len(js) % 4: js += b' '
    outb = struct.pack('<4sII', magic, ver, 12 + 8 + len(js) + 8 + len(newbin))
    outb += struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(newbin), b'BIN\x00') + bytes(newbin)
    open(path, 'wb').write(outb)
    return len(d), len(outb)

if __name__ == '__main__':
    tot0 = tot1 = 0
    for f in sorted(glob.glob(os.path.join(sys.argv[1], '*.glb'))):
        a, b = shrink(f); tot0 += a; tot1 += b
        print(f"{os.path.basename(f):32s} {a//1024:6d} KB -> {b//1024:6d} KB")
    print(f"TOTAL {tot0/1e6:.1f} MB -> {tot1/1e6:.1f} MB")
