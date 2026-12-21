extends Node

signal inventory_opened
signal inventory_closed

const SurvivorPreview = preload("res://survivor.gd")
const Loot = preload("res://loot_selector.gd")
const World = preload("res://world.gd")
const INVENTORY_SCENE = preload("res://inventory.tscn")

const CHARACTERS = [
	preload("res://models/athlete_bruno.glb"),
	preload("res://models/athlete_ines.glb"),
	preload("res://models/athlete_dario.glb"),
	preload("res://models/athlete_vera.glb")
]

const ITEM_NAMES = {
	"pistol": "Pistola",
	"rifle": "Rifle",
	"shotgun": "Escopeta",
	"med": "Botiquín",
	"food": "Comida",
	"water": "Agua",
	"ammo": "Munición",
	"armor": "Chaleco"
}

const ATLAS_INDEX = {
	"pistol": 0,
	"rifle": 1,
	"shotgun": 2,
	"med": 3,
	"food": 4,
	"water": 5
}

var inventory
var inventory_layer: CanvasLayer

var player_data: Dictionary = {}
var world_data: Dictionary = {}

var character_index: int = 0
var loaded_character_index: int = -1

var enabled: bool = false
var icon_atlas: Texture2D

var icon_cache: Dictionary = {}
var refresh_timer: float = 0.0

const REFRESH_INTERVAL: float = 0.25
const LOOT_RADIUS: float = Loot.REACH
var _walls: Array[AABB] = []


# =========================================================
# INITIALIZATION
# =========================================================

func _ready() -> void:
	for obstacle in World.new().obstacles:
		var extent=Vector3(obstacle.w,obstacle.h,1)
		_walls.append(AABB(Vector3(obstacle.x,obstacle.y,0)-extent*0.5,extent))
	inventory_layer = CanvasLayer.new()
	inventory_layer.name = "InventoryLayer"
	inventory_layer.layer = 30

	add_child(inventory_layer)

	inventory = INVENTORY_SCENE.instantiate()
	inventory_layer.add_child(inventory)

	inventory.closed.connect(_on_inventory_closed)

	inventory.hide()

	if ResourceLoader.exists("res://public/icons/belt.png"):
		icon_atlas = load("res://public/icons/belt.png")
	elif ResourceLoader.exists("res://belt.png"):
		icon_atlas = load("res://belt.png")


# =========================================================
# GAME STATE
# =========================================================

func set_enabled(value: bool) -> void:
	enabled = value

	if not enabled:
		close_inventory()


func update_state(
	player: Dictionary,
	world: Dictionary,
	appearance: int = 0
) -> void:

	player_data = player.duplicate(true)
	world_data = world

	character_index = clampi(
		appearance,
		0,
		CHARACTERS.size() - 1
	)

	if not player_data.get("alive", true):
		close_inventory()


func is_open() -> bool:
	if not is_instance_valid(inventory):
		return false

	return inventory.is_open()


# =========================================================
# INPUT
# =========================================================

func _input(event: InputEvent) -> void:
	if not enabled:
		return

	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.keycode == KEY_TAB:
		toggle_inventory()

		get_viewport().set_input_as_handled()

	elif event.keycode == KEY_ESCAPE and is_open():
		close_inventory()

		get_viewport().set_input_as_handled()


func toggle_inventory() -> void:
	if is_open():
		close_inventory()
	else:
		open_inventory()


func open_inventory() -> void:
	if not enabled:
		return

	if player_data.is_empty():
		return

	if not player_data.get("alive", true):
		return

	_load_character()

	inventory.open_inventory(player_data)

	_refresh_inventory()

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	Input.set_default_cursor_shape(
		Input.CURSOR_ARROW
	)

	inventory_opened.emit()


func close_inventory() -> void:
	if not is_open():
		return

	inventory.close_inventory()


func _on_inventory_closed() -> void:
	Input.set_default_cursor_shape(
		Input.CURSOR_CROSS
	)

	inventory_closed.emit()


# =========================================================
# REFRESH
# =========================================================

func _process(delta: float) -> void:
	if not is_open():
		return

	_load_character()
	if is_instance_valid(inventory.preview_model):
		inventory.preview_model.pose(_preview_state(), minf(delta, 0.1), 0.0, 1.15, 0.0)
	refresh_timer += delta

	if refresh_timer < REFRESH_INTERVAL:
		return

	refresh_timer = 0.0

	_refresh_inventory()


func _refresh_inventory() -> void:
	if player_data.is_empty():
		return

	_refresh_hands()
	_refresh_vicinity()
	_refresh_equipment()
	_refresh_cargo()
	_refresh_hotbar()


# =========================================================
# CHARACTER
# =========================================================

func _load_character() -> void:
	if loaded_character_index == character_index and is_instance_valid(inventory.preview_model):
		return
	var actor = SurvivorPreview.new()
	actor.appearance = character_index
	inventory.set_survivor_preview(actor, _preview_state())
	loaded_character_index = character_index


func _preview_state() -> Dictionary:
	var data = player_data.duplicate(true)
	data["infected"] = false
	data["id"] = int(data.get("id", 1))
	data["angle"] = 1.15
	data["weapon"] = str(data.get("weapon", "pistol"))
	data["armor"] = float(data.get("armor", 0))
	data["reload"] = 0.0
	data["stance"] = "standing"
	return data


