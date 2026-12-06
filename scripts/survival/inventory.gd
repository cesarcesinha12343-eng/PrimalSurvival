class_name Inventory
extends RefCounted
## Inventário por slots e peso. Operações transacionais: validam tudo antes de alterar.

var slots: Array = []
var size := 30
var max_weight := 150.0

func _init(n: int = 30, mw: float = 150.0) -> void:
	size = n
	max_weight = mw
	slots.clear()
	for i in n:
		slots.append({})

func weight() -> float:
	var w := 0.0
	for s in slots:
		if not s.is_empty():
			w += float(s.n) * float(Data.items[s.id].w)
	return w

func count(id: String) -> int:
	var c := 0
	for s in slots:
		if not s.is_empty() and s.id == id:
			c += int(s.n)
	return c

func room_for(id: String) -> int:
	var def: Dictionary = Data.items[id]
	var stack: int = def.stack
	var room := 0
	for s in slots:
		if s.is_empty():
			room += stack
		elif s.id == id:
			room += stack - int(s.n)
	var by_weight := int(floor((max_weight - weight()) / maxf(0.0001, float(def.w))))
	return maxi(0, mini(room, by_weight))

## Retorna quantas unidades NÃO couberam.
func add(id: String, n: int) -> int:
	if n <= 0 or not Data.items.has(id):
		return maxi(n, 0)
	var can := mini(n, room_for(id))
	var left := can
	var stack: int = Data.items[id].stack
	var dur: int = int(Data.items[id].get("dur", 0))
	for s in slots:
		if left <= 0:
			break
		if not s.is_empty() and s.id == id and int(s.n) < stack:
			var k := mini(left, stack - int(s.n))
			s.n = int(s.n) + k
			left -= k
	for i in slots.size():
		if left <= 0:
			break
		if slots[i].is_empty():
			var k := mini(left, stack)
			slots[i] = {"id": id, "n": k, "d": dur}
			left -= k
	return n - can

func remove(id: String, n: int) -> bool:
	if n <= 0 or count(id) < n:
		return false
	var left := n
	for i in range(slots.size() - 1, -1, -1):
		if left <= 0:
			break
		var s: Dictionary = slots[i]
		if not s.is_empty() and s.id == id:
			var k := mini(left, int(s.n))
			s.n = int(s.n) - k
			left -= k
			if int(s.n) <= 0:
				slots[i] = {}
	return true

func has_all(cost: Dictionary, mult: int = 1) -> bool:
	for id in cost:
		if count(id) < int(cost[id]) * mult:
			return false
	return true

func take_all(cost: Dictionary, mult: int = 1) -> bool:
	if not has_all(cost, mult):
		return false
	for id in cost:
		remove(id, int(cost[id]) * mult)
	return true

func swap_or_merge(a: int, b: int) -> bool:
	if a == b or a < 0 or b < 0 or a >= size or b >= size:
		return false
	var sa: Dictionary = slots[a]
	var sb: Dictionary = slots[b]
	if sa.is_empty():
		return false
	if not sb.is_empty() and sb.id == sa.id and int(Data.items[sa.id].stack) > 1:
		var k := mini(int(sa.n), int(Data.items[sa.id].stack) - int(sb.n))
		sb.n = int(sb.n) + k
		sa.n = int(sa.n) - k
		if int(sa.n) <= 0:
			slots[a] = {}
		return true
	slots[a] = sb
	slots[b] = sa
	return true

func take_slot(i: int, n: int = -1) -> Dictionary:
	if i < 0 or i >= size or slots[i].is_empty():
		return {}
	var s: Dictionary = slots[i]
	var k := int(s.n) if n < 0 else mini(n, int(s.n))
	var out := {"id": s.id, "n": k, "d": s.d}
	s.n = int(s.n) - k
	if int(s.n) <= 0:
		slots[i] = {}
	return out

func serialize() -> Array:
	var out := []
	for s in slots:
		out.append([] if s.is_empty() else [s.id, int(s.n), int(s.d)])
	return out

func deserialize(arr: Array) -> void:
	for i in size:
		slots[i] = {}
	for i in mini(arr.size(), size):
		var e: Array = arr[i]
		if e.size() >= 3 and Data.items.has(str(e[0])):
			slots[i] = {"id": str(e[0]), "n": int(e[1]), "d": int(e[2])}
