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
const BIOME_COL := [Color(0.18, 0.4, 0.5), Color(0.95, 0.85, 0.58), Color(0.34, 0.7, 0.24), Color(0.3, 0.55, 0.32), Color(0.76, 0.72, 0.32), Color(0.95, 0.97, 1.0), Color(0.56, 0.55, 0.58),
	Color(0.45, 0.78, 0.26), Color(0.22, 0.5, 0.22), Color(0.3, 0.27, 0.28), Color(1.0, 0.42, 0.1)]
const SIDE_COL := [Color(0.5, 0.45, 0.35), Color(0.78, 0.66, 0.42), Color(0.46, 0.31, 0.19), Color(0.34, 0.28, 0.18), Color(0.55, 0.42, 0.26), Color(0.58, 0.64, 0.74), Color(0.45, 0.43, 0.42),
	Color(0.5, 0.34, 0.2), Color(0.36, 0.25, 0.16), Color(0.2, 0.18, 0.19), Color(0.5, 0.15, 0.05)]
const ZONE_NAMES := ["Oceano", "Litoral", "Campo", "Sequoia", "Pântano", "Montanha", "Neve", "Caverna", "Picos", "Vulcão", "Caverna Tek"]
## zona -> [id, perigo, círculos (x, z, raio)]  (z = eixo sul; (0,0) = noroeste)
# >>> MAPA_GERADO (não edite à mão: tools/map_ref/patch_world_gen.py)
const ZONES := {
	"LITORAL": [1, 1, [Vector3(2616, 760, 70), Vector3(356, 2282, 70), Vector3(450, 900, 70), Vector3(2092, 856, 70), Vector3(1120, 2254, 70), Vector3(2616, 664, 70), Vector3(956, 970, 70), Vector3(422, 1074, 70), Vector3(1804, 1584, 70), Vector3(1148, 1898, 70), Vector3(1958, 838, 70), Vector3(634, 2160, 70), Vector3(2570, 2022, 70), Vector3(2296, 1534, 70), Vector3(248, 264, 70), Vector3(732, 204, 70), Vector3(682, 2072, 70), Vector3(926, 184, 70), Vector3(2688, 1670, 70), Vector3(980, 2292, 70), Vector3(2240, 260, 70), Vector3(2692, 470, 70), Vector3(2656, 2064, 70), Vector3(1136, 836, 70), Vector3(504, 988, 70), Vector3(384, 982, 70), Vector3(2458, 1580, 70), Vector3(2500, 298, 70)]],
	"CAMPO": [2, 2, [Vector3(696, 986, 70), Vector3(882, 2140, 70), Vector3(2018, 554, 70), Vector3(692, 1942, 70), Vector3(2100, 1752, 70), Vector3(1000, 1940, 70), Vector3(856, 1756, 70), Vector3(416, 2134, 70), Vector3(480, 740, 70), Vector3(922, 2250, 70), Vector3(788, 2122, 70), Vector3(250, 1688, 70), Vector3(1110, 2034, 70), Vector3(2458, 364, 70), Vector3(1994, 1840, 70), Vector3(1862, 1966, 70), Vector3(958, 884, 70), Vector3(342, 338, 70), Vector3(634, 2054, 70), Vector3(2404, 2114, 70), Vector3(814, 964, 70), Vector3(1412, 1406, 70), Vector3(626, 862, 70), Vector3(718, 2210, 70), Vector3(564, 1934, 70), Vector3(2030, 2222, 70), Vector3(420, 1972, 70), Vector3(1106, 896, 70)]],
	"SEQUOIA": [3, 3, [Vector3(374, 1808, 70), Vector3(2206, 394, 70), Vector3(372, 378, 70), Vector3(842, 276, 70), Vector3(554, 810, 70), Vector3(1910, 742, 70), Vector3(1044, 1672, 70), Vector3(432, 818, 70), Vector3(2026, 610, 70), Vector3(2344, 644, 70), Vector3(428, 2186, 70), Vector3(682, 852, 70), Vector3(2350, 528, 70), Vector3(2234, 528, 70), Vector3(600, 2064, 70), Vector3(704, 2160, 70), Vector3(350, 226, 70), Vector3(610, 276, 70), Vector3(918, 2186, 70), Vector3(932, 294, 70), Vector3(1090, 250, 70), Vector3(478, 1776, 70), Vector3(2066, 774, 70), Vector3(530, 1958, 70), Vector3(382, 1998, 70), Vector3(2306, 818, 70), Vector3(900, 2082, 70), Vector3(664, 1978, 70)]],
	"PANTANO": [4, 3, [Vector3(348, 1902, 70), Vector3(430, 2144, 70), Vector3(1070, 1976, 70), Vector3(458, 1944, 70), Vector3(540, 2046, 70), Vector3(1064, 2076, 70), Vector3(906, 2224, 70), Vector3(658, 2036, 70), Vector3(846, 2134, 70)]],
	"MONTANHA": [5, 3, [Vector3(1944, 426, 70), Vector3(1056, 2192, 70), Vector3(680, 1792, 70), Vector3(1046, 480, 70), Vector3(476, 1740, 70), Vector3(2362, 680, 70), Vector3(2316, 1910, 70), Vector3(2036, 1668, 70), Vector3(706, 726, 70), Vector3(762, 1730, 70), Vector3(764, 882, 70), Vector3(2246, 612, 70), Vector3(500, 420, 70), Vector3(926, 450, 70), Vector3(2612, 1660, 70), Vector3(620, 684, 70), Vector3(2212, 1690, 70), Vector3(736, 628, 70), Vector3(678, 252, 70), Vector3(942, 658, 70), Vector3(2182, 764, 70), Vector3(1048, 1758, 70), Vector3(500, 630, 70), Vector3(2398, 2144, 70), Vector3(1972, 602, 70), Vector3(1884, 1664, 70), Vector3(738, 348, 70), Vector3(2170, 1878, 70)]],
	"NEVE": [6, 4, [Vector3(394, 1896, 70), Vector3(662, 540, 70), Vector3(2082, 346, 70), Vector3(550, 1664, 70), Vector3(820, 1642, 70), Vector3(2622, 1792, 70), Vector3(400, 554, 70), Vector3(982, 380, 70), Vector3(490, 1760, 70), Vector3(312, 2216, 70), Vector3(666, 1650, 70), Vector3(2212, 794, 70), Vector3(2320, 1748, 70), Vector3(2564, 1544, 70), Vector3(1888, 1586, 70), Vector3(754, 496, 70), Vector3(1908, 380, 70), Vector3(564, 2124, 70), Vector3(2110, 1828, 70), Vector3(906, 1686, 70), Vector3(2714, 862, 70), Vector3(2290, 298, 70), Vector3(872, 360, 70), Vector3(2324, 2196, 70), Vector3(2166, 214, 70), Vector3(2524, 1814, 70), Vector3(380, 1632, 70), Vector3(990, 2264, 70)]],
	"CAVERNA": [7, 4, [Vector3(632, 506, 25), Vector3(266, 242, 25), Vector3(732, 1082, 25), Vector3(442, 366, 25), Vector3(1104, 618, 25), Vector3(228, 790, 25), Vector3(1110, 228, 25), Vector3(758, 868, 25), Vector3(2108, 552, 25), Vector3(2322, 422, 25), Vector3(2160, 700, 25), Vector3(1018, 1748, 25), Vector3(818, 1830, 25), Vector3(560, 1848, 25), Vector3(2228, 1992, 25), Vector3(2318, 1624, 25), Vector3(1924, 1744, 25)]],
	"PICOS": [8, 5, [Vector3(2366, 1670, 45), Vector3(2264, 1734, 45), Vector3(2502, 2064, 45), Vector3(2464, 1770, 45), Vector3(2552, 1790, 45), Vector3(2508, 1908, 45), Vector3(2112, 1850, 45), Vector3(2404, 2014, 45), Vector3(2048, 1640, 45), Vector3(1910, 2144, 45), Vector3(2318, 1874, 45), Vector3(1894, 1604, 45), Vector3(2644, 1792, 45), Vector3(916, 392, 45)]],
	"VULCAO": [9, 5, [Vector3(1830, 2060, 45), Vector3(2068, 1872, 45), Vector3(2522, 2026, 45), Vector3(2216, 1718, 45), Vector3(444, 2274, 45), Vector3(2410, 1704, 45), Vector3(2360, 2124, 45), Vector3(2492, 1768, 45), Vector3(2660, 1916, 45), Vector3(2162, 1866, 45), Vector3(2318, 1784, 45), Vector3(2646, 1718, 45), Vector3(1908, 2122, 45), Vector3(2134, 1588, 45), Vector3(2634, 1620, 45), Vector3(2500, 1938, 45), Vector3(2432, 2006, 45), Vector3(1792, 1856, 45), Vector3(2594, 1838, 45), Vector3(2516, 1566, 45), Vector3(2700, 1814, 45), Vector3(1836, 1598, 45), Vector3(1976, 1718, 45), Vector3(2506, 2160, 45), Vector3(2108, 2090, 45), Vector3(2682, 2016, 45), Vector3(2582, 2106, 45), Vector3(2304, 1964, 45)]],
	"CAVERNA_TEK": [10, 5, [Vector3(536, 546, 25), Vector3(2340, 588, 25), Vector3(926, 1952, 25), Vector3(2036, 2120, 25)]],
}
const SPAWN_XZ := Vector2(632, 1066)   # Zona Sul 2 da The Island (praia de partida)
const ISLAND_BOXES := [["The Island", 170, 110, 1000.0, 1028.0], ["Fjordur", 1750, 150, 1000.0, 758.0], ["Valguero", 170, 1590, 1000.0, 846.0], ["Ragnarok", 1750, 1520, 1000.0, 844.0]]   # nome, x, z, largura, altura (m)
const SECRET_ISLE := Vector3(1460, 1320, 150)   # ilha central secreta (x, z, raio)
const OBELISKS := [["The Island", "Vermelho", 246, 1022], ["The Island", "Verde", 968, 750], ["The Island", "Azul", 362, 318], ["Ragnarok", "Vermelho", 2596, 1798], ["Ragnarok", "Verde", 2104, 1994], ["Ragnarok", "Azul", 1886, 1640], ["Valguero", "Vermelho", 346, 2226], ["Valguero", "Verde", 958, 1986], ["Valguero", "Azul", 348, 1642], ["Fjordur", "Vermelho", 2686, 746], ["Fjordur", "Verde", 2524, 296], ["Fjordur", "Azul", 1780, 734]]   # ilha, cor, x, z
const REGIONS := [["The Island", "Zona Sul 1", 304, 982], ["The Island", "Zona Sul 2", 632, 1066], ["The Island", "Zona Sul 3", 920, 1054], ["The Island", "Zona Oeste 1", 370, 484], ["The Island", "Zona Oeste 2", 244, 814], ["The Island", "Zona Oeste 3", 248, 1042], ["The Island", "Zona Norte 1", 408, 462], ["The Island", "Zona Norte 2", 646, 456], ["The Island", "Zona Norte 3", 1006, 184], ["The Island", "Zona Leste 1", 1104, 396], ["The Island", "Zona Leste 2", 1088, 828], ["The Island", "Zona Leste 3", 916, 1012], ["Fjordur", "Zona Sul 1", 1886, 842], ["Fjordur", "Zona Sul 2", 2410, 860], ["Fjordur", "Zona Sul 3", 2636, 750], ["Fjordur", "Zona Oeste 1", 1804, 278], ["Fjordur", "Zona Oeste 2", 1900, 578], ["Fjordur", "Zona Oeste 3", 1828, 788], ["Fjordur", "Zona Norte 1", 1844, 424], ["Fjordur", "Zona Norte 2", 2272, 230], ["Fjordur", "Zona Norte 3", 2528, 358], ["Fjordur", "Zona Leste 1", 2676, 442], ["Fjordur", "Zona Leste 2", 2710, 594], ["Fjordur", "Zona Leste 3", 2584, 776], ["Valguero", "Zona Sul 1", 352, 2282], ["Valguero", "Zona Sul 2", 716, 2304], ["Valguero", "Zona Sul 3", 1038, 2272], ["Valguero", "Zona Oeste 1", 208, 1750], ["Valguero", "Zona Oeste 2", 256, 2016], ["Valguero", "Zona Oeste 3", 360, 2282], ["Valguero", "Zona Norte 1", 240, 1842], ["Valguero", "Zona Norte 2", 628, 1648], ["Valguero", "Zona Norte 3", 1128, 1956], ["Valguero", "Zona Leste 1", 1136, 1698], ["Valguero", "Zona Leste 2", 1126, 2182], ["Valguero", "Zona Leste 3", 874, 2310], ["Ragnarok", "Zona Sul 1", 1886, 2260], ["Ragnarok", "Zona Sul 2", 2148, 2332], ["Ragnarok", "Zona Sul 3", 2318, 2212], ["Ragnarok", "Zona Oeste 1", 1934, 1550], ["Ragnarok", "Zona Oeste 2", 1786, 1994], ["Ragnarok", "Zona Oeste 3", 1786, 2278], ["Ragnarok", "Zona Norte 1", 1864, 1558], ["Ragnarok", "Zona Norte 2", 2312, 1550], ["Ragnarok", "Zona Norte 3", 2676, 1596], ["Ragnarok", "Zona Leste 1", 2706, 1634], ["Ragnarok", "Zona Leste 2", 2612, 2002], ["Ragnarok", "Zona Leste 3", 2606, 2148]]   # ilha, nome, x, z (onde renascer)
const CAVES_NAMED := [["The Island", "Caverna do Meio (Pântano)", 632, 506], ["The Island", "Caverna do Céu (Noroeste)", 266, 242], ["The Island", "Caverna do Caçador (Sul Inferior)", 732, 1082], ["The Island", "Caverna da Neve", 442, 366], ["The Island", "Cavernas da Esperança Perdida", 1104, 618], ["The Island", "Cavernas da Fé Perdida", 228, 790], ["The Island", "Caverna Nordeste", 1110, 228], ["The Island", "Caverna Sul Superior", 758, 868], ["The Island", "Caverna Tek", 536, 546], ["Fjordur", "Caverna 1", 2108, 552], ["Fjordur", "Caverna 2", 2322, 422], ["Fjordur", "Caverna 3", 2160, 700], ["Fjordur", "Caverna Tek", 2340, 588], ["Valguero", "Caverna 1", 1018, 1748], ["Valguero", "Caverna 2", 818, 1830], ["Valguero", "Caverna 3", 560, 1848], ["Valguero", "Caverna Tek", 926, 1952], ["Ragnarok", "Caverna 1", 2228, 1992], ["Ragnarok", "Caverna 2", 2318, 1624], ["Ragnarok", "Caverna 3", 1924, 1744], ["Ragnarok", "Caverna Tek", 2036, 2120]]   # ilha, nome, x, z
const GEO := {"The Island": [29.819121447028436, 12.98449612403101, -8.346253229974167, 12.868217054263567], "Fjordur": [1700.2762430939226, 10.865561694290976, 124.21731123388582, 8.195211786372008], "Valguero": [170.0, 10.356536502546689, 1561.137521222411, 8.743633276740239], "Ragnarok": [1705.7522123893805, 10.442477876106196, 1475.7522123893805, 9.115044247787612]}   # ilha -> [x0, metros por lon, z0, metros por lat]  (x = x0 + lon*m; z = z0 + lat*m)
# <<< MAPA_GERADO
const BRIDGES := [Vector3(500, 330, 120), Vector3(380, 780, 95), Vector3(640, 790, 90), Vector3(330, 380, 90), Vector3(700, 380, 90)]
const ISLETS := [Vector3(330, 975, 22), Vector3(615, 985, 18), Vector3(905, 965, 20), Vector3(985, 640, 24), Vector3(25, 290, 22), Vector3(30, 760, 18), Vector3(700, 40, 20), Vector3(300, 30, 18)]
const RIVERS := [
	[Vector2(520, 520), Vector2(470, 580), Vector2(430, 640), Vector2(400, 720), Vector2(330, 800), Vector2(260, 880), Vector2(200, 970)],
	[Vector2(850, 380), Vector2(840, 470), Vector2(820, 560), Vector2(840, 650), Vector2(860, 740), Vector2(880, 830), Vector2(900, 960)],
	[Vector2(400, 260), Vector2(360, 340), Vector2(300, 420), Vector2(240, 500), Vector2(180, 570), Vector2(120, 640), Vector2(30, 700)],
]
const LAKES := [Vector3(350, 600, 26), Vector3(620, 560, 22), Vector3(480, 730, 30), Vector3(250, 640, 20), Vector3(740, 640, 24), Vector3(300, 350, 18), Vector3(700, 800, 26), Vector3(180, 860, 20)]
const TREE_MODELS := ["tree_a0", "tree_a1", "tree_a2", "tree_c0", "tree_c1", "palm0", "palm1", "tree_a3", "tree_a4", "tree_s0", "tree_s1", "tree_d0"]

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
			match biome_at(x, z):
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
				Biome.REDWOOD:
					if r < 0.34: t = 0; v = 9 + int(r2 * 2.0)
					elif r < 0.46: t = 3; v = int(r2 * 2.0)
					elif r < 0.52: t = 2; v = int(r2 * 4.0)
				Biome.SWAMP:
					if r < 0.2: t = 0; v = 2
					elif r < 0.42: t = 3; v = int(r2 * 2.0)
					elif r < 0.5: t = 2; v = 1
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
			if t < 0:
				continue
			if t == 0 and Util.hash2(gi, gj, 11) > 0.55:
				continue    # só ~55% das árvores: mundo mais leve e mais limpo
			var s: float = 0.85 + 0.45 * Util.hash2(gi, gj, 5) if t == 0 else (0.7 + 0.9 * Util.hash2(gi, gj, 5) if t == 1 else 0.8 + 0.5 * Util.hash2(gi, gj, 5))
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
