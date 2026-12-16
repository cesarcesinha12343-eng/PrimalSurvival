class_name WorldGen
extends RefCounted
## Mapa da ilha 1000x1000 (zonas e círculos do ARK-like), colunas de bloco, biomas, recursos. Carrega o mapa pré-assado (assets/map/island.bin).

const CELL := 2.0
const CHUNK_CELLS := 20
const CHUNKS := 73   # 4 ilhas + ilha central (mundo de ~2920 m)
const N := CHUNK_CELLS * CHUNKS
const WORLD := N * CELL
const CHUNK_SIZE := CHUNK_CELLS * CELL
const STEP := 0.5
const WATER_Y := -0.1
const MAP_PATH := "res://assets/map/island.bin"
enum Biome { SEA, BEACH, FOREST, SWAMP, PLATEAU, SNOW, ROCK, MEADOW, REDWOOD, VOLCANIC, LAVA }
const BIOME_NAMES := ["Mar", "Praia", "Floresta", "Pântano", "Planalto", "Neve", "Rochedo", "Campo", "Sequoias", "Vulcânico", "Lava"]
const BIOME_COL := [Color(0.18, 0.4, 0.5), Color(0.86, 0.8, 0.64), Color(0.25, 0.46, 0.18), Color(0.17, 0.4, 0.19), Color(0.76, 0.72, 0.32), Color(0.8, 0.84, 0.92), Color(0.56, 0.55, 0.58),
	Color(0.36, 0.56, 0.22), Color(0.4, 0.27, 0.16), Color(0.3, 0.27, 0.28), Color(1.0, 0.42, 0.1)]
const SIDE_COL := [Color(0.5, 0.45, 0.35), Color(0.78, 0.66, 0.42), Color(0.46, 0.31, 0.19), Color(0.34, 0.28, 0.18), Color(0.55, 0.42, 0.26), Color(0.58, 0.64, 0.74), Color(0.45, 0.43, 0.42),
	Color(0.5, 0.34, 0.2), Color(0.36, 0.25, 0.16), Color(0.2, 0.18, 0.19), Color(0.5, 0.15, 0.05)]
