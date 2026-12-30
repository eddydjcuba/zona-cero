extends Control
## The server snapshot is read-only. Map and roster appear only on request.

const Sim = preload("res://sim.gd")
const Loot = preload("res://loot_selector.gd")
const Catalog = preload("res://item_catalog.gd")
const ItemText = preload("res://item_text_es.gd")
const ItemArt = preload("res://item_presentation.gd")
const World = preload("res://world.gd")
const FONT = preload("res://public/BarlowCondensed-SemiBold.ttf")
const HEAD = preload("res://public/Anton-Regular.ttf")
const ICONS = preload("res://public/icons/vitals.svg")
const VITAL_FILL = preload("res://public/icons/vitals_fill.svg")
const ITEMS = preload("res://public/icons/belt.png")
const IVORY = Color("#f4f1df")
const ORANGE = Color("#ff652b")
const INK = Color("#0e1413")
const PANEL = Color("#0e1413da")
const MUTED = Color("#c2c9bf")
const FAINT = Color("#e2eae536")
const GOLD = Color("#ffc265")
const QUARTER := PI * 0.25

# Campos opcionales de la instantánea para los próximos módulos.
# blood y condition se expresan de 0 a 100. temperature_c es opcional.
# statuses contiene solo los ID activos.
# stance y fire_mode usan las claves de abajo. belt asigna un ID o null por ranura.
# chamber cuenta dentro de mag (total cargado). zeroing_m se expresa en metros.
const VITALS = ["thirst", "hunger", "temperature_c", "blood", "hp"]
const VITAL_GLYPHS = {"thirst":0, "hunger":1, "blood":2, "hp":3, "temperature_c":4}
const STATUS_ICONS = {"wet":"wet", "bleeding":"bleeding", "sick":"sickness", "sickness":"sickness", "fracture":"fracture", "pain":"pain", "full":"full_stomach", "full_stomach":"full_stomach", "poisoning":"poisoning", "sleepy":"fatigue", "fatigue":"fatigue", "cold":"cold", "heat":"heat", "infection":"infection", "shock":"shock", "concussion":"concussion", "drowning":"drowning", "chemical":"chemical", "illness_immunity":"illness_immunity"}
const STANCES = {"standing":"idle", "idle":"idle", "walk":"walk", "walking":"walk", "jog":"jog", "jogging":"jog", "sprint":"sprint", "running":"sprint", "run":"sprint", "sprinting":"sprint", "crouched":"crouch", "crouch":"crouch", "crouch_walk":"crouch_walk", "prone":"prone", "crawl":"crawl", "crawling":"crawl", "crouch_idle":"crouch", "prone_idle":"prone", "crouch_walking":"crouch_walk"}
var _hud_icons: Dictionary = {}
const FIRE_MODES = {"auto":"Automático", "semi":"Semiauto", "burst":"Ráfaga de 3"}
const SLOT_COUNT := 10
const SLOT_SIZE := 46
const SLOT_GAP := 3
const WHITE = Color("#f7f8f6")
const YELLOW = Color("#ffdb52")
const VERMILION = Color("#ff783e")
const RED = Color("#ff3439")
const SHADOW = Color("#070b10b0")
const ICON_STEP = 46.0
const VITAL_GROUP_GAP = 5.0

var show_map := false
signal inventory_started
var inventory_body=0
var inventory_open=false
var inventory
var transfer
var _near_loot=[]
var local_bay
var online := false
var toast := ""
var _p := {}
var _pos := Vector2.ZERO
var _world := World.new()
var _roster := []
var _pickup := ""
var _pickup_note := ""
var _walls:Array[AABB] = []
var _trend_actor = null
var _trend_at := 0.0
var _trend_values := {}
var _trends := {}

func close_inventory():
	if inventory_open:
		inventory_open=false
		transfer.cancel()
		inventory.close_inventory()
		if is_visible_in_tree():Input.set_default_cursor_shape(Input.CURSOR_CROSS)

