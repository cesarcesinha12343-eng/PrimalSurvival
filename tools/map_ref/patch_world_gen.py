"""Escreve em scripts/world/world_gen.gd as constantes geradas do mapa (zonas, spawn, ilhas, obeliscos, regiões, cavernas, lat/lon).
Uso: python3 patch_world_gen.py meta.json"""
import json, sys, re
meta = json.load(open(sys.argv[1]))
danger = {"LITORAL": 1, "CAMPO": 2, "SEQUOIA": 3, "PANTANO": 3, "MONTANHA": 3, "NEVE": 4, "PICOS": 5, "VULCAO": 5}
ids = {"LITORAL": 1, "CAMPO": 2, "SEQUOIA": 3, "PANTANO": 4, "MONTANHA": 5, "NEVE": 6, "PICOS": 8, "VULCAO": 9}
z = meta["zones"]
for _nm in list(z):
    if not z[_nm]:
        z[_nm] = z["CAMPO"][:3]      # zona sem lugar neste mapa: usa campos para o jogo não quebrar
def vec(l): return "[" + ", ".join("Vector3(%d, %d, %d)" % (a, b, c) for a, b, c in l) + "]"
L = ["const ZONES := {"]
for nm in ["LITORAL", "CAMPO", "SEQUOIA", "PANTANO", "MONTANHA", "NEVE"]:
    L.append('\t"%s": [%d, %d, %s],' % (nm, ids[nm], danger[nm], vec(z[nm])))
L.append('\t"CAVERNA": [7, 4, %s],' % vec(meta["caves"]))
for nm in ["PICOS", "VULCAO"]:
    L.append('\t"%s": [%d, %d, %s],' % (nm, ids[nm], danger[nm], vec(z[nm])))
L.append('\t"CAVERNA_TEK": [10, 5, %s],' % vec(meta["caves_tek"]))
L.append("}")
sp = [r for r in meta["regions"] if r[0] == "The Island" and r[1] == "Zona Sul 2"]
sx, sz = (sp[0][2], sp[0][3]) if sp else meta["spawn"]
L.append("const SPAWN_XZ := Vector2(%d, %d)   # Zona Sul 2 da The Island (praia de partida)" % (sx, sz))
L.append("const ISLAND_BOXES := %s   # nome, x, z, largura, altura (m)" % json.dumps([[i["name"], i["x"], i["z"], i["w"], i["h"]] for i in meta["islands"]], ensure_ascii=False))
L.append("const SECRET_ISLE := Vector3(%d, %d, %d)   # ilha central secreta (x, z, raio)" % (meta["center_islet"][0], meta["center_islet"][1], meta["center_islet"][2]))
L.append("const OBELISKS := %s   # ilha, cor, x, z" % json.dumps(meta["obelisks"], ensure_ascii=False))
L.append("const REGIONS := %s   # ilha, nome, x, z (onde renascer)" % json.dumps(meta["regions"], ensure_ascii=False))
L.append("const CAVES_NAMED := %s   # ilha, nome, x, z" % json.dumps(meta["caves_named"], ensure_ascii=False))
L.append("const GEO := %s   # ilha -> [x0, metros por lon, z0, metros por lat]  (x = x0 + lon*m; z = z0 + lat*m)" % json.dumps(meta["geo"], ensure_ascii=False))
block = "# >>> MAPA_GERADO (não edite à mão: tools/map_ref/patch_world_gen.py)\n" + "\n".join(L) + "\n# <<< MAPA_GERADO\n"
import os
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "scripts", "world", "world_gen.gd")
s = open(p, encoding="utf-8").read()
if "# >>> MAPA_GERADO" in s:
    s = re.sub(r"# >>> MAPA_GERADO.*?# <<< MAPA_GERADO\n", lambda m: block, s, flags=re.S)
else:
    a = s.index("const ZONES := {"); b = s.index("const BRIDGES")
    s = s[:a] + block + s[b:]
    s = re.sub(r"const SPAWN_XZ := [^\n]*\n", "", s, count=1)
    s = re.sub(r"const ISLAND_BOXES := [^\n]*\n", "", s, count=1)
open(p, "w", encoding="utf-8").write(s)
print("ok", len(L))
