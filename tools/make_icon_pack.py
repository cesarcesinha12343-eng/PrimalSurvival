"""Regera scripts/ui/icon_pack.gd (ícones embutidos em base64) a partir de assets/icons/*.png."""
from PIL import Image
import glob, io, base64, os
root = os.path.join(os.path.dirname(__file__), '..')
out = []
for f in sorted(glob.glob(os.path.join(root, 'assets/icons/*.png'))):
    name = os.path.basename(f)[:-4]
    im = Image.open(f).convert('RGBA').resize((80, 80), Image.LANCZOS)
    q = im.quantize(colors=96, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE)
    b = io.BytesIO(); q.save(b, 'PNG', optimize=True)
    out.append((name, base64.b64encode(b.getvalue()).decode()))
p = os.path.join(root, 'scripts/ui/icon_pack.gd')
s = open(p, encoding='utf8').read()
a = s.index('const DATA := {'); b = s.index('\n}\n', a) + 3
s = s[:a] + 'const DATA := {\n' + '\n'.join('\t"%s": "%s",' % x for x in out) + '\n}\n' + s[b:]
open(p, 'w', encoding='utf8').write(s)
print(len(out), 'ícones embutidos')
