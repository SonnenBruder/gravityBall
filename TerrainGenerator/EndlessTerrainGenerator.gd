class_name EndlessTerrainGenerator
extends Node2D

@export var target: Node2D
@export var chunk_width: float = 1024.0
@export var samples_per_chunk: int = 32
@export var visible_chunks_ahead: int = 4
@export var visible_chunks_behind: int = 2

@export var ground_base_y: float = 420.0
@export var ground_bottom_y: float = 900.0
@export var height_amplitude: float = 140.0
@export var noise_seed: int = 12345
@export var noise_frequency: float = 0.0015

@export_group("Curve Shape")
@export var curve_handle_length: float = 340.0
@export var slope_sample_distance: float = 128.0
@export var curve_bake_interval: float = 12.0

var _noise := FastNoiseLite.new()
var _chunks: Dictionary = {}

func _ready() -> void:
    _noise.seed = noise_seed
    _noise.frequency = noise_frequency

func _process(_delta: float) -> void:
    if target == null:
        return

    var center_chunk := floori(target.global_position.x / chunk_width)
    var first_chunk := center_chunk - visible_chunks_behind
    var last_chunk := center_chunk + visible_chunks_ahead

    for chunk_index in range(first_chunk, last_chunk + 1):
        if not _chunks.has(chunk_index):
            _chunks[chunk_index] = create_chunk(chunk_index)

    for chunk_index in _chunks.keys():
        if chunk_index < first_chunk or chunk_index > last_chunk:
            _chunks[chunk_index].queue_free()
            _chunks.erase(chunk_index)

func height_at(world_x: float) -> float:
    return ground_base_y + _noise.get_noise_1d(world_x) * height_amplitude

func create_chunk(chunk_index: int) -> Node2D:
    var chunk := Node2D.new()
    chunk.name = "TerrainChunk_%d" % chunk_index
    chunk.position.x = chunk_index * chunk_width
    add_child(chunk)

    var surface_points := create_curve_points(chunk_index)

    var polygon_points := PackedVector2Array(surface_points)
    polygon_points.append(Vector2(chunk_width, ground_bottom_y))
    polygon_points.append(Vector2(0.0, ground_bottom_y))

    var visual := Polygon2D.new()
    visual.polygon = polygon_points
    visual.color = Color(0.25, 0.45, 0.22)
    chunk.add_child(visual)

    var body := StaticBody2D.new()
    chunk.add_child(body)

    var collision := CollisionPolygon2D.new()
    collision.polygon = polygon_points
    body.add_child(collision)

    return chunk

func create_curve_points(chunk_index: int) -> PackedVector2Array:
    var curve := Curve2D.new()
    var start_x := chunk_index * chunk_width
    var end_x := start_x + chunk_width

    var start_y := height_at(start_x)
    var end_y := height_at(end_x)

    var start_slope := slope_at(start_x)
    var end_slope := slope_at(end_x)

    var start_point := Vector2(0.0, start_y)
    var end_point := Vector2(chunk_width, end_y)

    var start_out_handle := Vector2(
        curve_handle_length,
        start_slope * curve_handle_length
    )

    var end_in_handle := Vector2(
        -curve_handle_length,
        -end_slope * curve_handle_length
    )

    curve.bake_interval = curve_bake_interval
    curve.add_point(start_point, Vector2.ZERO, start_out_handle)
    curve.add_point(end_point, end_in_handle, Vector2.ZERO)

    return curve.get_baked_points()

func slope_at(world_x: float) -> float:
    var left_height := height_at(world_x - slope_sample_distance)
    var right_height := height_at(world_x + slope_sample_distance)
    return (right_height - left_height) / (slope_sample_distance * 2.0)