class_name Kinds
## The kinds of things a player can become: 24 on each map. Real things and players use exactly the same mesh, surfaces and shape.
## size: small, medium or large. box: the solid shape in units (width, height, depth), or cylinder: (radius, height).

enum { SMALL, MEDIUM, LARGE }

const ALL := {
	"can": {"size": SMALL, "cylinder": Vector2(0.33, 1.15), "sound": "tin", "looks": 3},
	"soda_bottle": {"size": SMALL, "cylinder": Vector2(0.31, 2.4), "sound": "glass", "looks": 2},
	"tuna_tin": {"size": SMALL, "cylinder": Vector2(0.50, 0.42), "sound": "tin"},
	"tea_box": {"size": SMALL, "box": Vector3(1.05, 1.40, 0.68), "sound": "cardboard"},
	"matchbox": {"size": SMALL, "box": Vector3(1.32, 0.42, 0.76), "sound": "cardboard"},
	"soap_bar": {"size": SMALL, "box": Vector3(1.04, 0.41, 0.68), "sound": "cardboard"},
	"tea_glass": {"size": SMALL, "cylinder": Vector2(0.36, 0.96), "sound": "glass"},
	"bulb_box": {"size": SMALL, "box": Vector3(0.69, 1.13, 0.69), "sound": "cardboard"},
	"tea_tin": {"size": MEDIUM, "box": Vector3(1.18, 1.75, 1.18), "sound": "tin"},
	"biscuit_tin": {"size": MEDIUM, "cylinder": Vector2(1.18, 0.85), "sound": "tin"},
	"sweets_jar": {"size": MEDIUM, "cylinder": Vector2(0.78, 2.05), "sound": "glass"},
	"alarm_clock": {"size": MEDIUM, "box": Vector3(1.30, 1.74, 0.64), "sound": "tin"},
	"radio": {"size": MEDIUM, "box": Vector3(3.36, 2.10, 0.84), "sound": "wood"},
	"kettle": {"size": MEDIUM, "cylinder": Vector2(1.02, 2.56), "sound": "tin"},
	"coffee_pot": {"size": MEDIUM, "cylinder": Vector2(0.58, 1.40), "sound": "tin"},
	"oil_lantern": {"size": MEDIUM, "cylinder": Vector2(0.54, 2.90), "sound": "tin"},
	"enamel_pot": {"size": MEDIUM, "cylinder": Vector2(0.92, 1.78), "sound": "tin"},
	"detergent_box": {"size": MEDIUM, "box": Vector3(1.78, 2.46, 0.74), "sound": "cardboard"},
	"bottle_crate": {"size": LARGE, "box": Vector3(4.80, 2.70, 2.60), "sound": "wood"},
	"cardboard_box": {"size": LARGE, "box": Vector3(3.40, 2.95, 4.55), "sound": "cardboard"},
	"rice_sack": {"size": LARGE, "box": Vector3(3.20, 4.55, 2.05), "sound": "sack"},
	"paint_bucket": {"size": LARGE, "cylinder": Vector2(1.42, 2.90), "sound": "tin"},
	"oil_tin": {"size": LARGE, "box": Vector3(2.32, 3.60, 2.32), "sound": "tin"},
	"wooden_stool": {"size": LARGE, "cylinder": Vector2(2.0, 4.36), "sound": "wood"},
	# only in the flat
	"candlestick": {"size": SMALL, "cylinder": Vector2(0.50, 2.2), "sound": "wood", "maps": ["flat"]},
	"coffee_cup": {"size": SMALL, "cylinder": Vector2(0.74, 0.83), "sound": "glass", "maps": ["flat"]},
	"book": {"size": SMALL, "box": Vector3(1.55, 0.42, 2.25), "sound": "cardboard", "maps": ["flat"]},
	"photo_frame": {"size": MEDIUM, "box": Vector3(2.01, 2.50, 1.00), "sound": "wood", "maps": ["flat"]},
	"table_clock": {"size": MEDIUM, "box": Vector3(3.83, 1.80, 1.41), "sound": "wood", "maps": ["flat"]},
	"flower_jug": {"size": MEDIUM, "box": Vector3(2.76, 2.11, 1.68), "sound": "glass", "maps": ["flat"]},
	"suitcase": {"size": LARGE, "box": Vector3(5.13, 4.21, 1.77), "sound": "sack", "maps": ["flat"]},
	"pouf": {"size": LARGE, "box": Vector3(4.78, 3.37, 3.35), "sound": "sack", "maps": ["flat"]},
}
const SHOP_ONLY := ["tuna_tin", "bulb_box", "soda_bottle", "sweets_jar", "tea_tin", "detergent_box", "bottle_crate", "oil_tin"]
## Where things belong in the flat. Everywhere else they are out of place, which is nothing special while a family is moving out.
const HOMES := {
	"can": ["kitchen", "store", "kids"], "tea_box": ["kitchen", "dining", "family"], "matchbox": ["kitchen", "balcony", "entrance", "store", "laundry", "kids"], "soap_bar": ["bathroom", "laundry", "store"], "tea_glass": ["kitchen", "dining", "family", "balcony", "bathroom"],
	"candlestick": ["dining", "salon", "lobby", "entrance", "bathroom", "bedroom"], "coffee_cup": ["kitchen", "dining", "salon", "balcony", "bedroom"], "book": ["kids", "family", "lobby", "bedroom", "salon", "entrance"],
	"biscuit_tin": ["bedroom", "kitchen", "lobby", "kids"], "alarm_clock": ["bedroom", "kids"], "radio": ["family", "kids", "bedroom", "balcony"], "kettle": ["kitchen", "bathroom", "laundry"], "coffee_pot": ["kitchen", "dining", "balcony"], "oil_lantern": ["store", "balcony", "entrance"], "enamel_pot": ["kitchen", "laundry", "store", "bathroom"],
	"photo_frame": ["salon", "family", "bedroom", "lobby", "kids"], "table_clock": ["salon", "dining", "family", "entrance"], "flower_jug": ["dining", "salon", "entrance", "bathroom", "laundry", "lobby"],
	"cardboard_box": ["store", "lobby", "entrance"], "rice_sack": ["kitchen", "store"], "paint_bucket": ["store", "balcony", "laundry"], "wooden_stool": ["kitchen", "bathroom", "balcony", "laundry", "dining"], "suitcase": ["bedroom", "kids", "store", "lobby", "entrance"], "pouf": ["salon", "family", "bedroom", "kids", "dining"],
}

