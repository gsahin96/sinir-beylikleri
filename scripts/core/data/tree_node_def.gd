class_name TreeNodeDef
extends RefCounted
## Araştırma ağacının bir düğümü. Kaynak: data/research_tree.json › nodes

var id: String = ""
var name: String = ""
var description: String = ""
var branch: String = ""
## Kademe (1'den başlar).
var tier: int = 1
var max_level: int = 1
## Düğüm kimliği → o düğümün ulaşması gereken seviye.
var requires: Dictionary[String, int] = {}
## Seviye başına etkiler: {"type": String, "resource": String ("" = yok), "per_level": float}.
var effects: Array[Dictionary] = []


static func parse(p_id: String, d: Dictionary, path: String, check: DataCheck, tree: ResearchTreeDef,
		resource_ids: Array[String]) -> TreeNodeDef:
	check.check_keys(d, path, ["name", "description", "branch", "tier", "max_level", "requires", "effects"])
	var def := TreeNodeDef.new()
	def.id = p_id
	def.name = check.get_string(d, "name", path)
	def.description = check.get_string(d, "description", path, true)
	def.branch = check.get_string(d, "branch", path)
	if not def.branch.is_empty() and def.branch not in tree.branch_ids:
		check.error(DataCheck.join(path, "branch"), "'%s' tanımlı bir dal değil. Geçerli: %s" % [
				def.branch, ", ".join(tree.branch_ids)])
	def.tier = check.get_int(d, "tier", path, 1, maxi(1, tree.tiers.size()))
	def.max_level = check.get_int(d, "max_level", path, 1)
	if d.has("requires"):
		var src := check.get_dict(d, "requires", path)
		for req_id: String in DataCheck.data_keys(src):
			if req_id == p_id:
				check.error(DataCheck.join(path, "requires"), "düğüm kendisini gereksinim olarak gösteremez")
				continue
			def.requires[req_id] = check.get_int(src, req_id, DataCheck.join(path, "requires"), 1)
	var list := check.get_array(d, "effects", path, -1, 1)
	for i in list.size():
		var p := "%s.effects[%d]" % [path, i]
		var src := check.as_dict(list[i], p)
		check.check_keys(src, p, ["type", "resource", "per_level"])
		var type := check.get_string(src, "type", p)
		if not type.is_empty() and type not in ResearchTreeDef.EFFECT_TYPES:
			check.error(DataCheck.join(p, "type"), "'%s' bilinen bir etki değil. Geçerli: %s" % [
					type, ", ".join(ResearchTreeDef.EFFECT_TYPES)])
		var res_id := ""
		if type == "production":
			res_id = check.get_string(src, "resource", p)
			if not res_id.is_empty() and res_id not in resource_ids:
				check.error(DataCheck.join(p, "resource"), "'%s' tanımlı bir kaynak değil. Geçerli: %s" % [
						res_id, ", ".join(resource_ids)])
		elif src.has("resource"):
			check.error(DataCheck.join(p, "resource"), "yalnızca production etkisinde kullanılır")
		def.effects.append({"type": type, "resource": res_id, "per_level": check.get_number(src, "per_level", p, 0.0)})
	return def
