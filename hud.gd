extends Control
## The server snapshot is read-only. Map and roster appear only on request.

const Sim = preload("res://sim.gd")
const World = preload("res://world.gd")
const FONT = preload("res://public/BarlowCondensed-SemiBold.ttf")
const HEAD = preload("res://public/Anton-Regular.ttf")
const ICONS = preload("res://public/icons/vitals.svg")
const ITEMS = preload("res://public/icons/belt.png")
const IVORY = Color("#f4f1df")
const ORANGE = Color("#ff652b")
const INK = Color("#0e1413")
const PANEL = Color("#0e1413da")
const MUTED = Color("#c2c9bf")
const FAINT = Color("#e2eae536")
const GOLD = Color("#ffc265")
const WEAPONS = {"pistol":"PISTOLA", "rifle":"FUSIL", "shotgun":"ESCOPETA"}
const QUARTER := PI * 0.25

# Campos opcionales de la instantánea para los próximos módulos.
# blood y condition se expresan de 0 a 100. statuses contiene solo los ID activos.
# stance y fire_mode usan las claves de abajo. belt asigna un ID o null por ranura.
# chamber cuenta dentro de mag (total cargado). zeroing_m se expresa en metros.
const VITALS = ["thirst", "hunger", "blood", "hp"]
const STATUS_ICONS = {"sick":4, "full":5, "sleepy":6}
const STANCES = {"standing":7, "crouched":8, "prone":9}
const FIRE_MODES = {"auto":"Automático", "semi":"Semiauto", "burst":"Ráfaga de 3"}
# Rendered from models/held_*.glb and models/drop_*.glb in this order.
const ITEM_ICONS = {"pistol":0, "rifle":1, "shotgun":2, "med":3, "food":4, "water":5}
const SLOT_COUNT := 10
const SLOT_SIZE := 46
const SLOT_GAP := 3
const WHITE = Color("#f7f8f6")
const YELLOW = Color("#ffdb52")
const VERMILION = Color("#ff783e")
const RED = Color("#ff3439")
const SHADOW = Color("#070b10b0")
const ICON_STEP = 43.0

var show_map := false
var online := false
var toast := ""
var _p := {}
var _pos := Vector2.ZERO
var _world := World.new()
var _roster := []
var _pickup := ""
var _boxes:Array[AABB] = []

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for obstacle in _world.obstacles:
		var extent=Vector3(obstacle.w,obstacle.h,1)
		_boxes.append(AABB(Vector3(obstacle.x,obstacle.y,0)-extent*0.5,extent))

func refresh(player: Dictionary, state: Dictionary):
	_p = player
	_roster = state.get("players", [])
	_pickup = ""
	if _p.get("alive",false) and _p.has_all(Sim.PUBLIC):
		_pos=Vector2(_p.x,_p.y)
		var closest=Sim.reach
		for obj in state.get("loot",[]):
			var pt=Vector2(obj.x,obj.y)
			var distance=_pos.distance_to(pt)
			if distance<=closest and _clear_path(pt):
				closest=distance
				_pickup=Sim.LABELS.get(obj.type,"")
	queue_redraw()

func _clear_path(pt:Vector2)->bool:
	var start=Vector3(_pos.x,_pos.y,0)
	var end=Vector3(pt.x,pt.y,0)
	for box in _boxes:
		if box.intersects_segment(start,end)!=null:return false
	return true

func _draw():
	if not _p.get("alive", false) or not _p.has_all(Sim.PUBLIC) or not _p.has("mag"):
		return
	if show_map:
		_pos = Vector2(_p.x, _p.y)
		_atlas()
		return
	if WEAPONS.has(_p.weapon):
		_weapon()
	_stamina()
	_belt()
	_vitals()
	if not _pickup.is_empty():_pickup_hint()
	if not toast.is_empty():_toast_hint()
	if online and Input.is_key_pressed(KEY_TAB):
		_scoreboard()

func _pickup_hint():
	var label="RECOGER   "+_pickup.to_upper()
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

func _icon(center: Vector2, index: int, color: Color):
	var cell := float(ICONS.get_height())
	var source := Rect2(index * cell, 0, cell, cell)
	var rect := Rect2(center.round() - Vector2(15,15), Vector2(30,30))
	var shade := Color(SHADOW, color.a * 0.65)
	for offset in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_texture_rect_region(ICONS, Rect2(rect.position + offset, rect.size), source, shade)
	draw_texture_rect_region(ICONS, rect, source, color)

func _vital_color(percent: int) -> Color:
	if percent <= 10:
		# Pulse twice a second, keeping the value visible at the low point.
		var phase := TAU * Time.get_ticks_msec() / 500.0
		return Color(RED, 0.68 + 0.32 * cos(phase))
	if percent <= 20:
		return RED
	if percent <= 30:
		return VERMILION
	if percent <= 50:
		return YELLOW
	return WHITE