const ZONE_NAMES := ["Oceano", "Litoral", "Campo", "Sequoia", "Pântano", "Montanha", "Neve", "Caverna", "Picos", "Vulcão", "Caverna Tek"]
## zona -> [id, perigo, círculos (x, z, raio)]  (z = eixo sul; (0,0) = noroeste)
# >>> MAPA_GERADO (não edite à mão: tools/map_ref/patch_world_gen.py)
const ZONES := {
	"LITORAL": [1, 1, [Vector3(1100, 2322, 70), Vector3(1378, 1448, 70), Vector3(988, 1730, 70), Vector3(2522, 1566, 70), Vector3(284, 1772, 70), Vector3(230, 784, 70), Vector3(1766, 1890, 70), Vector3(446, 360, 70), Vector3(2656, 1586, 70), Vector3(1522, 1438, 70), Vector3(506, 1962, 70), Vector3(346, 926, 70), Vector3(1816, 2216, 70), Vector3(2164, 2356, 70), Vector3(1908, 1822, 70), Vector3(566, 2234, 70), Vector3(1436, 1162, 70), Vector3(2360, 1582, 70), Vector3(880, 1008, 70), Vector3(262, 684, 70), Vector3(1006, 316, 70), Vector3(2318, 2440, 70), Vector3(962, 810, 70), Vector3(2044, 1100, 70), Vector3(2188, 874, 70), Vector3(2700, 308, 70), Vector3(2074, 456, 70), Vector3(1794, 982, 70)]],
	"CAMPO": [2, 2, [Vector3(1070, 766, 70), Vector3(1544, 1342, 70), Vector3(538, 2312, 70), Vector3(448, 2482, 70), Vector3(680, 2490, 70), Vector3(694, 842, 70), Vector3(876, 2158, 70), Vector3(852, 2032, 70), Vector3(922, 678, 70), Vector3(742, 476, 70), Vector3(962, 2406, 70), Vector3(310, 2152, 70), Vector3(1076, 2360, 70), Vector3(1026, 548, 70), Vector3(256, 2370, 70), Vector3(1390, 1396, 70), Vector3(872, 406, 70), Vector3(746, 604, 70), Vector3(516, 834, 70), Vector3(386, 2260, 70), Vector3(588, 1958, 70), Vector3(408, 1916, 70), Vector3(646, 1846, 70), Vector3(1968, 446, 70), Vector3(2266, 270, 70), Vector3(2496, 204, 70), Vector3(1900, 204, 70), Vector3(2360, 404, 70)]],
	"SEQUOIA": [3, 3, [Vector3(1994, 2170, 70), Vector3(2486, 1648, 70), Vector3(356, 650, 70), Vector3(2064, 2228, 70), Vector3(684, 494, 70), Vector3(542, 572, 70), Vector3(2186, 1668, 70), Vector3(360, 496, 70), Vector3(1944, 1676, 70), Vector3(640, 648, 70), Vector3(2628, 1610, 70), Vector3(598, 728, 70), Vector3(460, 768, 70), Vector3(498, 468, 70), Vector3(1958, 1796, 70), Vector3(424, 580, 70), Vector3(2586, 414, 70), Vector3(2538, 330, 70), Vector3(2676, 226, 70), Vector3(2540, 222, 70), Vector3(2668, 340, 70), Vector3(2594, 270, 70), Vector3(2610, 196, 70), Vector3(2656, 410, 70), Vector3(2618, 1836, 50), Vector3(260, 1872, 50), Vector3(414, 1864, 50), Vector3(2384, 1654, 50), Vector3(2696, 1886, 50), Vector3(1014, 2236, 50), Vector3(2276, 1774, 50), Vector3(350, 1936, 50), Vector3(2190, 1826, 50), Vector3(2166, 1562, 50), Vector3(934, 2150, 50), Vector3(2088, 1646, 50), Vector3(1904, 1582, 50), Vector3(2124, 1746, 50), Vector3(1870, 1728, 50), Vector3(2598, 1926, 50), Vector3(326, 1808, 50), Vector3(2292, 1638, 50), Vector3(274, 1990, 50), Vector3(2302, 1862, 50), Vector3(2036, 1724, 50), Vector3(1836, 1644, 50)]],
	"PANTANO": [4, 3, [Vector3(1070, 766, 70), Vector3(1544, 1342, 70), Vector3(538, 2312, 70)]],
	"MONTANHA": [5, 3, [Vector3(1920, 1940, 70), Vector3(2144, 1782, 70), Vector3(2228, 1620, 70), Vector3(2390, 1652, 70), Vector3(2538, 2308, 70), Vector3(2282, 1714, 70), Vector3(2044, 2078, 70), Vector3(808, 1704, 70), Vector3(2136, 2012, 70), Vector3(2642, 2250, 70), Vector3(2466, 2416, 70), Vector3(2152, 2154, 70), Vector3(578, 1872, 70), Vector3(2322, 2354, 70), Vector3(488, 478, 70), Vector3(680, 1938, 70), Vector3(2060, 1826, 70), Vector3(466, 296, 70), Vector3(1466, 1314, 70), Vector3(762, 410, 70), Vector3(2348, 2056, 70), Vector3(692, 676, 70), Vector3(2566, 2170, 70), Vector3(2570, 1934, 70), Vector3(700, 1788, 70), Vector3(1844, 842, 70), Vector3(2000, 322, 70), Vector3(1844, 306, 70)]],
	"NEVE": [6, 4, [Vector3(356, 442, 70), Vector3(2524, 1772, 70), Vector3(548, 1670, 70), Vector3(496, 240, 70), Vector3(708, 348, 70), Vector3(436, 1832, 70), Vector3(362, 1774, 70), Vector3(2020, 1990, 70), Vector3(720, 1642, 70), Vector3(394, 1684, 70), Vector3(372, 242, 70), Vector3(720, 216, 70), Vector3(250, 1834, 70), Vector3(2366, 1818, 70), Vector3(570, 1766, 70), Vector3(1998, 734, 70), Vector3(2066, 804, 70), Vector3(2508, 442, 70), Vector3(1992, 806, 70), Vector3(2500, 256, 70), Vector3(1950, 1072, 70), Vector3(2082, 722, 70), Vector3(1804, 880, 70), Vector3(2016, 872, 70), Vector3(1912, 1002, 70), Vector3(2476, 378, 70), Vector3(2056, 1050, 70), Vector3(1832, 1022, 70)]],
	"CAVERNA": [7, 4, [Vector3(646, 482, 25), Vector3(344, 272, 25), Vector3(752, 946, 25), Vector3(498, 372, 25), Vector3(1100, 550, 25), Vector3(296, 644, 25), Vector3(1116, 212, 25), Vector3(1066, 794, 25), Vector3(556, 728, 25), Vector3(754, 786, 25), Vector3(2422, 452, 25), Vector3(2054, 982, 25), Vector3(2040, 194, 25), Vector3(690, 2490, 25), Vector3(570, 1856, 25), Vector3(406, 1860, 25), Vector3(2074, 2020, 25), Vector3(1942, 1692, 25), Vector3(2640, 2050, 25)]],
	"PICOS": [8, 5, [Vector3(750, 242, 45), Vector3(512, 2414, 45), Vector3(2444, 1738, 45), Vector3(522, 1708, 45), Vector3(690, 2484, 45), Vector3(404, 312, 45), Vector3(2338, 1936, 45), Vector3(696, 1694, 45), Vector3(2494, 1934, 45), Vector3(314, 2192, 45), Vector3(348, 2092, 45), Vector3(536, 276, 45), Vector3(278, 2034, 45), Vector3(2326, 1750, 45), Vector3(418, 1806, 45)]],
	"VULCAO": [9, 5, [Vector3(2370, 1872, 45), Vector3(1010, 404, 45), Vector3(2456, 1808, 45), Vector3(2488, 1896, 45), Vector3(2410, 1956, 45), Vector3(740, 1656, 45), Vector3(342, 2484, 45), Vector3(468, 1648, 45), Vector3(930, 1644, 45), Vector3(514, 2456, 45), Vector3(526, 1984, 45), Vector3(960, 1732, 45), Vector3(710, 1948, 45), Vector3(238, 1906, 45), Vector3(578, 1866, 45), Vector3(280, 2152, 45), Vector3(850, 2084, 45), Vector3(244, 2246, 45), Vector3(1000, 2042, 45), Vector3(1114, 2118, 45), Vector3(916, 2214, 45), Vector3(396, 1704, 45), Vector3(958, 1846, 45), Vector3(650, 2590, 45)]],
	"CAVERNA_TEK": [10, 5, [Vector3(574, 520, 25), Vector3(2476, 280, 25), Vector3(996, 2148, 25), Vector3(2498, 1960, 25)]],
}
const SPAWN_XZ := Vector2(338, 956)   # Zona Sul 2 da The Island (praia de partida)
const ISLAND_BOXES := [["The Island", 170, 110, 1000.0, 974.0], ["Fjordur", 1750, 150, 1000.0, 1000.0], ["Valguero", 170, 1560, 1000.0, 1062.0], ["Ragnarok", 1750, 1500, 1000.0, 1028.0]]   # nome, x, z, largura, altura (m)
const SECRET_ISLE := Vector3(1460, 1320, 150)   # ilha central secreta (x, z, raio)
const OBELISKS := [["The Island", "Vermelho", 346, 924], ["The Island", "Verde", 924, 688], ["The Island", "Azul", 432, 346], ["Ragnarok", "Vermelho", 2694, 1856], ["Ragnarok", "Verde", 2104, 2110], ["Ragnarok", "Azul", 1850, 1626], ["Valguero", "Vermelho", 308, 2388], ["Valguero", "Verde", 950, 2090], ["Valguero", "Azul", 354, 1704], ["Fjordur", "Vermelho", 2712, 942], ["Fjordur", "Verde", 2556, 326], ["Fjordur", "Azul", 1824, 896]]   # ilha, cor, x, z
const REGIONS := [["The Island", "Zona Sul 1", 294, 984], ["The Island", "Zona Sul 2", 338, 956], ["The Island", "Zona Sul 3", 428, 936], ["The Island", "Zona Oeste 1", 262, 350], ["The Island", "Zona Oeste 2", 328, 920], ["The Island", "Zona Oeste 3", 324, 998], ["The Island", "Zona Norte 1", 582, 178], ["The Island", "Zona Norte 2", 798, 160], ["The Island", "Zona Norte 3", 1114, 214], ["The Island", "Zona Leste 1", 1130, 202], ["The Island", "Zona Leste 2", 1018, 298], ["The Island", "Zona Leste 3", 1138, 428], ["Valguero", "Zona Sul 1", 200, 2236], ["Valguero", "Zona Sul 2", 274, 2480], ["Valguero", "Zona Sul 3", 594, 2560], ["Valguero", "Zona Oeste 1", 206, 1820], ["Valguero", "Zona Oeste 2", 196, 1992], ["Valguero", "Zona Oeste 3", 198, 2210], ["Valguero", "Zona Norte 1", 406, 1650], ["Valguero", "Zona Norte 2", 656, 1596], ["Valguero", "Zona Norte 3", 978, 1646], ["Valguero", "Zona Leste 1", 854, 1634], ["Valguero", "Zona Leste 2", 1090, 1752], ["Valguero", "Zona Leste 3", 1144, 1952], ["Ragnarok", "Zona Sul 1", 1882, 2476], ["Ragnarok", "Zona Sul 2", 2210, 2460], ["Ragnarok", "Zona Sul 3", 2516, 2418], ["Ragnarok", "Zona Oeste 1", 1792, 1878], ["Ragnarok", "Zona Oeste 2", 1906, 2246], ["Ragnarok", "Zona Oeste 3", 1952, 2424], ["Ragnarok", "Zona Norte 1", 1980, 1850], ["Ragnarok", "Zona Norte 2", 2218, 1550], ["Ragnarok", "Zona Norte 3", 2654, 1720], ["Ragnarok", "Zona Leste 1", 2674, 1760], ["Ragnarok", "Zona Leste 2", 2454, 2222], ["Ragnarok", "Zona Leste 3", 2540, 2412], ["Fjordur", "Zona Sul 1", 1838, 1136], ["Fjordur", "Zona Sul 2", 2376, 876], ["Fjordur", "Zona Sul 3", 2666, 1114], ["Fjordur", "Zona Oeste 1", 1780, 296], ["Fjordur", "Zona Oeste 2", 1864, 584], ["Fjordur", "Zona Oeste 3", 1770, 1002], ["Fjordur", "Zona Norte 1", 1796, 204], ["Fjordur", "Zona Norte 2", 2024, 488], ["Fjordur", "Zona Norte 3", 2674, 514], ["Fjordur", "Zona Leste 1", 2672, 462], ["Fjordur", "Zona Leste 2", 2562, 840], ["Fjordur", "Zona Leste 3", 2734, 1066]]   # ilha, nome, x, z (onde renascer)
const CAVES_NAMED := [["The Island", "Caverna do Meio (Pântano)", 646, 482], ["The Island", "Caverna do Céu (Noroeste)", 344, 272], ["The Island", "Caverna do Caçador (Sul Inferior)", 752, 946], ["The Island", "Caverna da Neve", 498, 372], ["The Island", "Cavernas da Esperança Perdida", 1100, 550], ["The Island", "Cavernas da Fé Perdida", 296, 644], ["The Island", "Caverna Nordeste", 1116, 212], ["The Island", "Caverna de Lava", 1066, 794], ["The Island", "Caverna do Brejo", 556, 728], ["The Island", "Caverna Sul Superior", 754, 786], ["The Island", "Caverna Tek", 574, 520], ["Fjordur", "Caverna 1", 2422, 452], ["Fjordur", "Caverna 2", 2054, 982], ["Fjordur", "Caverna 3", 2040, 194], ["Fjordur", "Caverna Tek", 2476, 280], ["Valguero", "Caverna 1", 690, 2490], ["Valguero", "Caverna 2", 570, 1856], ["Valguero", "Caverna 3", 406, 1860], ["Valguero", "Caverna Tek", 996, 2148], ["Ragnarok", "Caverna 1", 2074, 2020], ["Ragnarok", "Caverna 2", 1942, 1692], ["Ragnarok", "Caverna 3", 2640, 2050], ["Ragnarok", "Caverna Tek", 2498, 1960]]   # ilha, nome, x, z
const GEO := {"The Island": [162.9660023446659, 10.550996483001173, 66.62368112543962, 10.550996483001173], "Fjordur": [1750.0, 10.0, 150.0, 10.0], "Valguero": [122.8415961305925, 10.882708585247885, 1560.0, 10.882708585247885], "Ragnarok": [1609.8191214470285, 12.98449612403101, 1381.653746770026, 12.868217054263567]}   # ilha -> [x0, metros por lon, z0, metros por lat]  (x = x0 + lon*m; z = z0 + lat*m)
# <<< MAPA_GERADO
const BRIDGES := [Vector3(500, 330, 120), Vector3(380, 780, 95), Vector3(640, 790, 90), Vector3(330, 380, 90), Vector3(700, 380, 90)]
const ISLETS := [Vector3(330, 975, 22), Vector3(615, 985, 18), Vector3(905, 965, 20), Vector3(985, 640, 24), Vector3(25, 290, 22), Vector3(30, 760, 18), Vector3(700, 40, 20), Vector3(300, 30, 18)]
const RIVERS := [
	[Vector2(520, 520), Vector2(470, 580), Vector2(430, 640), Vector2(400, 720), Vector2(330, 800), Vector2(260, 880), Vector2(200, 970)],
	[Vector2(850, 380), Vector2(840, 470), Vector2(820, 560), Vector2(840, 650), Vector2(860, 740), Vector2(880, 830), Vector2(900, 960)],
	[Vector2(400, 260), Vector2(360, 340), Vector2(300, 420), Vector2(240, 500), Vector2(180, 570), Vector2(120, 640), Vector2(30, 700)],
]
const LAKES := [Vector3(350, 600, 26), Vector3(620, 560, 22), Vector3(480, 730, 30), Vector3(250, 640, 20), Vector3(740, 640, 24), Vector3(300, 350, 18), Vector3(700, 800, 26), Vector3(180, 860, 20)]
const FjordurScenery := preload("res://scripts/world/fjordur_scenery.gd")
const TREE_MODELS := ["tree_a0", "tree_a1", "tree_a2", "tree_c0", "tree_c1", "palm0", "palm1", "tree_a3", "tree_a4", "tree_s0", "tree_s1", "tree_d0", "tree_o0", "tree_o1", "tree_d0", "tree_s1", "tree_u0", "tree_b0", "tree_w0", "tree_r0", "tree_j0", "tree_o2"]   # índice direto: 9-10 sequoia, 11 morta, 12-15 Fjordur, 16 acácia, 17 bétula, 18 oliveira, 19 cerejeira, 20 selva

