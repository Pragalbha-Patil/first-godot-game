class_name PlayerDarkness
extends CanvasLayer

var player: Node2D
var visibility_radius := 235.0
var soft_edge := 115.0
var darkness_alpha := 0.93
var _material: ShaderMaterial


func _ready() -> void:
	layer = 8
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform vec2 light_position = vec2(0.5);
uniform float aspect = 1.7777778;
uniform float radius = 0.22;
uniform float softness = 0.10;
uniform float darkness = 0.93;
void fragment() {
	vec2 delta = UV - light_position;
	delta.x *= aspect;
	float distance_from_light = length(delta);
	float alpha = smoothstep(radius, radius + softness, distance_from_light) * darkness;
	COLOR = vec4(0.015, 0.01, 0.025, alpha);
}
"""
	_material = ShaderMaterial.new()
	_material.shader = shader
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _material
	add_child(rect)


func _process(_delta: float) -> void:
	if player == null or _material == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var screen_position := player.get_global_transform_with_canvas().origin
	_material.set_shader_parameter("light_position", screen_position / viewport_size)
	_material.set_shader_parameter("aspect", viewport_size.x / viewport_size.y)
	_material.set_shader_parameter("radius", visibility_radius / viewport_size.y)
	_material.set_shader_parameter("softness", soft_edge / viewport_size.y)
	_material.set_shader_parameter("darkness", darkness_alpha)