func _input(event):
	if inventory_open and transfer.handle(event):
		get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo:return
	if not is_visible_in_tree() or not local_bay or show_map or not _p.get("alive",false):return
	if event.keycode!=KEY_TAB and not (inventory_open and event.keycode==KEY_ESCAPE):return
	get_viewport().set_input_as_handled()
	if inventory_open:
		close_inventory()
		return
	if not inventory:
		var layer=CanvasLayer.new()
		layer.layer=19
		add_child(layer)
		inventory=preload("res://inventory.tscn").instantiate()
		layer.add_child(inventory)
		transfer=preload("res://inventory_drag.gd").new()
		inventory.add_child(transfer)
		transfer.setup(self,inventory)
	inventory_started.emit()
	inventory_open=true
	inventory.open_inventory(_p)
	inventory.sync_bay(_p,_near_loot,local_bay.walls_at(_pos),inventory_body)

func _ready():
	visibility_changed.connect(func():
		if not is_visible_in_tree():close_inventory()
	)
	for icon in STANCES.values():
		_load_hud_icon("movement", icon)
	for icon in STATUS_ICONS.values():
		_load_hud_icon("status", icon)
	for level in range(1, 5):
		_load_hud_icon("noise", "noise_%d" % level)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for obstacle in _world.obstacles:
		var extent=Vector3(obstacle.w,obstacle.h,1)
		_walls.append(AABB(Vector3(obstacle.x,obstacle.y,0)-extent*0.5,extent))

func _process(_delta: float):
	# Redraw independently of network snapshots so critical alerts keep blinking.
	if _p.get("alive", false):
		queue_redraw()

func refresh(player: Dictionary, state: Dictionary):
	_update_trends(player)
	_p = player
	_near_loot=state.get("loot",[])
	if inventory_open and (not local_bay or show_map or not _p.get("alive",false)):close_inventory()
	_roster = state.get("players", [])
	_pickup = ""
	_pickup_note = ""
	if _p.get("alive",false) and _p.has_all(Sim.PUBLIC):
		_pos=Vector2(_p.x,_p.y)
		if inventory_open:inventory.sync_bay(_p,_near_loot,local_bay.walls_at(_pos),inventory_body)
		var chosen=Loot.choose(_pos,state.get("loot",[]),0.0,local_bay.walls_at(_pos) if local_bay else _walls)
		if not chosen.is_empty():
			_pickup=ItemText.NAMES.get(chosen.type,"")
			if chosen.type in Catalog.CONSUMABLES and _p.get(chosen.type,0)>=Catalog.definition(chosen.type).max_stack:
				_pickup_note="MOCHILA LLENA"
	queue_redraw()

func _draw():
	if not _p.get("alive", false) or not _p.has_all(Sim.PUBLIC) or not _p.has("mag"):
		return
	if show_map:
		_pos = Vector2(_p.x, _p.y)
		if local_bay:
			local_bay.map.atlas.draw(local_bay.map,self)
		else: _atlas()
		return
	_player_panel()
	_belt()
	_vitals()
	if inventory_open:return
	if not _pickup.is_empty():_pickup_hint()
	if not toast.is_empty():_toast_hint()
	if online and Input.is_key_pressed(KEY_TAB):
		_scoreboard()

func _pickup_hint():
	var label=_pickup_note if not _pickup_note.is_empty() else "RECOGER   "+_pickup.to_upper()
	var width=FONT.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+66
	var origin=Vector2((size.x-width)*0.5,size.y-150).round()
	_cut(origin,width,40,Color("#0d1413ee"))
	_box(origin+Vector2(7,7),26,26,ORANGE)
	_text(origin+Vector2(16,27),"E",20,INK)
	_text(origin+Vector2(44,27),label,19)

func _toast_hint():
	var width=FONT.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+32
	var origin=Vector2((size.x-width)*0.5,size.y-202).round()
	_cut(origin,width,35,PANEL)
	_center(origin+Vector2(width*0.5,25),toast,20)

func _scoreboard():
	var roster = _roster.filter(func(q): return not q.bot)
	var base=Vector2(size.x*.5-244,148)
	_cut(base,488,80+roster.size()*28,Color("0d1413f2"))
	_text(base+Vector2(22,37),"SUPERVIVIENTES    %d / 16"%roster.size(),24,ORANGE,HEAD)
	_text(base+Vector2(390,37),"BAJAS",18)
	for i in roster.size():
		var q=roster[i]
		var row=base+Vector2(22,74+28*i)
		var tone=ORANGE if q.id==_p.id else IVORY
		_text(row,q.name,22,tone)
		if not q.alive:_text(row+Vector2(254,0),"CAÍDO",18,MUTED)
		_text(row+Vector2(385,0),str(q.kills),22,tone)

