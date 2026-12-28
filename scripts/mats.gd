class_name Mats
## Every surface in the game, by name. Textures come from the set of this device: "pc" or "phone".

const SURFACE := preload("res://assets/shaders/surface.gdshader")
const WALL := preload("res://assets/shaders/wall.gdshader")
const GLASS := preload("res://assets/shaders/glass.gdshader")

## Building and furniture: scanned texture, then what years of use add (see surface.gdshader).
const SHOP := {
	"tiles": ["Tiles110", {"dust": 0.10, "grime": 0.75, "rough_mul": 0.62, "tint": Color(0.86, 0.78, 0.70), "wear": 0.0}],
	"cement": ["scuffed_cement", {"dust": 0.25, "grime": 0.6, "tint": Color(0.80, 0.78, 0.76), "wear": 0.0}],
	"plaster_plain": ["white_plaster_02", {"dust": 0.0, "grime": 0.6, "tint": Color(0.93, 0.87, 0.76), "wear": 0.0}],
	"wood": ["wood_cabinet_worn_long", {"turn": true, "saturation": 0.62, "tint": Color(1.30, 1.20, 1.10), "wear": 0.62, "wear_color": Color(0.50, 0.38, 0.26), "dust": 0.40, "rough_mul": 0.9, "tone": 0.6, "grime": 0.35}],
	"planks": ["wood_cabinet_worn_long", {"tint": Color(1.15, 1.0, 0.86), "wear": 0.6, "wear_color": Color(0.47, 0.30, 0.17), "dust": 0.4}],
	"painted_planks": ["distressed_painted_planks", {"saturation": 0.35, "tint": Color(0.50, 0.86, 0.80), "wear": 0.5, "dust": 0.2, "grime": 0.5}],
	"shutter": ["PaintedMetal012", {"tint": Color(0.56, 0.66, 0.60), "wear": 0.4, "wear_color": Color(0.45, 0.43, 0.41), "wear_metal": 0.9, "wear_rough": 0.45, "grime": 0.7, "tone": 0.3}],
	"green_metal": ["PaintedMetal006", {"tint": Color(0.80, 0.9, 0.85), "wear": 0.6, "wear_color": Color(0.35, 0.22, 0.14), "wear_rough": 0.85, "grime": 0.6}],
	"rust_metal": ["rusty_metal_02", {"tint": Color(0.6, 0.55, 0.5), "wear": 0.5, "wear_color": Color(0.4, 0.36, 0.33), "wear_metal": 0.8, "wear_rough": 0.5}],
	"green_paint": ["distressed_painted_planks", {"tint": Color(0.36, 0.56, 0.50), "wear": 0.7, "grime": 0.5, "dust": 0.25}],
	"pine": ["stained_pine", {"wear": 0.6, "dust": 0.35}],
	"steel": ["Metal009", {"wear": 0.0, "dust": 0.2, "grime": 0.4}],
	"brass": ["Metal007", {"wear": 0.0, "dust": 0.12, "grime": 0.45, "rough_mul": 0.7}],
	"white_metal": ["green_metal_rust", {"saturation": 0.05, "tint": Color(3.0, 2.9, 2.65), "wear": 0.55, "wear_color": Color(0.34, 0.20, 0.12), "wear_rough": 0.9, "dust": 0.2, "grime": 0.22}],
	"green_enamel": ["PaintedMetal006", {"tint": Color(0.55, 0.85, 0.75), "wear": 0.0, "dust": 0.3, "rough_mul": 0.6}],
	"rubber": ["scuffed_cement", {"tint": Color(0.10, 0.09, 0.08), "wear": 0.0, "dust": 0.2}],
	"cardboard": ["Cardboard004", {"wear": 0.3, "wear_color": Color(0.75, 0.63, 0.47), "dust": 0.3}],
	"paper": ["Paper005", {"wear": 0.0, "dust": 0.1}],
}
const WALLS := {
	"wall": {"line": 11.0},
	"wall_store": {"line": 0.0, "tint": Color(0.86, 0.80, 0.70), "stains": 0.9},
}

static var quality := "pc"                 ## which set of files this device uses
static var smaller_by := 0                 ## texture setting: leaves out this many of the finest steps of every picture
static var _made := {}
static var _small := {}


static func path(folder: String, file: String) -> String:
	return "res://assets/%s/%s/%s" % [folder, quality, file]


static func texture(folder: String, name: String, map: String) -> Texture2D:
	var p := path(folder, "%s_%s.jpg" % [name, map])
	return _fit(p) if ResourceLoader.exists(p) else null