# =========================================================
# ITEM ICONS
# =========================================================

func get_item_icon(item_id: String) -> Texture2D:
	if icon_cache.has(item_id):
		return icon_cache[item_id]

	var custom_path = (
		"res://inventory_icons/items/%s.png"
		% item_id
	)

	if ResourceLoader.exists(custom_path):
		var custom_texture = load(custom_path)

		icon_cache[item_id] = custom_texture

		return custom_texture

	if item_id == "armor":
		var armor_path = (
			"res://inventory_icons/vest.svg"
		)

		if ResourceLoader.exists(armor_path):
			return load(armor_path)

	if icon_atlas == null:
		return null

	if not ATLAS_INDEX.has(item_id):
		return null

	var atlas_texture = AtlasTexture.new()

	atlas_texture.atlas = icon_atlas

	var cell_width = (
		float(icon_atlas.get_width()) / 6.0
	)

	var cell_height = float(
		icon_atlas.get_height()
	)

	var index = int(ATLAS_INDEX[item_id])

	atlas_texture.region = Rect2(
		index * cell_width,
		0,
		cell_width,
		cell_height
	)

	icon_cache[item_id] = atlas_texture

	return atlas_texture


func get_item_name(item_id: String) -> String:
	return ITEM_NAMES.get(
		item_id,
		item_id.capitalize()
	)


# =========================================================
# HANDS
# =========================================================

func _refresh_hands() -> void:
	var held_item = str(
		player_data.get(
			"held_item",
			player_data.get("weapon", "")
		)
	)

	if held_item.is_empty():
		inventory.set_hands_item("", null)
		return

	inventory.set_hands_item(
		get_item_name(held_item),
		get_item_icon(held_item)
	)


# =========================================================
# VICINITY
# =========================================================

func _refresh_vicinity() -> void:
	var items: Array = []

	var player_position = Vector2(
		float(player_data.get("x", 0.0)),
		float(player_data.get("y", 0.0))
	)

	var loot = world_data.get("loot", [])

	for item in loot:
		if not item is Dictionary:
			continue

		var item_position = Vector2(
			float(item.get("x", 0.0)),
			float(item.get("y", 0.0))
		)

		var distance = player_position.distance_to(
			item_position
		)

		if distance > LOOT_RADIUS:
			continue
		if not Loot._clear(player_position,item_position,_walls):
			continue

		var item_id = str(
			item.get("type", "")
		)

		items.append({
			"id": item_id,
			"name": get_item_name(item_id),
			"texture": get_item_icon(item_id),
			"distance": distance
		})

	items.sort_custom(
		func(a, b):
			return a["distance"] < b["distance"]
	)

	inventory.set_vicinity(items)


# =========================================================
# EQUIPMENT
# =========================================================

func _refresh_equipment() -> void:
	var armor = float(
		player_data.get("armor", 0)
	)

	if armor > 0:
		inventory.set_equipment_item(
			"vest",
			get_item_icon("armor"),
			"Chaleco"
		)
	else:
		_reset_equipment_slot("vest", "Chaleco")

	var primary = str(
		player_data.get("primary", "")
	)

	if primary in ["rifle", "shotgun"]:
		inventory.set_equipment_item(
			"shoulder",
			get_item_icon(primary),
			get_item_name(primary)
		)
	else:
		_reset_equipment_slot(
			"shoulder",
			"Hombro"
		)


func _reset_equipment_slot(
	slot_id: String,
	slot_name: String
) -> void:

	if not inventory.equipment_controls.has(slot_id):
		return

	var slot = inventory.equipment_controls[slot_id]
	var icon = slot.get_node("Icon")

	var path = (
		"res://inventory_icons/%s.svg" % slot_id
	)

	if ResourceLoader.exists(path):
		icon.texture = load(path)
	else:
		icon.texture = null

	icon.modulate = Color("#c5c5c5aa")

	slot.tooltip_text = slot_name


# =========================================================
# INVENTORY CONTENT
# =========================================================

func _refresh_cargo() -> void:
	inventory.clear_cargo()

	var items: Array = []

	for item_id in ["med", "food", "water"]:
		var quantity = int(
			player_data.get(item_id, 0)
		)

		for index in range(quantity):
			items.append({
				"id": item_id,
				"texture": get_item_icon(item_id)
			})

	var rows = maxi(
		2,
		ceili(float(items.size()) / 8.0)
	)

	inventory.add_cargo_container(
		"Objetos transportados",
		8,
		rows,
		items
	)


# =========================================================
# HOTBAR
# =========================================================

func _refresh_hotbar() -> void:
	var primary = str(
		player_data.get("primary", "")
	)

	inventory.set_hotbar_item(
		0,
		get_item_icon("pistol")
	)

	inventory.set_hotbar_item(
		1,
		get_item_icon(primary)
	)

	inventory.set_hotbar_item(
		2,
		get_item_icon("med")
		if int(player_data.get("med", 0)) > 0
		else null
	)

	inventory.set_hotbar_item(
		3,
		get_item_icon("food")
		if int(player_data.get("food", 0)) > 0
		else null
	)
