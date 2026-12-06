class_name SaveManager
extends RefCounted
## Salvamento seguro: arquivo temporário -> validação -> backup -> substituição.

const DIR := "user://saves"
const BACKUP_DIR := "user://saves/backups"

static func path(slot: String) -> String:
	return "%s/%s.json" % [DIR, slot]

static func exists(slot: String) -> bool:
	return FileAccess.file_exists(path(slot)) or FileAccess.file_exists(path(slot) + ".bak")

static func save(slot: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(DIR)
	var p := path(slot)
	var tmp := p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var chk := FileAccess.open(tmp, FileAccess.READ)
	if chk == null:
		return false
	var parsed: Variant = JSON.parse_string(chk.get_as_text())
	chk.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	if FileAccess.file_exists(p):
		make_backup(slot)
		DirAccess.copy_absolute(p, p + ".bak")
		DirAccess.remove_absolute(p)
	return DirAccess.rename_absolute(tmp, p) == OK

## Retorna {} se não existir ou estiver corrompido (tenta o backup antes).
static func load_slot(slot: String) -> Dictionary:
	for candidate in [path(slot), path(slot) + ".bak"]:
		if FileAccess.file_exists(candidate):
			var f := FileAccess.open(candidate, FileAccess.READ)
			if f == null:
				continue
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY and int(parsed.get("save_version", 0)) >= 2:
				if int(parsed.save_version) > GameSession.SAVE_VERSION:
					push_warning("Save de versão mais nova que o jogo: %s" % candidate)
					continue
				return parsed
	return {}

static func delete(slot: String) -> void:
	for p in [path(slot), path(slot) + ".bak", path(slot) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)

static func new_slot_id() -> String:
	var t := Time.get_datetime_dict_from_system()
	return "mundo_%04d%02d%02d_%02d%02d%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]

static func slot_info(id: String) -> Dictionary:
	var data := load_slot(id)
	var pl: Dictionary = data.get("player", {})
	return {"id": id, "mtime": FileAccess.get_modified_time(path(id)) if FileAccess.file_exists(path(id)) else 0, "day": int(data.get("day", 1)), "level": int(pl.get("lvl", pl.get("level", 1))), "ok": not data.is_empty()}

## Todos os mundos salvos (mais recente primeiro). Criar um mundo novo NUNCA apaga os outros.
static func list_slots() -> Array:
	var out := []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json"):
			out.append(slot_info(f.trim_suffix(".json")))
	out.sort_custom(func(a, b): return a.mtime > b.mtime)
	return out

static func latest() -> String:
	for i in list_slots():
		if i.ok:
			return str(i.id)
	return ""

static func list_backups(slot: String = "") -> Array:
	var out := []
	var d := DirAccess.open(BACKUP_DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json") and (slot == "" or f.begins_with(slot + "__")):
			out.append({"file": f, "slot": f.get_slice("__", 0), "mtime": FileAccess.get_modified_time(BACKUP_DIR + "/" + f)})
	out.sort_custom(func(a, b): return a.mtime > b.mtime)
	return out

## Cópia automática (no máximo 1 a cada 3 minutos por mundo; guarda as 10 mais recentes).
static func make_backup(slot: String) -> void:
	var p := path(slot)
	if not FileAccess.file_exists(p):
		return
	DirAccess.make_dir_recursive_absolute(BACKUP_DIR)
	var bl := list_backups(slot)
	if not bl.is_empty() and Time.get_unix_time_from_system() - float(bl[0].mtime) < 180.0:
		return
	var t := Time.get_datetime_dict_from_system()
	var nm := "%s__%04d%02d%02d_%02d%02d%02d.json" % [slot, t.year, t.month, t.day, t.hour, t.minute, t.second]
	DirAccess.copy_absolute(p, BACKUP_DIR + "/" + nm)
	bl = list_backups(slot)
	while bl.size() > 10:
		DirAccess.remove_absolute(BACKUP_DIR + "/" + str(bl.pop_back().file))

static func restore_backup(file: String) -> String:
	var id := new_slot_id() + "_r"
	DirAccess.make_dir_recursive_absolute(DIR)
	DirAccess.copy_absolute(BACKUP_DIR + "/" + file, path(id))
	return id