## Fewer pixels, less memory: keeps only the smaller steps of a picture. Big ones lose most, small ones nothing.
static func _fit(p: String) -> Texture2D:
	var t: Texture2D = load(p)
	if smaller_by <= 0 or t.get_width() <= 512:
		return t
	if not _small.has(p):
		var im := t.get_image()
		var steps := mini(smaller_by, int(log(t.get_width() / 512.0) / log(2.0) + 0.01))
		if im == null or not im.has_mipmaps() or steps <= 0:
			return t
		var part := Image.create_from_data(im.get_width() >> steps, im.get_height() >> steps, true, im.get_format(), im.get_data().slice(im.get_mipmap_offset(steps)))
		_small[p] = ImageTexture.create_from_image(part)
	return _small[p]


static func find(name: String) -> Material:
	if not _made.has(name):
		_made[name] = _make(name)
	return _made[name]


static func _make(name: String) -> Material:
	var grunge := load("res://assets/shop/both/grunge.jpg")
	if SHOP.has(name):
		var m := ShaderMaterial.new()
		m.shader = SURFACE
		for map in ["diff", "nor", "arm"]:
			m.set_shader_parameter(map, texture("shop", SHOP[name][0], map))
		m.set_shader_parameter("grunge", grunge)
		for key in SHOP[name][1]:
			m.set_shader_parameter(key, SHOP[name][1][key])
		return m
	if WALLS.has(name):
		var m := ShaderMaterial.new()
		m.shader = WALL
		for map in ["diff", "nor", "arm"]:
			m.set_shader_parameter(map, texture("shop", "white_plaster_02", map))
			if map != "arm":
				m.set_shader_parameter(map + "2", texture("shop", "blue_plaster_weathered", map))
		m.set_shader_parameter("grunge", grunge)
		for key in WALLS[name]:
			m.set_shader_parameter(key, WALLS[name][key])
		return m
	if name == "glass_clear":
		var m := ShaderMaterial.new()
		m.shader = GLASS
		m.set_shader_parameter("grunge", grunge)
		return m
	# An ORM material without its texture counts as bare metal, so plain colours need the other kind.
	var plain: bool = name in ["candy", "beans", "bulb_glow", "tea"] or name.begins_with("robot_eye")
	var o: BaseMaterial3D = StandardMaterial3D.new() if plain else ORMMaterial3D.new()
	o.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if name == "candy":
		o.vertex_color_use_as_albedo = true
		o.vertex_color_is_srgb = true
		o.roughness = 0.32
		return o
	if name == "beans":
		o.vertex_color_use_as_albedo = true
		o.vertex_color_is_srgb = true
		o.roughness = 0.62
		return o
	if name == "bulb_glow":
		o.albedo_color = Color(1.0, 0.86, 0.62)
		o.emission_enabled = true
		o.emission = Color(1.0, 0.66, 0.34)
		o.emission_energy_multiplier = 9.0
		return o
	if name == "tea":
		o.albedo_color = Color(0.42, 0.10, 0.02)
		o.roughness = 0.08
		return o
	if name.begins_with("robot_eye"):
		var lit := name == "robot_eye"
		o.albedo_color = Color(1.0, 0.74, 0.38) if lit else Color(0.23, 0.15, 0.08)
		o.roughness = 0.12
		o.emission_enabled = lit
		o.emission = Color(1.0, 0.62, 0.26)
		o.emission_energy_multiplier = 5.0
		return o
	if name.begins_with("robot_color"):        # robot_color_3: the same printed tin in a player's colour
		var i := int(name.trim_prefix("robot_color_")) if name != "robot_color" else 0
		o.albedo_color = Color(Config.PLAYER_COLORS[i % Config.PLAYER_COLORS.size()])
		name = "robot"
	if name == "rope":
		name = "hessian_380"
	var folder := "robot" if name == "robot" else ("objects" if texture("objects", name, "diff") else "shop")
	o.albedo_texture = texture(folder, name, "diff")
	o.orm_texture = texture(folder, name, "arm")
	var n := texture(folder, name, "nor")
	if n:
		o.normal_enabled = true
		o.normal_texture = n
	if o.albedo_texture == null:
		push_error("no such surface: " + name)
	return o


## Gives a mesh its surfaces, by the names they had in Blender.
static func dress(mesh: ArrayMesh) -> ArrayMesh:
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i) == null:
			mesh.surface_set_material(i, find(mesh.surface_get_name(i)))
	return mesh
