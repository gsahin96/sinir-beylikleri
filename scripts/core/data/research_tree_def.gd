class_name ResearchTreeDef
extends RefCounted
## Medrese araştırma ağacı. Kaynak: data/research_tree.json (açıklama orada). Kurallar: ResearchTree.

## Bilinen etki türleri (kod bunları okur; bkz. ResearchTree.bonus).
const EFFECT_TYPES: Array[String] = ["production", "construction_time", "storage", "caravan_capacity", "caravan_speed",
		"attack", "defense", "training_time", "upkeep", "carry", "cavalry_attack", "infantry_defense", "march_speed",
		"hide", "village_defense", "revive_time", "hero_regen"]
## Azaltan etkiler (çarpan = 1 − toplam); en fazla bu kadar azaltılabilir (veride toplam bunu aşarsa hata).
const REDUCING_TYPES: Array[String] = ["construction_time", "training_time", "upkeep", "revive_time"]

var cost_growth: float = 1.0
var time_growth: float = 1.0
## Kademeler sırayla: {"cost": int, "time_sec": float}.
var tiers: Array[Dictionary] = []
var branch_ids: Array[String] = []
var branch_names: Dictionary[String, String] = {}
## Düğümler (verideki sırayla).
var node_ids: Array[String] = []
var nodes: Dictionary[String, TreeNodeDef] = {}


static func parse(d: Dictionary, check: DataCheck, resource_ids: Array[String]) -> ResearchTreeDef:
	check.check_keys(d, "", ["cost_growth", "time_growth", "tiers", "branches", "nodes"])
	var def := ResearchTreeDef.new()
	def.cost_growth = check.get_number(d, "cost_growth", "", 1.0)
	def.time_growth = check.get_number(d, "time_growth", "", 1.0)
	var tier_list := check.get_array(d, "tiers", "", -1, 1)
	for i in tier_list.size():
		var p := "tiers[%d]" % i
		var src := check.as_dict(tier_list[i], p)
		check.check_keys(src, p, ["cost", "time_sec"])
		def.tiers.append({"cost": check.get_int(src, "cost", p, 0), "time_sec": check.get_number(src, "time_sec", p, 0.001)})
	var branch_list := check.get_array(d, "branches", "", -1, 1)
	for i in branch_list.size():
		var p := "branches[%d]" % i
		var src := check.as_dict(branch_list[i], p)
		check.check_keys(src, p, ["id", "name"])
		var branch_id := check.get_string(src, "id", p)
		if branch_id in def.branch_ids:
			check.error(DataCheck.join(p, "id"), "'%s' dalı iki kez tanımlı" % branch_id)
		def.branch_ids.append(branch_id)
		def.branch_names[branch_id] = check.get_string(src, "name", p)
	var src_nodes := check.get_dict(d, "nodes", "")
	def.node_ids = DataCheck.data_keys(src_nodes)
	if d.has("nodes") and def.node_ids.is_empty():
		check.error("nodes", "en az bir düğüm tanımlanmalı")
	for id in def.node_ids:
		var p := DataCheck.join("nodes", id)
		def.nodes[id] = TreeNodeDef.parse(id, check.as_dict(src_nodes[id], p), p, check, def, resource_ids)
	# Gereksinimler: var olan, daha düşük kademedeki düğüm ve onun en yüksek seviyesini aşmayan seviye (döngü olamaz).
	for id in def.node_ids:
		var node := def.nodes[id]
		for req_id: String in node.requires:
			var p := "nodes.%s.requires.%s" % [id, req_id]
			if not def.nodes.has(req_id):
				check.error(p, "'%s' tanımlı bir düğüm değil" % req_id)
				continue
			if def.nodes[req_id].tier >= node.tier:
				check.error(p, "gereken düğüm daha düşük bir kademede olmalı")
			if node.requires[req_id] > def.nodes[req_id].max_level:
				check.error(p, "%d istenmiş ama %s en fazla seviye %d olabilir" % [
						node.requires[req_id], req_id, def.nodes[req_id].max_level])
	# Azaltan etkiler tamamlanınca %100'e ulaşmamalı.
	for type in REDUCING_TYPES:
		var total := 0.0
		for id in def.node_ids:
			for e in def.nodes[id].effects:
				if e["type"] == type:
					total += float(e["per_level"]) * def.nodes[id].max_level
		if total >= 1.0:
			check.error("nodes", "'%s' etkilerinin toplamı en yüksek seviyelerde %%100'e ulaşıyor" % type)
	return def


## Düğümün bulunduğu kademenin kuralları (kademe 1'den başlar).
func tier_rules(node_id: String) -> Dictionary:
	return tiers[nodes[node_id].tier - 1]


## Dalın düğümleri (verideki sırayla).
func nodes_in_branch(branch_id: String) -> Array[TreeNodeDef]:
	var result: Array[TreeNodeDef] = []
	for id in node_ids:
		if nodes[id].branch == branch_id:
			result.append(nodes[id])
	return result
