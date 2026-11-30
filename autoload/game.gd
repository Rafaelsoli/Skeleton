extends Node
## Autoload "Game": tudo que precisa sobreviver à morte.
## Quando o esqueleto morre, a cena é recarregada (inimigos voltam, estilo souls),
## mas fragmentos, upgrades, partes equipadas e a cruz ficam guardados aqui.

signal player_spawned(player: Player)
signal fragments_changed(value: int)
signal part_collected(part: BodyPart)
signal region_discovered(region_name: String)
signal rib_gained(new_max: int)   ## costela tirada de uma ossada (a HUD faz festa)
signal rested(first_time: bool)   ## descansou num caixão (a HUD mostra "jogo salvo")

const CROSS_SEARCH_DISTANCE := 400.0
const DEATH_SCREEN_DELAY := 1.1   ## tempo vendo a animação de morte antes do escuro

var player: Player
var fragments := 0
var extra_ribs := 0
var equipped := {}    ## BoneHealth.Bone -> BodyPart
var owned: Array[BodyPart] = []   ## coleção de ossos (como os amuletos do HK): troca no inventário
var pickups := {}     ## id do item -> BodyPart que ficou no chão, ou null se foi coletado
var cross := {}       ## {"position": Vector2, "fragments": int}; vazio = sem cruz
var deaths := 0
var explored := {}        ## cena -> PackedByteArray (1 = tile já visto) para o mapa
var discovered := {}      ## regiões já descobertas (o título só aparece na 1ª vez)
var current_region := ""
var bench := ""           ## id do último caixão em que descansou (onde renasce); vazio = túmulo
var lit_fires := {}       ## fogueiras já acesas (id do caixão -> true)

## Save em disco. Desligado nos testes e no montador de fase (eles não podem mexer no save).
var save_enabled := true
var save_path := "user://ossuario_save.json"
const SAVE_VERSION := 1

var death_screen: DeathScreen
var _respawning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	death_screen = DeathScreen.new()
	add_child(death_screen)
	var args := OS.get_cmdline_user_args()
	for a in ["--selftest", "--maptest", "--build-level", "--shots"]:
		if a in args:
			save_enabled = false
	if "--novo-jogo" in args:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	# começa com as partes comuns, já equipadas
	for path in ["res://player/parts/cranio_comum.tres", "res://player/parts/coluna_comum.tres",
			"res://player/parts/braco_comum.tres"]:
		var part: BodyPart = load(path)
		owned.append(part)
		equipped[part.slot] = part
	if save_enabled:
		load_game()


func register_player(p: Player) -> void:
	player = p
	player_spawned.emit(p)


func has_player() -> bool:
	return is_instance_valid(player)


func is_respawning() -> bool:
	return _respawning


# ---------- FRAGMENTOS (moeda) ----------

func add_fragments(amount: int) -> void:
	fragments = maxi(fragments + amount, 0)
	fragments_changed.emit(fragments)


# ---------- COLEÇÃO DE OSSOS ----------

func owns(part: BodyPart) -> bool:
	return part in owned


## Item de chão pego: vai para a coleção (equipa pelo inventário, com Tab).
func collect_part(part: BodyPart) -> void:
	if part == null or owns(part):
		return
	owned.append(part)
	part_collected.emit(part)
	save_game()


func owned_for_slot(slot: BoneHealth.Bone) -> Array[BodyPart]:
	var list: Array[BodyPart] = []
	for p in owned:
		if p.slot == slot:
			list.append(p)
	return list


# ---------- MAPA E REGIÕES ----------

func explored_for(level: Node) -> PackedByteArray:
	var info: Dictionary = level.map_info()
	var n: int = info.rect.size.x * info.rect.size.y
	var key: String = level.scene_file_path
	if not explored.has(key) or explored[key].size() != n:
		var a := PackedByteArray()
		a.resize(n)
		a.fill(0)
		explored[key] = a
	return explored[key]


## Marca como visto um retângulo de tiles em volta de `cell` (coordenadas de tile do mundo).
func reveal(level: Node, cell: Vector2i, rx: int, ry: int) -> void:
	var info: Dictionary = level.map_info()
	var rect: Rect2i = info.rect
	var a := explored_for(level)
	var w := rect.size.x
	for y in range(maxi(cell.y - ry, rect.position.y), mini(cell.y + ry + 1, rect.end.y)):
		for x in range(maxi(cell.x - rx, rect.position.x), mini(cell.x + rx + 1, rect.end.x)):
			a[(y - rect.position.y) * w + (x - rect.position.x)] = 1
	explored[level.scene_file_path] = a


func enter_region(region_name: String) -> void:
	current_region = region_name
	if not discovered.has(region_name):
		discovered[region_name] = true
		region_discovered.emit(region_name)


# ---------- CRUZ DA MORTE ----------

func has_cross() -> bool:
	return not cross.is_empty()


