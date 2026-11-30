extends Node
## Autoload "Game": tudo que precisa sobreviver à morte.
## Quando o esqueleto morre, a cena é recarregada (inimigos voltam, estilo souls),
## mas fragmentos, upgrades, partes equipadas e a cruz ficam guardados aqui.

signal player_spawned(player: Player)
signal fragments_changed(value: int)
signal part_collected(part: BodyPart)
signal region_discovered(region_name: String)
signal rib_gained(new_max: int)   ## costela tirada de uma ossada (a HUD faz festa)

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

var death_screen: DeathScreen
var _respawning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	death_screen = DeathScreen.new()
	add_child(death_screen)
	# começa com as partes comuns, já equipadas
	for path in ["res://player/parts/cranio_comum.tres", "res://player/parts/coluna_comum.tres",
			"res://player/parts/braco_comum.tres"]:
		var part: BodyPart = load(path)
		owned.append(part)
		equipped[part.slot] = part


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