func _text(at: Vector2, s: String, px: int = 20, color: Color = IVORY, font: Font = FONT):
	draw_string(font, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _center(at: Vector2, s: String, px: int = 20, color: Color = IVORY):
	_text(at - Vector2(FONT.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5, 0), s, px, color)

func _box(pt: Vector2, w: float, h: float, color: Color):
	draw_rect(Rect2(pt, Vector2(w,h)), color)

func _cut(pt: Vector2, w: float, h: float, color: Color = PANEL):
	draw_colored_polygon([pt, pt+Vector2(w,0), pt+Vector2(w,h-10), pt+Vector2(w-10,h), pt+Vector2(0,h)], color)
	draw_line(pt, pt+Vector2(w,0), FAINT, 1)

func _poly(at: Vector2, points: Array, color: Color):
	var shape := PackedVector2Array()
	for i in range(0,points.size(),2):
		shape.append(at+Vector2(points[i],points[i+1]))
	draw_colored_polygon(shape, color)

func _caption(at: Vector2, label: String, px: int, color: Color, centered := false):
	if centered:
		at.x -= FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	at = at.round()
	draw_string_outline(FONT, at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 4, Color(SHADOW, color.a * 0.82))
	_text(at, label, px, color)

func _icon(center: Vector2, index: int, color: Color, side: float = 30.0):
	var cell := float(ICONS.get_height())
	var source := Rect2(index * cell, 0, cell, cell)
	var rect := Rect2(center.round() - Vector2.ONE * (side * 0.5), Vector2.ONE * side)
	var shade := Color(SHADOW, color.a * 0.65)
	for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_texture_rect_region(ICONS, Rect2(rect.position + offset, rect.size), source, shade)
	draw_texture_rect_region(ICONS, rect, source, color)

func _load_hud_icon(group: String, icon: String):
	var key := group + "/" + icon
	if _hud_icons.has(key):
		return
	var path := "res://public/icons/" + key + ".svg"
	if ResourceLoader.exists(path):
		_hud_icons[key] = load(path) as Texture2D

func _hud_icon(center: Vector2, key: String, side: float) -> bool:
	var texture: Texture2D = _hud_icons.get(key)
	if texture == null:
		return false
	var rect := Rect2(center.round() - Vector2.ONE * side * 0.5, Vector2.ONE * side)
	draw_texture_rect(texture, Rect2(rect.position + Vector2.DOWN, rect.size), false, SHADOW)
	draw_texture_rect(texture, rect, false, WHITE)
	return true

func _vital_color(percent: int) -> Color:
	if percent <= 20:
		return RED
	if percent <= 30:
		return VERMILION
	if percent <= 50:
		return YELLOW
	return WHITE

static func trend_for_rate(rate:float)->int:
	var speed=absf(rate)
	if speed<0.12:return 0
	var count=3 if speed>=0.85 else (2 if speed>=0.7 else 1)
	return count if rate>0 else -count

func _update_trends(player:Dictionary):
	if not player.get("alive",false) or not player.has("time"):
		_trend_actor=null
		_trends.clear()
		return
	var elapsed=float(player.time)
	if _trend_actor!=player.get("id") or elapsed<_trend_at:
		_trend_actor=player.get("id")
		_trend_at=elapsed
		_trend_values.clear()
		_trends.clear()
		for key in VITALS:
			if player.get(key) is float or player.get(key) is int:_trend_values[key]=float(player[key])
		return
	var dt=elapsed-_trend_at
	if dt<0.5:return
	for key in VITALS:
		var value=player.get(key)
		if (value is float or value is int) and _trend_values.has(key):
			_trends[key]=trend_for_rate((float(value)-_trend_values[key])/dt)
		else:
			_trends.erase(key)
		if value is float or value is int:_trend_values[key]=float(value)
		else:_trend_values.erase(key)
	_trend_at=elapsed

func _filled_vital(center:Vector2,index:int,fill:float,color:Color):
	var cell=float(VITAL_FILL.get_height())
	var side=36.0
	var rect=Rect2(center.round()-Vector2.ONE*(side*0.5),Vector2.ONE*side)
	var outline_index=10 if index==4 else index
	_icon(center,outline_index,color,side)
	var amount=clampf(fill,0.0,1.0)
	if amount>0.0:
		var crop= (3.0 + 26.0 * (1.0-amount)) / 32.0
		var visible_fraction = 1.0-crop
		draw_texture_rect_region(VITAL_FILL,
			Rect2(rect.position+Vector2(0,side*crop),Vector2(side,side*visible_fraction)),
			Rect2(index*cell,cell*crop,cell,cell*visible_fraction),color)

func _trend_arrows(center:Vector2,trend:int):
	var count := mini(absi(trend), 3)
	for i in count:
		var point := center + Vector2(0, -32.0 - i * 6.0)
		var direction := -1.0 if trend > 0 else 1.0
		var points := PackedVector2Array([point + Vector2(-10, -direction * 2.5), point + Vector2(0, direction * 2.5), point + Vector2(10, -direction * 2.5)])
		draw_polyline(points, Color(SHADOW, 0.65), 3.5, true)
		draw_polyline(points, WHITE, 2.0, true)

func _vitals():
	var first := size - Vector2(52 + (VITALS.size() - 1) * ICON_STEP + 2.0 * VITAL_GROUP_GAP, 59)
	for i in VITALS.size():
		var group_offset := (0.0 if i < 2 else VITAL_GROUP_GAP if i == 2 else 2.0 * VITAL_GROUP_GAP)
		var at := first + Vector2(i * ICON_STEP + group_offset, 0)
		if i == 2 or i == 3:
			_box(at - Vector2((ICON_STEP + VITAL_GROUP_GAP) * 0.5, 10), 2.0, 20, Color(WHITE, 0.7))
		var key:String=VITALS[i]
		var value = _p.get(key)
		var color := Color(WHITE, 0.72)
		var fill:=0.0
		var label := "—"
		if key=="temperature_c":
			if value is float or value is int:
				fill=1.0
				label = "%.1f°" % float(value)
		elif value is float or value is int:
			var percent := ceili(clampf(value, 0.0, 100.0))
			color = _vital_color(percent)
			label = "%d%%" % percent
			fill=clampf(float(value), 0.0, 100.0)/100.0
			if float(value) < 10.0:
				color = RED if Time.get_ticks_msec() % 1000 < 500 else Color(RED, 0.08)
		_filled_vital(at,VITAL_GLYPHS[key],fill,color)
		_trend_arrows(at,_trends.get(key,0))
		if key != "temperature_c" and (value is float or value is int):
			_caption(at + Vector2(0, 32), label, 16, WHITE, true)

	var active = _p.get("statuses", [])
	var shown: Array[String] = []
	if active is Array:
		for key in active:
			var icon: String = STATUS_ICONS.get(key, "")
			if icon.is_empty() or icon in shown:
				continue
			# Keep optional status icons above the vitals, away from the hotbar.
			var at := first + Vector2((shown.size() % 5) * ICON_STEP, -76 - floori(float(shown.size()) / 5.0) * 32)
			if _hud_icon(at, "status/" + icon, 26.0):
				shown.append(icon)

func _condition_color(value: float) -> Color:
	if value <= 0:
		return RED # Destrozada
	if value <= 40:
		return VERMILION # Dañada
	if value <= 75:
		return YELLOW # Gastada
	return Color("#83df79") # Nueva

func _player_panel():
	var origin := Vector2(20, size.y - 105)
	_held_item_panel(origin)
	_stamina_bar(origin + Vector2(19, 70))

static func reload_tenths(remaining:float)->int:
	return maxi(1,ceili(remaining*10.-.00001)) if remaining>0. else 0

func _held_item_panel(origin: Vector2):
	if _p.get("treatment",0.)>0.:
		_box(origin+Vector2(0,31),210,26,PANEL)
		_text(origin+Vector2(9,50),"APLICANDO VENDA",16,IVORY)
		return
	var raw = _p.get("held_item", _p.get("weapon", ""))
	if raw == null or not raw is String:
		return
	var kind: String = raw
	if kind.to_lower() in ["", "none", "empty", "unarmed", "fists", "hands"]:
		return
	var weapon: Dictionary = Sim.weapons.get(kind, {})
	var firearm: bool = not weapon.is_empty()
	var height := 42.0 if firearm else 26.0
	var panel := origin + Vector2(0, 57.0 - height)
	var width := 286.0
	_box(panel, width, height, Color(0.18, 0.18, 0.18, 0.38))
	var dot := panel + Vector2(12, 11)
	var condition = _p.get("condition")
	var dot_color: Color = WHITE
	if condition is int or condition is float:
		dot_color = _condition_color(clampf(float(condition), 0.0, 100.0))
	draw_circle(dot, 4.0, dot_color, true, -1.0, true)
	var font: Font = ThemeDB.fallback_font
	var label: String = ItemText.upper(kind)
	if local_bay and not firearm:label+="   ·   CLIC PARA USAR"
	draw_string(font, panel + Vector2(29, 16), label, HORIZONTAL_ALIGNMENT_LEFT, 158 if firearm else 245, 14, WHITE)
	if not firearm:
		return
	var loaded: int = maxi(0, int(_p.get("mag", 0)))
	var chamber := clampi(_p.get("chamber", 1), 0, mini(1, loaded))
	var rounds := "%d (%d)" % [chamber, loaded - chamber]
	var remaining=float(_p.get("reload",0.))
	if remaining>0. and _p.get("alive",true) and kind==_p.get("weapon",""):
		var progress=clampf(1.-remaining/maxf(.001,weapon.reload),0.,1.)
		_text(panel+Vector2(7,35),rounds,13,WHITE,font)
		_text(panel+Vector2(134,35),"RECARGA  %.1f s" % (reload_tenths(remaining)*.1),13,GOLD,font)
		_box(panel+Vector2(7,39),width-14.,2.,Color.BLACK)
		_box(panel+Vector2(7,39),(width-14.)*progress,2.,GOLD)
		return
	var mode: String = FIRE_MODES.get(_p.get("fire_mode", "auto"), "—")
	var metres: int = _p.get("zeroing_m", weapon.get("range", 0))
	_text(panel + Vector2(7, 35), rounds, 13, WHITE, font)
	_text(panel + Vector2(190, 16), mode, 13, WHITE, font)
	_text(panel + Vector2(190, 35), "%d m" % metres, 13, WHITE, font)

func _stamina_bar(at: Vector2):
	var stance: String = str(_p.get("stance", "standing")).to_lower()
	var movement: String = str(_p.get("movement_state", _p.get("movement", ""))).to_lower()
	var pose: String = STANCES.get(movement, STANCES.get(stance, "idle"))
	# Posture takes precedence over a generic locomotion state.
	if stance in ["crouched", "crouch", "crouch_idle", "crouch_walk"]:
		pose = "crouch" if pose in ["idle", "crouch"] else "crouch_walk"
	elif stance in ["prone", "prone_idle", "crawl"]:
		pose = "prone" if pose in ["idle", "prone"] else "crawl"
	_hud_icon(at, "movement/" + pose, 32.0)
	var noise = _p.get("noise_level")
	if noise is int or noise is float:
		var level := clampi(int(noise), 0, 4)
		if level > 0:
			_hud_icon(at + Vector2(27, 0), "noise/noise_%d" % level, 22.0)
	var bar := at + Vector2(44, -2)
	var remaining := clampf(_p.stamina / 100.0, 0.0, 1.0)
	_box(bar - Vector2.ONE, 194, 6, SHADOW)
	var capacity := roundf(192 * clampf(_p.get("stamina_max",100.0)/100.0,0.0,1.0))
	_box(bar, capacity, 4, Color(WHITE, 0.25))
	if capacity < 192:
		_box(bar + Vector2(capacity,0), 192-capacity, 4, Color("#986d42aa"))
	_box(bar, minf(capacity,roundf(192 * remaining)), 4, WHITE)

static func belt_rect(view:Vector2,i:int) -> Rect2:
	var width := SLOT_COUNT * (SLOT_SIZE + SLOT_GAP) - SLOT_GAP
	return Rect2(roundf((view.x-width)*.5)+i*(SLOT_SIZE+SLOT_GAP),view.y-SLOT_SIZE-30,SLOT_SIZE,SLOT_SIZE)

func _belt():
	var slots: Array = _p.get("belt", ["pistol", _p.primary, "med", "food", "water"])
	for i in SLOT_COUNT:
		var at := belt_rect(size,i).position
		var item = slots[i] if i < slots.size() else null
		var selected: bool = item != null and item == _p.get("held_item",_p.weapon)
		var rect := Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE))
		draw_rect(rect, Color("#adbbb763") if selected else Color("#11161980"))
		draw_rect(rect, Color("#f5f8f8dd") if selected else Color("#f5f8f822"), false, 1)
		var count: int = _p.get(item, 0) if item in Catalog.CONSUMABLES else 1
		if item is String and count > 0 and ItemArt.item(item).get("icon",-1)>=0:
			_belt_item(at, item)
			if count > 1:
				_caption(at + Vector2(35, 42), str(count), 15, WHITE, true)
		elif item in ["armor","ammo"]:
			_caption(at+Vector2(23,31),"CHA" if item=="armor" else "MUN",13,WHITE,true)
		_box(at + Vector2(2, 2), 13, 15, WHITE if selected else SHADOW)
		_text(at + Vector2(5, 15), str((i + 1) % 10), 15, INK if selected else WHITE)