var seed_ := 1
var hgt := PackedFloat32Array()
var bio := PackedByteArray()
var zone := PackedByteArray()
var res := PackedFloat32Array()
var vh := PackedFloat32Array()
const VN := N + 1

func _init(s: int = 1, use_baked: bool = true, raw_path: String = "") -> void:
	seed_ = s
	if raw_path != "":
		_load_raw(raw_path)
		return
	if use_baked and FileAccess.file_exists(MAP_PATH) and _load():
		if vh.size() != VN * VN:
			_build_vertices()
		for i in res.size() / 7:
			res[i * 7 + 3] = height_at(res[i * 7 + 2], res[i * 7 + 4])
		return
	_compute_island()
	_build_vertices()
	res = gen_resources()

## Lê o arquivo cru gerado por tools/map_ref/make_map.py (usado só ao assar o mapa).
func _load_raw(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	f.get_buffer(4)
	f.get_32()
	var h16: PackedByteArray = f.get_buffer(N * N * 2)
	hgt.resize(N * N)
	for i in N * N:
		hgt[i] = float(h16.decode_s16(i * 2)) * 0.5
	var v16: PackedByteArray = f.get_buffer(VN * VN * 2)
	vh.resize(VN * VN)
	for i in VN * VN:
		vh[i] = float(v16.decode_s16(i * 2)) * 0.05
	bio = f.get_buffer(N * N)
	zone = f.get_buffer(N * N)
	f.close()

func _load() -> bool:
	var f := FileAccess.open_compressed(MAP_PATH, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return false
	var magic := f.get_buffer(4).get_string_from_ascii()
	if (magic != "ISL1" and magic != "ISL2") or f.get_32() != N:
		return false
	var h16: PackedByteArray = f.get_buffer(N * N * 2)
	hgt.resize(N * N)
	for i in N * N:
		hgt[i] = float(h16.decode_s16(i * 2)) * 0.5
	if magic == "ISL2":
		var v16: PackedByteArray = f.get_buffer(VN * VN * 2)
		vh.resize(VN * VN)
		for i in VN * VN:
			vh[i] = float(v16.decode_s16(i * 2)) * 0.05
	bio = f.get_buffer(N * N)
	zone = f.get_buffer(N * N)
	var rn := f.get_32()
	res = f.get_buffer(rn * 4).to_float32_array()
	f.close()
	return hgt.size() == N * N and bio.size() == N * N

func save_baked(path: String) -> void:
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_buffer("ISL2".to_ascii_buffer())
	f.store_32(N)
	var h16 := PackedByteArray()
	h16.resize(N * N * 2)
	for i in N * N:
		h16.encode_s16(i * 2, int(round(hgt[i] * 2.0)))
	f.store_buffer(h16)
	var v16 := PackedByteArray()
	v16.resize(VN * VN * 2)
	for i in VN * VN:
		v16.encode_s16(i * 2, int(round(vh[i] * 20.0)))
	f.store_buffer(v16)
	f.store_buffer(bio)
	f.store_buffer(zone)
	f.store_32(res.size())
	f.store_buffer(res.to_byte_array())
	f.close()

# ---------------------------------------------------------------- geração da ilha (usada no bake)
func _compute_island() -> void:
	hgt.resize(N * N)
	bio.resize(N * N)
	zone.resize(N * N)
	var n1 := FastNoiseLite.new()
	n1.seed = 1337
	n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n1.frequency = 0.006
	n1.fractal_type = FastNoiseLite.FRACTAL_FBM
	n1.fractal_octaves = 4
	var n3 := FastNoiseLite.new()
	n3.seed = 77
	n3.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n3.frequency = 0.035
	var nc := FastNoiseLite.new()
	nc.seed = 9
	nc.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nc.frequency = 0.011
	nc.fractal_type = FastNoiseLite.FRACTAL_FBM
	nc.fractal_octaves = 3
	var nb := FastNoiseLite.new()
	nb.seed = 55
	nb.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nb.frequency = 0.012
	var circles := []
	for zn in ZONES:
		for c in ZONES[zn][2]:
			circles.append([int(ZONES[zn][0]), Vector2(c.x, c.y), c.z, 0.9 if zn == "LITORAL" else 1.0])
	for c in BRIDGES:
		circles.append([2, Vector2(c.x, c.y), c.z, 1.0])
	for c in ISLETS:
		circles.append([1, Vector2(c.x, c.y), c.z, 0.95])
	var base_h := [0.0, 1.0, 3.5, 6.0, 0.9, 10.0, 15.0, 6.0, 20.0, 8.0, 6.0]
	var amp_h := [0.0, 1.3, 5.5, 5.0, 0.8, 11.0, 12.0, 6.0, 10.0, 6.0, 5.0]
	for cj in N:
		for ci in N:
			var p := Vector2((ci + 0.5) * CELL, (cj + 0.5) * CELL)
			var best_d := 1e9
			var best_ratio := 1e9
			var best_zone := 1
			var wsum := 0.0
			var hsum := 0.0
			var cone := 0.0
			var detail := n1.get_noise_2d(p.x, p.y) * 0.5 + 0.5
			for c in circles:
				var dist := p.distance_to(c[1])
				var rr: float = c[2] * c[3]
				best_d = minf(best_d, dist - rr)
				var zid: int = c[0]
				var ratio := dist / maxf(c[2], 1.0)
				var prio := ratio * (0.55 if zid == 8 or zid == 7 or zid == 10 else (0.85 if zid == 9 else 1.0))
				if prio < best_ratio:
					best_ratio = prio
					best_zone = zid
				var w := smoothstep(c[2] * 1.5, c[2] * 0.55, dist)
				if w > 0.0:
					wsum += w
					hsum += w * (base_h[zid] + amp_h[zid] * detail)
				if zid == 8:
					cone += 52.0 * pow(maxf(0.0, 1.0 - dist / (c[2] * 1.9)), 1.35)
				if zid == 9:
					cone += 46.0 * pow(maxf(0.0, 1.0 - dist / (c[2] * 2.2)), 1.15)
					if dist < c[2] * 0.3:
						cone -= (1.0 - dist / (c[2] * 0.3)) * 15.0
			var cd := -(best_d + nc.get_noise_2d(p.x, p.y) * 32.0 - 18.0)
			var edge := minf(minf(p.x, 1000.0 - p.x), minf(p.y, 1000.0 - p.y)) + nc.get_noise_2d(p.x * 1.7 + 300.0, p.y * 1.7) * 48.0 - 14.0
			var h := (hsum / wsum if wsum > 0.0 else 2.0) + cone + n3.get_noise_2d(p.x, p.y) * 1.4
			var land := smoothstep(0.0, 26.0, cd) * smoothstep(6.0, 46.0, edge)
			h = h * land + (1.0 - land) * (-3.0 - 0.1 * maxf(0.0, -cd))
			if cd < 0.0:
				h = minf(h, -0.5)
			hgt[cj * N + ci] = h
			zone[cj * N + ci] = best_zone
	# rios e lagos
	for r in RIVERS:
		for k in r.size() - 1:
			var a: Vector2 = r[k]
			var b: Vector2 = r[k + 1]
			var steps := int(a.distance_to(b) / 3.0)
			for s in steps + 1:
				var q := a.lerp(b, float(s) / maxf(steps, 1))
				_carve(q, 6.0 + 1.5 * sin(float(s) * 0.4), -1.2)
	for l in LAKES:
		_carve(Vector2(l.x, l.y), l.z, -1.4)
	# quantiza e define biomas
	for i in N * N:
		hgt[i] = snappedf(hgt[i], STEP)
	for cj in N:
		for ci in N:
			var k := cj * N + ci
			var h := hgt[k]
			var z: int = zone[k]
			var b := Biome.MEADOW
			if h <= 0.0:
				b = Biome.SEA
			else:
				var sl := 0.0
				for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					sl = maxf(sl, absf(h - _h_idx(ci + o[0], cj + o[1])))
				var p := Vector2((ci + 0.5) * CELL, (cj + 0.5) * CELL)
				var nv := nb.get_noise_2d(p.x, p.y)
				var near_water := false
				for o in [[4, 0], [-4, 0], [0, 4], [0, -4], [8, 8], [-8, -8], [8, -8], [-8, 8]]:
					if _h_idx(ci + o[0], cj + o[1]) <= 0.0:
						near_water = true
						break
				if h < 1.7 and near_water:
					b = Biome.BEACH
				else:
					match z:
						1: b = Biome.BEACH if h < 2.6 else Biome.FOREST
						2: b = Biome.FOREST if nv > 0.2 else (Biome.PLATEAU if nv < -0.28 else Biome.MEADOW)
						3: b = Biome.REDWOOD
						4: b = Biome.SWAMP
						5: b = Biome.ROCK if (sl >= 2.5 or h > 24.0) else (Biome.FOREST if nv > -0.1 else Biome.MEADOW)
						6: b = Biome.ROCK if sl >= 3.0 else Biome.SNOW
						7: b = Biome.ROCK
						8: b = Biome.ROCK if sl >= 3.0 else Biome.SNOW
						9: b = _volcano_biome(p, h)
						10: b = Biome.ROCK
			bio[k] = b

func _volcano_biome(p: Vector2, h: float) -> int:
	var d := p.distance_to(Vector2(560, 450))
	if d < 90.0 * 0.2:
		return Biome.LAVA
	if d < 90.0 * 0.5:
		return Biome.ROCK
	return Biome.VOLCANIC

func _carve(q: Vector2, r: float, depth: float) -> void:
	var c0 := Vector2i(int(q.x / CELL), int(q.y / CELL))
	var rc := int(r / CELL) + 2
	for dj in range(-rc, rc + 1):
		for di in range(-rc, rc + 1):
			var ci := c0.x + di
			var cj := c0.y + dj
			if ci < 0 or cj < 0 or ci >= N or cj >= N:
				continue
			var d := Vector2((ci + 0.5) * CELL, (cj + 0.5) * CELL).distance_to(q)
			if d <= r:
				hgt[cj * N + ci] = minf(hgt[cj * N + ci], depth) if hgt[cj * N + ci] > depth else hgt[cj * N + ci]
			elif d <= r + 5.0:
				var t := (d - r) / 5.0
				hgt[cj * N + ci] = minf(hgt[cj * N + ci], lerpf(depth, maxf(hgt[cj * N + ci], 0.5), t)) if hgt[cj * N + ci] > 0.0 else hgt[cj * N + ci]

# ---------------------------------------------------------------- consultas
func _h_idx(ci: int, cj: int) -> float:
	if ci < 0 or cj < 0 or ci >= N or cj >= N:
		return -9.0
	return hgt[cj * N + ci]

func col_of(x: float, z: float) -> Vector2i:
	return Vector2i(clampi(int(floor(x / CELL)), 0, N - 1), clampi(int(floor(z / CELL)), 0, N - 1))

## Alturas por VÉRTICE (média dos 4 blocos vizinhos + suavização): o chão é uma superfície contínua, sem degraus.
func _build_vertices() -> void:
	vh.resize(VN * VN)
	for j in VN:
		for i in VN:
			var s := 0.0
			for o in [[-1, -1], [0, -1], [-1, 0], [0, 0]]:
				var ci := clampi(i + o[0], 0, N - 1)
				var cj := clampi(j + o[1], 0, N - 1)
				s += hgt[cj * N + ci]
			vh[j * VN + i] = s * 0.25
	for pass_i in 2:
		var tmp := vh.duplicate()
		for j in range(1, VN - 1):
			for i in range(1, VN - 1):
				var k := j * VN + i
				vh[k] = (tmp[k] * 4.0 + (tmp[k - 1] + tmp[k + 1] + tmp[k - VN] + tmp[k + VN]) * 2.0 + tmp[k - VN - 1] + tmp[k - VN + 1] + tmp[k + VN - 1] + tmp[k + VN + 1]) / 16.0
	for k in VN * VN:
		vh[k] = maxf(vh[k], -3.4)

func height_at(x: float, z: float) -> float:
	var fx := clampf(x / CELL, 0.0, float(N) - 0.001)
	var fz := clampf(z / CELL, 0.0, float(N) - 0.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - float(i)
	var tz := fz - float(j)
	var k := j * VN + i
	var h00 := vh[k]
	var h10 := vh[k + 1]
	var h01 := vh[k + VN]
	var h11 := vh[k + VN + 1]
	if tx >= tz:
		return h00 + (h10 - h00) * tx + (h11 - h10) * tz
	return h00 + (h11 - h01) * tx + (h01 - h00) * tz

func smooth_height(x: float, z: float) -> float:
	return height_at(x, z)

func biome_at(x: float, z: float) -> int:
	var c := col_of(x, z)
	return bio[c.y * N + c.x]

func zone_at(x: float, z: float) -> int:
	var c := col_of(x, z)
	return zone[c.y * N + c.x]

func slope_at(x: float, z: float) -> float:
	var dx := height_at(x + 1.5, z) - height_at(x - 1.5, z)
	var dz := height_at(x, z + 1.5) - height_at(x, z - 1.5)
	return sqrt(dx * dx + dz * dz) / 3.0

func is_land(x: float, z: float) -> bool:
	return height_at(x, z) > 0.0

func spawn_point() -> Vector3:
	return Vector3(SPAWN_XZ.x, height_at(SPAWN_XZ.x, SPAWN_XZ.y) + 0.2, SPAWN_XZ.y)

## Ponto aleatório DENTRO de um círculo da zona, em terra (ou Vector3(-1,-1,-1)).
func random_in_zone(rng: RandomNumberGenerator, zone_name: String, water_ok: bool = false) -> Vector3:
	var circles: Array = ZONES[zone_name][2]
	for i in 60:
		var c: Vector3 = circles[rng.randi() % circles.size()]
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * c.z
		var x := clampf(c.x + cos(a) * d, 4.0, WORLD - 4.0)
		var z := clampf(c.y + sin(a) * d, 4.0, WORLD - 4.0)
		var h := height_at(x, z)
		if (h > 0.4 or water_ok) and slope_at(x, z) < 1.1:
			return Vector3(x, h, z)
	return Vector3(-1, -1, -1)

func random_land_point(rng: RandomNumberGenerator, biomes: Array, near: Vector3 = Vector3.ZERO, max_d: float = 1e9, min_d: float = 0.0) -> Vector3:
	for i in 80:
		var x := rng.randf_range(6.0, WORLD - 6.0)
		var z := rng.randf_range(6.0, WORLD - 6.0)
		var h := height_at(x, z)
		if h <= 0.5:
			continue
		if biomes.size() > 0 and not biomes.has(biome_at(x, z)):
			continue
		if slope_at(x, z) > 0.9:
			continue
		var d := Vector2(x - near.x, z - near.z).length()
		if d > max_d or d < min_d:
			continue
		return Vector3(x, h, z)
	return Vector3(-1, -1, -1)

## Lista plana [tipo, variante, x, y, z, yaw, escala] * N. Tipos: 0 árvore, 1 rocha, 2 arbusto, 3 samambaia.
func gen_resources() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var sp := spawn_point()
	var step := 7.0
	var n := int(WORLD / step)
	for gj in n:
		for gi in n:
			var x := (gi + 0.15 + 0.7 * Util.hash2(gi, gj, 1)) * step
			var z := (gj + 0.15 + 0.7 * Util.hash2(gi, gj, 2)) * step
			var h := height_at(x, z)
			if h <= 0.25 or Vector2(x - sp.x, z - sp.z).length() < 6.0:
				continue
			var r := Util.hash2(gi, gj, 3)
			var r2 := Util.hash2(gi, gj, 4)
			if slope_at(x, z) > 1.6:
				continue
			var t := -1
			var v := 0
			var b := biome_at(x, z)
			# Fjordur: pinheiros, árvores laranja/vermelhas no noroeste, mata escura no nordeste, árvores mortas no sudeste
			var fj := x >= 1750.0 and x < 2750.0 and z >= 150.0 and z < 1150.0
			if fj:
				var k := Util.hash2(gi, gj, 9)
				if b == Biome.FOREST and r < 0.62:
					t = 0; v = 3 + int(r2 * 2.0)
				elif b == Biome.MEADOW and r < 0.07:
					t = 0; v = 3 + int(r2 * 2.0)
				elif b == Biome.PLATEAU and r < 0.55 and x < 2250.0:
					t = 0; v = 12 + int(r2 * 2.0)
				elif b == Biome.REDWOOD and r < 0.6:
					t = 0; v = 9 + int(r2 * 2.0) if k > 0.55 else 3 + int(r2 * 2.0)
				elif b == Biome.ROCK and x > 2430.0 and z > 800.0 and r > 0.8:
					t = 0; v = 14
				elif b == Biome.SNOW and h < 30.0 and r < 0.3:
					t = 0; v = 3 + int(r2 * 2.0)
				elif (r > 0.93 and (b == Biome.FOREST or b == Biome.ROCK or b == Biome.PLATEAU)) or (b == Biome.BEACH and r < 0.05):
					t = 1; v = int(r2 * 3.0)
				elif r > 0.86 and (b == Biome.FOREST or b == Biome.MEADOW):
					t = 2; v = int(r2 * 4.0)
			if fj:
				for site in FjordurScenery.SITES:   # nada nasce dentro das construções
					if Vector2(x - site[1], z - site[2]).length() < (48.0 if site[0] == "ponte" else 22.0):
						t = -1
				# cerejeiras rosas em volta do lago do noroeste (fotos 2, 7 e 28)
				if t == 0 and x > 2130.0 and x < 2300.0 and z > 180.0 and z < 420.0 and r2 < 0.45:
					v = 21
			match -1 if fj else b:
				Biome.BEACH:
					if r < 0.05: t = 0; v = 5 + int(r2 * 2.0)
					elif r < 0.1: t = 1; v = int(r2 * 3.0)
					elif r < 0.15: t = 3; v = 1
				Biome.FOREST:
					if r < 0.5:
						t = 0
						v = int(r2 * 3.0)
						if Util.hash2(gi, gj, 9) > 0.88:
							v = 7 + (gi + gj) % 2
					elif r < 0.6: t = 2; v = int(r2 * 4.0)
					elif r < 0.66: t = 1; v = int(r2 * 3.0)
					elif r < 0.75: t = 3; v = int(r2 * 2.0)
				Biome.MEADOW:
					if r < 0.1: t = 0; v = int(r2 * 3.0)
					elif r < 0.18: t = 2; v = int(r2 * 4.0)
					elif r < 0.22: t = 1; v = int(r2 * 3.0)
				Biome.REDWOOD:   # chão marrom morto: sequoias gigantes e muita vegetação baixa (esconde bichos)
					if r < 0.2: t = 0; v = 9 + int(r2 * 2.0)
					elif r < 0.40: t = 3; v = int(r2 * 2.0)
					elif r < 0.47: t = 2; v = int(r2 * 4.0)
					elif r < 0.51: t = 1; v = int(r2 * 3.0)
				Biome.SWAMP:   # mata escura em volta da Redwood: árvores altas bem juntas
					if r < 0.45: t = 0; v = 20 if r2 < 0.45 else 3 + (gi + gj) % 2
					elif r < 0.6: t = 3; v = int(r2 * 2.0)
					elif r < 0.68: t = 2; v = 1
				Biome.PLATEAU:
					if r < 0.07: t = 0; v = 2
					elif r < 0.17: t = 1; v = int(r2 * 3.0)
					elif r < 0.23: t = 2; v = 0
				Biome.SNOW:
					if r < 0.28: t = 0; v = 3 + int(r2 * 2.0)
					elif r < 0.34: t = 1; v = int(r2 * 3.0)
				Biome.ROCK:
					if r < 0.35: t = 1; v = int(r2 * 3.0)
					elif r < 0.4: t = 0; v = 3 + int(r2 * 2.0)
				Biome.VOLCANIC:
					if r < 0.18: t = 1; v = int(r2 * 3.0)
					elif r < 0.26: t = 0; v = 11
			if t == 0 and not fj and (b == Biome.FOREST or b == Biome.MEADOW or b == Biome.PLATEAU or b == Biome.ROCK):
				v = _regional_tree(b, v, gi, gj, x, z, z < 1460.0)   # The Island e Valguero com árvores diferentes por região
			# Para não parecer sempre o mesmo lugar: clareiras e bosques (manchas de ~60 m) e pedras gigantes como ponto de referência
			var mancha := Util.hash2(int((x + 17.0 * sin(z / 29.0)) / 60.0), int((z + 17.0 * sin(x / 37.0)) / 60.0), 77)
			if t == 0 and mancha < 0.28 and b != Biome.REDWOOD and r2 < 0.8:
				t = -1    # clareira
			var gigante := Util.hash2(gi, gj, 41) > 0.996 and b != Biome.BEACH
			if gigante:
				t = 1; v = int(r2 * 3.0)
			if t == 0 and x > 140.0 and x < 840.0 and z > 1900.0 and z < 2600.0 and r2 < 0.65:
				t = -1   # cânion da Valguero: pouca árvore, para a pedra aparecer
			if t < 0:
				continue
			var margem := 0.0
			# beira de lago/rio: pedras grandes e pinheiros (fotos 25 e 99)
			if not gigante and h > 0.5 and h < 6.0 and b != Biome.BEACH and (height_at(x + 9.0, z) < -0.3 or height_at(x - 9.0, z) < -0.3 or height_at(x, z + 9.0) < -0.3 or height_at(x, z - 9.0) < -0.3):
				var kk := Util.hash2(gi, gj, 57)
				if kk < 0.3:
					t = 1; v = int(r2 * 3.0); margem = 1.2 + 1.6 * r2
				elif kk < 0.55:
					t = 0; v = 3 + int(r2 * 2.0)
			if t == 0 and mancha < 0.72 and Util.hash2(gi, gj, 11) > 0.55:
				continue    # ~55% das árvores; bosques (mancha alta) ficam fechados
			var s: float = 0.85 + 0.45 * Util.hash2(gi, gj, 5) if t == 0 else (0.7 + 0.9 * Util.hash2(gi, gj, 5) if t == 1 else 0.8 + 0.5 * Util.hash2(gi, gj, 5))
			if margem > 0.0 and t == 1:
				s = margem
			if gigante:
				s = 3.0 + 1.8 * r2
			elif t == 0:
				s *= 0.8 + 0.55 * mancha    # cada bosque com um tamanho de árvore
			out.append_array([float(t), float(v), x, h, z, Util.hash2(gi, gj, 6) * TAU, s])
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.3
		var rr := 9.0 + 4.0 * float(i % 3)
		var x2 := sp.x + cos(a) * rr
		var z2 := sp.z + sin(a) * rr
		var h2 := height_at(x2, z2)
		if h2 > 0.6:
			out.append_array([2.0, float(i % 4), x2, h2, z2, a, 1.1])
	return out

## Árvore por região (índices de TREE_MODELS): 16 acácia, 17 bétula, 18 oliveira, 19 cerejeira, 20 selva, 3-4 pinheiro, 11 morta.
func _regional_tree(b: int, v: int, gi: int, gj: int, x: float, z: float, island: bool) -> int:
	if (v >= 5 and v != 7 and v != 8) or v == 2 and b == Biome.SWAMP:
		return v   # palmeiras, sequoias e mortas ficam como estão
	if x >= 1460.0 and z >= 1460.0:
		return _ragnarok_tree(b, v, gi, gj, x, z)
	var g: Array = GEO["The Island"] if island else GEO["Valguero"]
	var lat := (z - float(g[2])) / float(g[3])
	var lon := (x - float(g[0])) / float(g[1])
	var k := Util.hash2(gi, gj, 21)
	# bosques de cerejeira: manchas pequenas e raras
	if Util.hash2(int(x / 150.0), int(z / 150.0), 77) > 0.9 and (b == Biome.FOREST or b == Biome.MEADOW) and k < 0.8:
		return 19
	if island:
		if b == Biome.FOREST or b == Biome.MEADOW:
			if lat > 68.0 and lon < 62.0:
				return 20 if k < 0.5 else v                               # selva do sul
			if lon > 62.0 and lat > 30.0:
				return 16 if k < 0.45 else (17 if k < 0.55 else v)        # savana do leste
			if lat < 42.0 and lon < 55.0:
				return (3 + (gi + gj) % 2) if k < 0.5 else (17 if k < 0.65 else v)   # mata fria do noroeste
			return 20 if k < 0.18 else v
		return v
	# Valguero
	if b == Biome.PLATEAU:
		return 11 if k < 0.45 else 16                                    # cânions: acácias e árvores secas
	if lat < 38.0:
		return (3 + (gi + gj) % 2) if k < 0.7 else 17                    # taiga do norte
	if lon > 58.0:
		return 18 if k < 0.4 else (16 if k < 0.55 else (17 if k < 0.62 else v))   # campos de oliveira do leste
	if lon < 45.0 and lat > 45.0:
		return 16 if k < 0.45 else (11 if k < 0.6 else v)                # oeste seco
	return 18 if k < 0.2 else v

## Ragnarok: selvas (NO, NE, SO) com árvore alta, sequoias na borda da neve, deserto com poucas árvores secas e acácias.
func _ragnarok_tree(b: int, v: int, gi: int, gj: int, x: float, z: float) -> int:
	if (v >= 5 and v != 7 and v != 8) or b == Biome.ROCK:
		return v
	var g: Array = GEO["Ragnarok"]
	var lat := (z - float(g[2])) / float(g[3])
	var lon := (x - float(g[0])) / float(g[1])
	var k := Util.hash2(gi, gj, 21)
	if b == Biome.PLATEAU:
		return 11 if k < 0.4 else 16                                     # deserto: árvores secas e acácias
	if lat < 48.0 and lon > 55.0 and lon < 82.0:
		return (9 + (gi + gj) % 2) if k < 0.45 else ((3 + (gi + gj) % 2) if k < 0.75 else v)   # sequoias e pinheiros ao redor do lago da neve
	return 20 if k < 0.45 else v                                         # selvas

## Redemoinhos (nome, x, z): o de Asgard na ilha pequena do sudeste da Fjordur (lat 86, lon 84). Desenhado no mapa.
const WHIRLPOOLS := [["Asgard", 2590.0, 1010.0]]

## Ilhas pequenas da The Island (nome, lat, lon do ARK). Conferido em ark.wiki.gg: Herbívoros = sudeste (84-90, 85-90); Carnívoros ("Dead Island") = nordeste.
const SMALL_ISLANDS := [["Ilha dos Carnívoros", 11.0, 90.0], ["Ilha dos Herbívoros", 88.0, 88.0], ["Ilhota do Noroeste", 7.0, 5.0], ["Ilhota do Oeste", 18.0, 3.0]]

static func small_island_pos(i: int) -> Vector3:
	var si: Array = SMALL_ISLANDS[i]
	var g: Array = GEO["The Island"]
	return Vector3(float(g[0]) + float(si[2]) * float(g[1]), 0.0, float(g[2]) + float(si[1]) * float(g[3]))

## Posição do mundo -> {ilha, lat, lon} no estilo do ARK (0 a 100). Devolve ilha "" se estiver no oceano.
func geo_of(x: float, z: float) -> Dictionary:
	var best := ""
	for b in ISLAND_BOXES:
		if x >= float(b[1]) - 60.0 and x <= float(b[1]) + float(b[3]) + 60.0 and z >= float(b[2]) - 60.0 and z <= float(b[2]) + float(b[4]) + 60.0:
			best = str(b[0])
			break
	if best == "":
		return {"island": "", "lat": 0.0, "lon": 0.0}
	var g: Array = GEO[best]
	return {"island": best, "lat": clampf((z - float(g[2])) / float(g[3]), 0.0, 100.0), "lon": clampf((x - float(g[0])) / float(g[1]), 0.0, 100.0)}
