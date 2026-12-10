class_name Roster
extends RefCounted
## The player's soldiers. Each soldier is an individual with a name and EXP,
## stored as a plain Dictionary so it saves to JSON trivially:
##   {"id": int, "type": String, "name": String, "xp": int, "kills": int}

const NAMES := [
	"Pip", "Bram", "Tilda", "Wenna", "Osric", "Mabel", "Hob", "Elsie", "Corwin", "Nell",
	"Jory", "Bess", "Alric", "Dunstan", "Maud", "Tobin", "Rowan", "Hilde", "Gareth", "Ivy",
	"Fenn", "Odo", "Petra", "Wat", "Agnes", "Cuthbert", "Liesl", "Merrick", "Sybil", "Tam",
]

var soldiers: Array = []
var next_id := 1


func add(type: String, count: int = 1, rng: RandomNumberGenerator = null) -> Array:
	var added: Array = []
	for i in count:
		var nm: String = NAMES[(next_id * 7 + (rng.randi() if rng else 0)) % NAMES.size()]
		var s := {"id": next_id, "type": type, "name": nm, "xp": 0, "kills": 0}
		next_id += 1
		soldiers.append(s)
		added.append(s)
	return added


func get_soldier(id: int) -> Dictionary:
	for s in soldiers:
		if s["id"] == id:
			return s
	return {}


func remove(id: int) -> void:
	for i in soldiers.size():
		if soldiers[i]["id"] == id:
			soldiers.remove_at(i)
			return


func count() -> int:
	return soldiers.size()


func count_by_type() -> Dictionary:
	var out := {}
	for s in soldiers:
		out[s["type"]] = out.get(s["type"], 0) + 1
	return out


func is_ready_to_upgrade(s: Dictionary) -> bool:
	var d := TroopDefs.get_def(s["type"])
	return not d["upgrades"].is_empty() and s["xp"] >= d["upgrade_xp"]


func ready_to_upgrade_count() -> int:
	var n := 0
	for s in soldiers:
		if is_ready_to_upgrade(s):
			n += 1
	return n


func add_xp(id: int, amount: int) -> void:
	var s := get_soldier(id)
	if not s.is_empty():
		s["xp"] += amount


## Changes soldier type. Gold is handled by GameState; this only checks EXP rules.
func upgrade(id: int, to_type: String) -> bool:
	var s := get_soldier(id)
	if s.is_empty() or not is_ready_to_upgrade(s):
		return false
	var d := TroopDefs.get_def(s["type"])
	if not to_type in d["upgrades"]:
		return false
	s["xp"] -= d["upgrade_xp"]
	s["type"] = to_type
	return true


## Soldiers sorted strongest first, used to pick who goes into battle.
func deployment_order() -> Array:
	var list := soldiers.duplicate()
	list.sort_custom(func(a, b): return TroopDefs.get_def(a["type"])["tier"] > TroopDefs.get_def(b["type"])["tier"])
	return list


func to_data() -> Dictionary:
	return {"next_id": next_id, "soldiers": soldiers.duplicate(true)}


func from_data(d: Dictionary) -> void:
	next_id = int(d.get("next_id", 1))
	soldiers.clear()
	for s in d.get("soldiers", []):
		soldiers.append({
			"id": int(s["id"]), "type": str(s["type"]), "name": str(s["name"]),
			"xp": int(s.get("xp", 0)), "kills": int(s.get("kills", 0)),
		})