func _vitals():
	var first := size - Vector2(52 + (VITALS.size() - 1) * ICON_STEP, 59)
	for i in VITALS.size():
		var at := first + Vector2(i * ICON_STEP, 0)
		var value = _p.get(VITALS[i])
		var label := "—"
		var color := Color(WHITE, 0.72)
		if value != null:
			var percent := ceili(clampf(value, 0.0, 100.0))
			label = "%d%%" % percent
			color = _vital_color(percent)
		_icon(at, i, color)
		_caption(at + Vector2(0, 32), label, 17, color, true)

	var active = _p.get("statuses", [])
	var count := 0
	for key in STATUS_ICONS:
		if key in active:
			count += 1
			_icon(first - Vector2(count * ICON_STEP + 12, 0), STATUS_ICONS[key], WHITE)
	if count > 0:
		_box(first - Vector2(28, 10), 1.5, 21, Color(WHITE, 0.7))

func _condition_color(value: float) -> Color:
	if value <= 0:
		return RED # Destrozada
	if value <= 40:
		return VERMILION # Dañada
	if value <= 75:
		return YELLOW # Gastada
	return Color("#83df79") # Nueva

func _weapon():
	var kind: String = _p.weapon
	var weapon: Dictionary = Sim.weapons[kind]
	var origin := Vector2(36, size.y - 103)
	var dot := origin + Vector2(20, 13)
	draw_circle(dot, 6, SHADOW, true, -1, true)
	if _p.get("condition") == null:
		draw_circle(dot, 3.75, WHITE, false, 1.6, true)
	else:
		draw_circle(dot, 4.5, _condition_color(_p.condition), true, -1, true)

	# El modelo actual repite el tiro al mantener pulsado y solo registra el total.
	var loaded: int = _p.mag
	var chamber := clampi(_p.get("chamber", 1), 0, mini(1, loaded))
	var rounds := "%d (%d)" % [chamber, loaded - chamber]
	_caption(origin + Vector2(20, 39), rounds, 18, WHITE, true)
	_caption(origin + Vector2(91, 29), WEAPONS[kind], 20, WHITE, true)
	_box(origin + Vector2(142, 8), 1.5, 31, Color(WHITE, 0.55))
	var mode: String = FIRE_MODES.get(_p.get("fire_mode", "auto"), "—")
	var metres: int = _p.get("zeroing_m", weapon.range)
	_caption(origin + Vector2(156, 20), mode, 17, WHITE)
	_caption(origin + Vector2(156, 39), "%d m" % metres, 16, WHITE)

func _stamina():
	var at := Vector2(56, size.y - 40)
	var pose: int = STANCES.get(_p.get("stance", "standing"), STANCES.standing)
	_icon(at, pose, WHITE)
	var bar := at + Vector2(22, -2)
	var remaining := clampf(_p.stamina / 100.0, 0.0, 1.0)
	_box(bar - Vector2.ONE, 185, 6, SHADOW)
	_box(bar, 183, 4, Color(WHITE, 0.25))
	_box(bar, roundf(183 * remaining), 4, WHITE)

func _belt():
	# Slots 1–5 match main.gd actions. A future inventory can supply ordered item IDs.
	var slots: Array = _p.get("belt", ["pistol", _p.primary, "med", "food", "water"])
	var width := SLOT_COUNT * (SLOT_SIZE + SLOT_GAP) - SLOT_GAP
	var start := Vector2(roundf((size.x - width) * 0.5), size.y - SLOT_SIZE - 30)
	for i in SLOT_COUNT:
		var at := start + Vector2(i * (SLOT_SIZE + SLOT_GAP), 0)
		var item = slots[i] if i < slots.size() else null
		var selected: bool = item != null and item == _p.weapon
		var rect := Rect2(at, Vector2(SLOT_SIZE, SLOT_SIZE))
		draw_rect(rect, Color("#adbbb763") if selected else Color("#11161980"))
		draw_rect(rect, Color("#f5f8f8dd") if selected else Color("#f5f8f822"), false, 1)
		var count: int = _p.get(item, 0) if item in Sim.CONSUMABLES else 1
		if count > 0 and ITEM_ICONS.has(item):
			_belt_item(at, item)
			if count > 1:
				_caption(at + Vector2(35, 42), str(count), 15, WHITE, true)
		_box(at + Vector2(2, 2), 13, 15, WHITE if selected else SHADOW)
		_text(at + Vector2(5, 15), str((i + 1) % 10), 15, INK if selected else WHITE)

func _belt_item(at: Vector2, item: String):
	var cell := float(ITEMS.get_height())
	var source := Rect2(ITEM_ICONS[item] * cell, 0, cell, cell)
	var side := 44 if item in WEAPONS else 36
	var rect := Rect2(at + Vector2(24, 26) - Vector2.ONE * (side * 0.5), Vector2(side, side))
	draw_texture_rect_region(ITEMS, Rect2(rect.position + Vector2.DOWN, rect.size), source, SHADOW)
	draw_texture_rect_region(ITEMS, rect, source)

func _area_name() -> String:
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