func _belt_item(at: Vector2, item: String):
	var cell := float(ITEMS.get_height())
	var source := Rect2(ItemArt.item(item).icon * cell, 0, cell, cell)
	var side := 44 if Catalog.WEAPONS.has(item) else 36
	var rect := Rect2(at + Vector2(24, 26) - Vector2.ONE * (side * 0.5), Vector2(side, side))
	draw_texture_rect_region(ITEMS, Rect2(rect.position + Vector2.DOWN, rect.size), source, SHADOW)
	draw_texture_rect_region(ITEMS, rect, source)

func _area_name() -> String:
	if local_bay:
		var place="Bahía del Vigía"
		var nearest=INF
		for zone in local_bay.map.zones:
			var dist=_pos.distance_to(Vector2(zone.x,zone.z))
			if dist<nearest and dist<zone.radius_m+35:
				place=zone.name
				nearest=dist
		return place
	var area := "Bosque"
	var closest := 18.0
	for site in World.sites:
		var distance := _pos.distance_to(Vector2(site[0], site[1]))
		if distance < closest:
			closest = distance
			area = site[2]
	return area

# The map uses the same bearing as the camera. No remote players are disclosed.
func _map_marker(at: Vector2):
	draw_circle(at,10,INK)
	draw_arc(at,10,0,TAU,32,IVORY,1.3,true)
	draw_set_transform(at, _p.angle + QUARTER)
	_poly(Vector2.ZERO,[15,0,-6,6,-3,0,-6,-6], ORANGE)
	draw_set_transform(Vector2.ZERO)

