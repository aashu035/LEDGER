extends RefCounted
## Tiled, channel-packed surface data. R is low frequency wear, G is grit,
## BA are signed height gradients biased by 0.5. No color conversion.

static func _make(shader: Shader) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	result.set_shader_parameter("fields", preload("res://shift/surface_fields.res"))
	return result


static func metal(tint: String, roughness: float, metallic: float, table := false) -> ShaderMaterial:
	var result := _make(preload("res://shift/metal.gdshader"))
	result.set_shader_parameter("base", Color(tint))
	result.set_shader_parameter("gloss", 1.0 - roughness)
	result.set_shader_parameter("metal", metallic)
	result.set_shader_parameter("table", table)
	return result


static func memory() -> ShaderMaterial:
	var result := _make(preload("res://shift/memory.gdshader"))
	result.set_shader_parameter("skyline", preload("res://shift/city.png"))
	return result


static func wool(tint: String) -> ShaderMaterial:
	var result := _make(preload("res://shift/weave.gdshader"))
	result.set_shader_parameter("dye", Color(tint))
	return result
