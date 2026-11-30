extends Node2D
## Script da fase: põe o esqueleto para sair do túmulo e recoloca a cruz da última morte.

const DEATH_CROSS := preload("res://world/death_cross.tscn")

@export var rise_on_start := true   ## também sai do túmulo ao abrir o jogo (não só ao morrer)
@export var camera_bounds: TileMapLayer   ## a câmera não sai da área desta camada de tiles
@export var ambient_motes := false        ## poeirinha flutuando no ar


var _map_info = null
var _reveal_timer := 0.0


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
	if player and grave and (rise_on_start or Game.deaths > 0):
		player.global_position = grave.spawn_position()
		player.start_rise()
		grave.play_rise()
	if player and camera_bounds:
		_apply_camera_limits(player.camera)
		player.camera.snap()
	if player and ambient_motes:
		_add_motes(player.camera)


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
		cells[(c.y - rect.position.y) * w + (c.x - rect.position.x)] = 2 if (ac.y == 0 and ac.x >= 5) else 1
	var tile := camera_bounds.tile_set.tile_size.x
	var regions := []
	for r in get_tree().get_nodes_in_group("map_region"):
		var shape := (r.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
		var tl: Vector2 = (r.global_position - shape.size / 2.0) / tile
		regions.append({"name": r.get_meta("region_name"),
			"rect": Rect2i(Vector2i(tl.round()), Vector2i((shape.size / tile).round()))})
	return {"rect": rect, "cells": cells, "regions": regions, "tile": tile}


func _physics_process(delta: float) -> void:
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
