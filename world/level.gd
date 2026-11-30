extends Node2D
## Script da fase: põe o esqueleto para sair do túmulo e recoloca a cruz da última morte.

const DEATH_CROSS := preload("res://world/death_cross.tscn")

@export var rise_on_start := true   ## também sai do túmulo ao abrir o jogo (não só ao morrer)
@export var camera_bounds: TileMapLayer   ## a câmera não sai da área desta camada de tiles
@export var ambient_motes := false        ## poeirinha flutuando no ar


var _map_info = null
var _reveal_timer := 0.0

## Luz ambiente: caverna (escuro arroxeado) e cemitério (luar azulado). Troca suave pela posição.
const CAVE_LIGHT := Color(0.42, 0.39, 0.5)
const OUTDOOR_LIGHT := Color(0.6, 0.62, 0.8)
var _outdoor_rects: Array[Rect2] = []
var _outdoor := -1.0          # 0 = caverna, 1 = ao ar livre (-1 = ainda não calculado)
var _wind: AudioStreamPlayer
var _wisps: CPUParticles2D
var _motes: CPUParticles2D


func _ready() -> void:
	for r in get_tree().get_nodes_in_group("map_region"):
		var region: Area2D = r
		region.body_entered.connect(func(b): if b is Player: Game.enter_region(region.get_meta("region_name")))
	if Game.has_cross():
		var c := DEATH_CROSS.instantiate()
		add_child(c)
		c.global_position = Game.cross.position

	var player := get_tree().get_first_node_in_group("player") as Player
	var grave := get_tree().get_first_node_in_group("grave") as Grave
	var coffin := _bench_coffin()
	if player and coffin:
		player.start_from_coffin(coffin)
	elif player and grave and (rise_on_start or Game.deaths > 0):
		player.global_position = grave.spawn_position()
		player.start_rise()
		grave.play_rise()
	if player and camera_bounds:
		_apply_camera_limits(player.camera)
		player.camera.snap()
	if player and ambient_motes:
		_add_motes(player.camera)
	for r in get_tree().get_nodes_in_group("map_region"):
		if r.get_meta("outdoor", false):
			var shape := (r.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
			_outdoor_rects.append(Rect2(r.global_position - shape.size / 2.0, shape.size))
	if player and not _outdoor_rects.is_empty():
		_setup_outdoor(player.camera)
		_update_outdoor(1.0, true)


func _bench_coffin() -> Coffin:
	if Game.bench == "":
		return null
	for c in get_tree().get_nodes_in_group("coffin"):
		if c.coffin_id == Game.bench:
			return c
	return null


# ---------- MAPA ----------

## Dados para a página MAPA: retângulo da fase, tipo de cada tile e regiões. null se a fase não tem mapa.
func map_info():
	if _map_info == null and camera_bounds:
		_map_info = _build_map_info()
	return _map_info


func _build_map_info() -> Dictionary:
	var rect := camera_bounds.get_used_rect()
	var w := rect.size.x
	var cells := PackedByteArray()
	cells.resize(w * rect.size.y)
	cells.fill(0)
	for c in camera_bounds.get_used_cells():
		var ac := camera_bounds.get_cell_atlas_coords(c)
		var platform := camera_bounds.get_cell_source_id(c) == 0 and ac.y == 0 and ac.x >= 5
		cells[(c.y - rect.position.y) * w + (c.x - rect.position.x)] = 2 if platform else 1
	var tile := camera_bounds.tile_set.tile_size.x
	var regions := []
	for r in get_tree().get_nodes_in_group("map_region"):
		var shape := (r.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
		var tl: Vector2 = (r.global_position - shape.size / 2.0) / tile
		regions.append({"name": r.get_meta("region_name"),
			"rect": Rect2i(Vector2i(tl.round()), Vector2i((shape.size / tile).round()))})
	return {"rect": rect, "cells": cells, "regions": regions, "tile": tile}


func _physics_process(delta: float) -> void:
	if not _outdoor_rects.is_empty():
		_update_outdoor(delta, false)
	if camera_bounds == null or not Game.has_player():
		return
	_reveal_timer -= delta
	if _reveal_timer > 0.0:
		return
	_reveal_timer = 0.2
	var tile: int = map_info().tile
	Game.reveal(self, Vector2i((Game.player.global_position / tile).floor()), 16, 10)


func _apply_camera_limits(cam: Camera2D) -> void:
	var rect := camera_bounds.get_used_rect()
	var tile := camera_bounds.tile_set.tile_size
	cam.limit_left = rect.position.x * tile.x
	cam.limit_top = rect.position.y * tile.y
	cam.limit_right = rect.end.x * tile.x
	cam.limit_bottom = rect.end.y * tile.y


func _add_motes(cam: Camera2D) -> void:
	var p := CPUParticles2D.new()
	p.amount = 40
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(260, 150)
	p.direction = Vector2(0.3, -1)
	p.spread = 60.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 8.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.85, 0.8, 0.75, 0.35)
	p.z_index = 3
	cam.add_child(p)


# ---------- AO AR LIVRE x CAVERNA ----------

func _is_outdoor(pos: Vector2) -> bool:
	for r in _outdoor_rects:
		if r.has_point(pos):
			return true
	return false


func _update_outdoor(delta: float, instant: bool) -> void:
	if not Game.has_player():
		return
	var target := 1.0 if _is_outdoor(Game.player.global_position) else 0.0
	_outdoor = target if instant or _outdoor < 0.0 else move_toward(_outdoor, target, delta / 1.5)
	var k := _outdoor
	var cm := get_node_or_null("Escuridao") as CanvasModulate
	if cm:
		cm.color = CAVE_LIGHT.lerp(OUTDOOR_LIGHT, k)
	for n in get_tree().get_nodes_in_group("outdoor_bg"):
		n.visible = k > 0.01
		n.modulate.a = k
	for n in get_tree().get_nodes_in_group("outdoor_fg"):
		n.visible = k > 0.01
		n.modulate.a = k
	for n in get_tree().get_nodes_in_group("cave_bg"):
		n.visible = k < 0.99
		n.modulate.a = 1.0 - k
	if _wind:
		_wind.volume_db = lerpf(-60.0, -16.0, k)
	if _wisps:
		_wisps.emitting = k > 0.5
	if _motes:
		_motes.emitting = k < 0.5


# Vento ao fundo e vaga-lumes fantasmas (só lá fora)
func _setup_outdoor(cam: Camera2D) -> void:
	_wind = AudioStreamPlayer.new()
	var stream := load("res://audio/sfx/wind_loop.wav") as AudioStreamWAV
	if stream:
		stream = stream.duplicate()
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = int(stream.get_length() * stream.mix_rate)
		_wind.stream = stream
		_wind.bus = &"SFX"
		_wind.volume_db = -60.0
		add_child(_wind)
		_wind.play()
	_wisps = CPUParticles2D.new()
	_wisps.amount = 14
	_wisps.lifetime = 6.0
	_wisps.preprocess = 6.0
	_wisps.texture = preload("res://art/fx/ember.png")
	_wisps.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_wisps.emission_rect_extents = Vector2(260, 70)
	_wisps.position = Vector2(0, 50)
	_wisps.direction = Vector2(0.2, -1)
	_wisps.spread = 180.0
	_wisps.gravity = Vector2.ZERO
	_wisps.initial_velocity_min = 3.0
	_wisps.initial_velocity_max = 10.0
	_wisps.scale_amount_min = 0.6
	_wisps.scale_amount_max = 1.0
	var grad := Gradient.new()
	grad.set_color(0, Color(0.6, 1.0, 0.85, 0.0))
	grad.add_point(0.3, Color(0.6, 1.0, 0.85, 0.8))
	grad.add_point(0.7, Color(0.6, 1.0, 0.85, 0.6))
	grad.set_color(grad.get_point_count() - 1, Color(0.6, 1.0, 0.85, 0.0))
	_wisps.color_ramp = grad
	_wisps.z_index = 3
	cam.add_child(_wisps)
	for c in cam.get_children():
		if c is CPUParticles2D and c != _wisps:
			_motes = c