func _stroke_map(at: Vector2, origin: Vector2, scale_px: float, radius_px: float):
	# Clip each road to the circle and the playable world's limits.
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var side = Vector2(axis.y,axis.x)
		for offset in [0,22,64,106,128]:
			var d: float = offset - origin.dot(side)
			var r := radius_px / scale_px
			if absf(d) >= r:
				continue
			var half_line = sqrt(r*r-d*d)
			var u = maxf(-origin.dot(axis),-half_line)
			var v = minf(World.size-origin.dot(axis),half_line)
			if v<=u:
				continue
			var start = at + (axis*u + side*d).rotated(QUARTER)*scale_px
			var end = at + (axis*v + side*d).rotated(QUARTER)*scale_px
			if offset == 0 or offset == 128:
				draw_line(start,end,ORANGE,1.3,true)
			elif offset == 64:
				draw_line(start,end,Color("#a6a698"),scale_px*4.3,true)
				draw_line(start,end,Color("#767c70"),scale_px*3.1,true)
			else:
				draw_line(start,end,Color("#8a846f"),scale_px*1.4,true)
	for b in _world.obstacles:
		var delta = Vector2(b.x,b.y) - origin
		if delta.length_squared() >= pow(radius_px / scale_px - 1.5, 2):
			continue
		var loc = at + delta.rotated(QUARTER)*scale_px
		match b.type:
			"pine":
				draw_circle(loc,scale_px*1.8,Color("#192f29cc"))
			"rock":
				draw_circle(loc,scale_px,Color("#788379"))
			"wall","car","crate","barrier","fence":
				draw_set_transform(loc,QUARTER)
				var extent = Vector2(maxf(0.65,b.w),maxf(0.65,b.h))*scale_px
				_box(-extent*0.5,extent.x,extent.y,IVORY if b.type=="wall" else Color("#afb1a3"))
				draw_set_transform(Vector2.ZERO)