## A cruz foi quebrada: devolve os fragmentos que estavam nela e some com ela.
func take_cross_fragments() -> int:
	var amount: int = cross.get("fragments", 0)
	cross = {}
	return amount


# ---------- MORTE ----------

## Chamado pelo Player. Se já existia uma cruz, os fragmentos dela se perdem (como a sombra do HK).
func player_died(p: Player) -> void:
	if _respawning:
		return
	_respawning = true
	deaths += 1
	var lost := fragments
	cross = {"position": _cross_position(p), "fragments": lost, "eye_color": p.eye_color()}
	fragments = 0
	fragments_changed.emit(fragments)
	save_game()   # morrer também fica gravado (não dá para "desmorrer" fechando o jogo)

	await get_tree().create_timer(DEATH_SCREEN_DELAY, true, false, true).timeout
	await death_screen.fade_in(lost)
	HitStop.reset()
	get_tree().reload_current_scene()
	await get_tree().scene_changed
	_respawning = false
	death_screen.fade_out()


# Chão logo abaixo de onde morreu; se morreu sobre um buraco, usa o último lugar firme.
func _cross_position(p: Player) -> Vector2:
	var space := p.get_world_2d().direct_space_state
	for from in [p.global_position, p.last_safe_position]:
		var query := PhysicsRayQueryParameters2D.create(
			from, from + Vector2(0, CROSS_SEARCH_DISTANCE), Layers.bit(Layers.WORLD))
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			return hit.position
	return p.last_safe_position + Vector2(0, 10)


# ---------- DESCANSO E SAVE ----------

## Descansou num caixão: vira o ponto de renascer e grava o jogo.
func rest_at(coffin_id: String) -> void:
	var first := not lit_fires.has(coffin_id)
	bench = coffin_id
	lit_fires[coffin_id] = true
	save_game()
	rested.emit(first)


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> bool:
	if not save_enabled:
		return false
	var eq := {}
	for slot in equipped:
		eq[str(int(slot))] = equipped[slot].resource_path
	var picks := {}
	for id in pickups:
		picks[id] = pickups[id].resource_path if pickups[id] is BodyPart else null
	var exp := {}
	for key in explored:
		exp[key] = Marshalls.raw_to_base64(explored[key])
	var cr := {}
	if has_cross():
		var pos: Vector2 = cross.position
		cr = {"x": pos.x, "y": pos.y, "fragments": cross.fragments,
			"eye": (cross.get("eye_color", Color(0, 0, 0, 0)) as Color).to_html()}
	var data := {
		"version": SAVE_VERSION, "fragments": fragments, "extra_ribs": extra_ribs, "deaths": deaths,
		"owned": owned.map(func(p: BodyPart): return p.resource_path),
		"equipped": eq, "pickups": picks, "cross": cr, "explored": exp,
		"discovered": discovered.keys(), "bench": bench, "lit_fires": lit_fires.keys(),
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Não deu para salvar em %s" % save_path)
		return false
	f.store_string(JSON.stringify(data, "\t"))
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(data) != TYPE_DICTIONARY or int(data.get("version", 0)) != SAVE_VERSION:
		push_warning("Save inválido ou de outra versão: ignorado")
		return false
	fragments = int(data.fragments)
	extra_ribs = int(data.extra_ribs)
	deaths = int(data.deaths)
	owned.clear()
	for path in data.owned:
		var part := load(path) as BodyPart
		if part:
			owned.append(part)
	for key in data.equipped:
		var part := load(data.equipped[key]) as BodyPart
		if part:
			equipped[int(key)] = part
	pickups.clear()
	for id in data.pickups:
		var v = data.pickups[id]
		pickups[id] = load(v) as BodyPart if v is String else null
	cross = {}
	var cr: Dictionary = data.cross
	if not cr.is_empty():
		cross = {"position": Vector2(cr.x, cr.y), "fragments": int(cr.fragments), "eye_color": Color.html(cr.eye)}
	explored.clear()
	for key in data.explored:
		explored[key] = Marshalls.base64_to_raw(data.explored[key])
	discovered.clear()
	for r in data.discovered:
		discovered[r] = true
	bench = data.bench
	lit_fires.clear()
	for id in data.lit_fires:
		lit_fires[id] = true
	return true


## Começa do zero (Debug F9 / --novo-jogo).
func reset_game() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	var keep := save_enabled
	save_enabled = false
	fragments = 0
	extra_ribs = 0
	deaths = 0
	owned.clear()
	equipped.clear()
	pickups.clear()
	cross = {}
	explored.clear()
	discovered.clear()
	bench = ""
	lit_fires.clear()
	for path in ["res://player/parts/cranio_comum.tres", "res://player/parts/coluna_comum.tres",
			"res://player/parts/braco_comum.tres"]:
		var part: BodyPart = load(path)
		owned.append(part)
		equipped[part.slot] = part
	save_enabled = keep

