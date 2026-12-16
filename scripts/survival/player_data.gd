class_name PlayerData
extends RefCounted
## Estado do jogador: atributos por nível (como no ARK), engramas, inventário e necessidades.

const STAT_NAMES := {"hp": "Vida", "stam": "Estamina", "o2": "Fôlego", "food": "Comida", "water": "Água", "weight": "Peso", "melee": "Dano corpo a corpo", "speed": "Velocidade", "fort": "Fortitude", "craft": "Fabricação"}
const STAT_ORDER := ["hp", "stam", "o2", "food", "water", "weight", "melee", "speed", "fort", "craft"]

var pname := "Sobrevivente"
var inv := Inventory.new(30, 150.0)
var hp := 100.0
const HOT := 10   # slots da barra de acesso frequente (5 x 2, como no ARK)
var stam := 100.0
var food := 100.0
var water := 100.0
var temp := 37.0
var o2 := 100.0
var xp := 0
var lvl := 1
var sel := 0
var stat_pts := 0
var eng_pts := 0
var alloc := {"hp": 0, "stam": 0, "o2": 0, "food": 0, "water": 0, "weight": 0, "melee": 0, "speed": 0, "fort": 0, "craft": 0}
var learned := {}
var armor := {"head": "", "chest": "", "legs": "", "feet": ""}
var bed_pos := Vector3(-1, -1, -1)
var kills := 0
var tames := 0

func _init() -> void:
	for id in Data.engrams:
		if int(Data.engrams[id].cost) == 0:
			learned[id] = true
	_sync_weight()

func max_hp() -> float: return 100.0 + 10.0 * alloc.hp
func max_stam() -> float: return 100.0 + 10.0 * alloc.stam
func max_o2() -> float: return 100.0 + 10.0 * alloc.o2
func max_food() -> float: return 100.0 + 10.0 * alloc.food
func max_water() -> float: return 100.0 + 10.0 * alloc.water
func weight_cap() -> float: return 150.0 + 15.0 * alloc.weight
func melee_mul() -> float: return 1.0 + 0.05 * alloc.melee
func speed_mul() -> float: return 1.0 + 0.02 * alloc.speed
func fort() -> float: return 2.0 * alloc.fort
func craft_mul() -> float: return 1.0 + 0.1 * alloc.craft

func _sync_weight() -> void:
	inv.max_weight = weight_cap()

func held_id() -> String:
	var s: Dictionary = inv.slots[clampi(sel, 0, HOT - 1)]
	return "" if s.is_empty() else str(s.id)

func encumbered() -> bool:
	return inv.weight() > inv.max_weight * 0.85

func add_xp(n: int) -> bool:
	xp += n
	var up := false
	while xp >= Data.xp_needed(lvl) and lvl < 105:
		xp -= Data.xp_needed(lvl)
		lvl += 1
		stat_pts += 1
		eng_pts += 5 + lvl / 2
		up = true
	return up

func can_alloc(k: String) -> bool:
	return stat_pts > 0 and alloc.has(k)

func do_alloc(k: String) -> bool:
	if not can_alloc(k):
		return false
	alloc[k] += 1
	stat_pts -= 1
	match k:
		"hp": hp += 10.0
		"weight": _sync_weight()
	return true

func can_learn(id: String) -> bool:
	if learned.has(id) or not Data.engrams.has(id):
		return false
	var e: Dictionary = Data.engrams[id]
	return lvl >= int(e.lvl) and eng_pts >= int(e.cost)

func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	eng_pts -= int(Data.engrams[id].cost)
	learned[id] = true
	return true

func serialize() -> Dictionary:
	return {"name": pname, "inv": inv.serialize(), "hp": hp, "stam": stam, "food": food, "water": water, "temp": temp, "o2": o2,
		"xp": xp, "lvl": lvl, "sel": sel, "stat_pts": stat_pts, "eng_pts": eng_pts, "alloc": alloc.duplicate(), "learned": learned.keys(),
		"bed": [bed_pos.x, bed_pos.y, bed_pos.z], "kills": kills, "tames": tames, "armor": armor.duplicate()}

func deserialize(d: Dictionary) -> void:
	pname = str(d.get("name", pname))
	for k in alloc:
		alloc[k] = int(d.get("alloc", {}).get(k, 0))
	_sync_weight()
	inv.deserialize(d.get("inv", []))
	hp = float(d.get("hp", 100.0)); stam = float(d.get("stam", 100.0)); food = float(d.get("food", 100.0)); water = float(d.get("water", 100.0))
	temp = float(d.get("temp", 37.0)); o2 = float(d.get("o2", 100.0)); xp = int(d.get("xp", 0)); lvl = int(d.get("lvl", 1)); sel = int(d.get("sel", 0))
	stat_pts = int(d.get("stat_pts", 0)); eng_pts = int(d.get("eng_pts", 0)); kills = int(d.get("kills", 0)); tames = int(d.get("tames", 0))
	for id in d.get("learned", []):
		learned[str(id)] = true
	for k in armor:
		armor[k] = str(d.get("armor", {}).get(k, ""))
	var b: Array = d.get("bed", [-1, -1, -1])
	bed_pos = Vector3(float(b[0]), float(b[1]), float(b[2]))