func _atlas():
	_box(Vector2.ZERO,size.x,size.y,Color("#050a09b8"))
	var c = Vector2(size.x*0.5, size.y*0.5-33)
	var r = minf(305, (size.y-202)*0.5)
	var scale_px = r*sqrt(2.0)/World.size
	var origin := Vector2(World.size,World.size)*0.5
	var corners = [c+Vector2(0,-r),c+Vector2(r,0),c+Vector2(0,r),c+Vector2(-r,0)]
	draw_colored_polygon(corners,Color("#3f5043"))
	for i in range(1,8):
		var t = r*i/8
		for direction in [-1,1]:
			draw_line(c+Vector2(-t*direction, t-r),c+Vector2((r-t)*direction,t),Color("#e1e1c61f"),1,true)
	_stroke_map(c,origin,scale_px,r+8)
	for s in World.sites:
		var pt = Vector2(s[0],s[1])
		var at = c+(pt-origin).rotated(QUARTER)*scale_px
		var name_width = FONT.get_string_size(s[2],HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
		draw_circle(at,4,INK)
		draw_circle(at,2.5,GOLD)
		var dy = -35 if (_pos-pt).rotated(QUARTER).y > 0 else 12
		_box(at+Vector2(-name_width*0.5-7,dy),name_width+14,24,PANEL)
		_center(at+Vector2(0,dy+19),s[2],19)
	_map_marker(c+(_pos-origin).rotated(QUARTER)*scale_px)
	var north = c+Vector2(r*0.6,-r*0.6)
	draw_circle(north,16,INK)
	_center(north+Vector2(0,8),"N",22,ORANGE)
	_text(Vector2(38,66),"MAPA TÁCTICO",36,IVORY,HEAD)
	_text(Vector2(38,96),"M    CERRAR MAPA",20,ORANGE)
	_text(Vector2(38,132),"%s    /    %03d  %03d" % [_area_name().to_upper(), roundi(_pos.x),roundi(_pos.y)],21)
	_poly(Vector2(48,166),[-10,8,0,-10,10,8],GOLD)
	_box(Vector2(47,162),2,6,INK)
	_box(Vector2(47,170),2,2,INK)
	_text(Vector2(68,173),"La partida sigue en curso",20,GOLD)
	_nearby(c.y-106)

func _nearby(y: float):
	# Bearings are relative to the fixed camera, so the arrows also match WASD.
	var places = []
	for site in World.sites:
		var offset = Vector2(site[0],site[1]) - _pos
		if offset.length() >= 5:
			places.append({"label":site[2],"distance":offset.length(),"angle":offset.angle()+QUARTER})
	places.sort_custom(func(a,b): return a.distance < b.distance)
	_text(Vector2(38,y),"LUGARES CERCANOS",19,MUTED)
	_box(Vector2(38,y+13),239,1,FAINT)
	for i in mini(4,places.size()):
		var a = Vector2(38,y+40+i*42)
		var place = places[i]
		draw_set_transform(a+Vector2(13,0),place.angle)
		_poly(Vector2.ZERO,[10,0,-7,6,-3,0,-7,-6],ORANGE)
		draw_set_transform(Vector2.ZERO)
		_text(a+Vector2(35,8),place.label,22)
		_text(a+Vector2(190,8),"%d m"%roundi(place.distance),20,MUTED)
		_box(a+Vector2(0,21),239,1,FAINT)