static var _names := {}
static var _meshes := {}


## Those of the map that is on.
static func names() -> Array:
	if not _names.has(Place.now):
		_names[Place.now] = ALL.keys().filter(func(k): return k not in SHOP_ONLY if Place.now == "flat" else not ALL[k].has("maps"))
	return _names[Place.now]


static func forget() -> void:
	_meshes.clear()


static func size_of(kind: String) -> int:
	return ALL[kind].size


## Width, height and depth of the solid shape.
static func bounds(kind: String) -> Vector3:
	var k: Dictionary = ALL[kind]
	return k.box if k.has("box") else Vector3(k.cylinder.x * 2, k.cylinder.y, k.cylinder.x * 2)


static func shape(kind: String) -> Shape3D:
	var k: Dictionary = ALL[kind]
	if k.has("box"):
		var b := BoxShape3D.new()
		b.size = k.box
		return b
	var c := CylinderShape3D.new()
	c.radius = k.cylinder.x
	c.height = k.cylinder.y
	return c


## The mesh of a kind. look: some kinds come with different prints.
static func mesh(kind: String, look := 0) -> ArrayMesh:
	var key := "%s_%d" % [kind, look]
	if not _meshes.has(key):
		var m: ArrayMesh = load(Mats.path("objects", kind + ".res"))
		if look > 0:
			m = m.duplicate()
			for i in m.get_surface_count():
				if m.surface_get_name(i) == kind:
					m.surface_set_material(i, Mats.find(key))
		_meshes[key] = Mats.dress(m)
	return _meshes[key]
