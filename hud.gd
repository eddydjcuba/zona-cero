extends Control
## Read-only HUD. The game loop owns input so the map and overlays never steal focus.

const Sim = preload("res://sim.gd")
const World = preload("res://world.gd")
const FONT = preload("res://public/BarlowCondensed-SemiBold.ttf")
const HEAD = preload("res://public/Anton-Regular.ttf")
const IVORY = Color("#f4f1df")
const ORANGE = Color("#ff652b")
const INK = Color("#0e1413")
const PANEL = Color("#0e1413da")
const MUTED = Color("#c2c9bf")
const FAINT = Color("#e2eae536")
const BLUE = Color("#78d6f5")
const GOLD = Color("#ffc265")
const ALERT = Color("#ff624d")
const WEAPONS = {"pistol":"PISTOLA", "rifle":"FUSIL", "shotgun":"ESCOPETA"}
const QUARTER := PI * 0.25

var show_map := false
var online := false
var toast := ""
var hit := 0.0
var damage := 0.0
var cursor := Vector2.ZERO

var _p := {}
var _pos := Vector2.ZERO
var _area := ""
var _pickup := ""
var roster=[]
var _world := World.new()
var _boxes: Array[AABB] = []

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b in _world.obstacles:
		var extent = Vector3(b.w, b.h, 1)
		_boxes.append(AABB(Vector3(b.x, b.y, 0) - extent * 0.5, extent))

func refresh(player: Dictionary, state: Dictionary):
	_p = player
	queue_redraw()
	if not _p.has_all(Sim.PUBLIC) or not _p.has_all(["mag", "reserve"]):
		_p = {}
		return
	_pos = Vector2(_p.x, _p.y)
	roster=state.players.filter(func(q):return not q.bot)
	_area = "Bosque"
	var closest := 18.0
	for s in World.sites:
		var d := _pos.distance_to(Vector2(s[0], s[1]))
		if d < closest:
			closest = d
			_area = s[2]
	_pickup = ""
	closest = Sim.reach
	for obj in state.get("loot", []):
		var pt := Vector2(obj.x, obj.y)
		var d := _pos.distance_to(pt)
		if d <= closest and _clear_path(pt):
			closest = d
			_pickup = Sim.LABELS.get(obj.type, "")

func _clear_path(pt: Vector2) -> bool:
	# Do not advertise loot through a wall. The server still decides the pickup.
	var start = Vector3(_pos.x,_pos.y,0)
	var end = Vector3(pt.x,pt.y,0)
	for box in _boxes:
		if box.intersects_segment(start,end) != null:
			return false
	return true

func _draw():
	if _p.is_empty() or not _p.alive:
		return
	if show_map:
		_atlas()
	else:
		_region()
		_radar()
		_messages()
		_reticle()
	_vitals()
	_gear()
	_ammo()
	if online and Input.is_key_pressed(KEY_TAB) and not show_map:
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
	var red := maxf(damage * 0.6, clampf((25.0 - _p.hp) / 100.0, 0, 0.22))
	if red > 0:
		for i in 18:
			draw_rect(Rect2(Vector2.ZERO,size).grow(-i * 4.0), Color(0.87,0.06,0.02,red * pow(1.0 - i/18.0, 3)), false, 4)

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

func _region():
	var a = Vector2(30,28)
	_cut(a,218,95)
	_box(a,4,95,ORANGE)
	draw_circle(a+Vector2(21,18), 4, Color("#90e9a0") if online else GOLD)
	_text(a+Vector2(33,24), "EN RED" if online else "ENTRENAMIENTO",17,MUTED)
	_text(a+Vector2(16,56), _area.to_upper(), 28, IVORY, HEAD)
	var elapsed := int(_p.time)
	draw_arc(a+Vector2(24,76),7,0,TAU,20,MUTED,1.7,true)
	draw_polyline([a+Vector2(24,71),a+Vector2(24,76),a+Vector2(28,78)], MUTED, 1.7,true)
	_text(a+Vector2(39,83),"%02d:%02d" % [floori(elapsed/60.0),elapsed%60],19)
	_box(a+Vector2(100,69),1,15,FAINT)
	var b = a+Vector2(118,75)
	draw_circle(b,6.8,MUTED)
	_box(b+Vector2(-4,3),8,6,MUTED)
	for side in [-1,1]:
		draw_circle(b+Vector2(3*side,1),2,INK)
	_text(a+Vector2(132,83),str(_p.kills)+" BAJAS" if _p.kills != 1 else "1 BAJA",19)

func _gauge(pt: Vector2, w: float, h: float, value: float, color: Color):
	_box(pt,w,h,FAINT)
	_box(pt,roundf(w*clampf(value/100,0,1)),h,color)
	for i in range(1,5):
		_box(pt+Vector2(roundf(i*w/5.0),0),1.5,h,INK)

func _vitals():
	var a = Vector2(30,size.y-134)
	_cut(a,305,106)
	_cross(a+Vector2(23,25), ALERT, 10)
	_text(a+Vector2(43,36),str(ceili(_p.hp)),29,IVORY,HEAD)
	_gauge(a+Vector2(98,16),190,10,_p.hp,ALERT)
	_gauge(a+Vector2(98,31),190,5,_p.armor,BLUE)
	_box(a+Vector2(14,49),274,1,FAINT)
	for i in 3:
		var value: float = _p[["stamina","hunger","thirst"][i]]
		var color: Color = [Color("#c4e991"), GOLD, BLUE][i]
		if value<20:
			color = ALERT
		var b = a+Vector2(18+i*94,70)
		var icon = b+Vector2(8,3)
		match i:
			0: _poly(icon, [1,-10,-7,2,-1,2,-4,11,7,-2,1,-2,5,-10],color)
			1:
				for t in [-7,-4,-1]:
					_box(icon+Vector2(t,-9),1.7,8,color)
				_box(icon+Vector2(-7,-3),8,3,color)
				_box(icon+Vector2(-4,0),2.3,10,color)
				_poly(icon,[3,-1,5,-9,7,-9,7,10,5,10,5,2,3,2], color)
			2:
				draw_circle(icon+Vector2(0,3),6.5,color)
				_poly(icon,[-6,1,0,-10,6,1],color)
		_text(b+Vector2(25,9),str(ceili(value)),20)
		_gauge(b+Vector2(0,18),76,4,value,color)
	if _p.shield>0:
		_cut(a-Vector2(0,37),144,31)
		_text(a+Vector2(12,-15),"PROTECCIÓN   %d s"%ceili(_p.shield),18,BLUE)
	elif _p.armor>0:
		_cut(a-Vector2(0,37),135,31)
		_text(a+Vector2(12,-15),"CHALECO   %d"%_p.armor,18,BLUE)

func _cross(at: Vector2, color: Color, radius: float):
	_box(at-Vector2(radius,radius*0.34),radius*2,radius*0.68,color)
	_box(at-Vector2(radius*0.34,radius),radius*0.68,radius*2,color)

func _gun(at: Vector2, gun: String, color: Color):
	match gun:
		"pistol":
			_poly(at,[-15,-10,16,-10,16,-3,1,-3,-1,0,-5,0,-7,11,-16,11,-12,-3,-15,-3],color)
			draw_polyline([at+Vector2(-6,3),at+Vector2(2,3),at+Vector2(5,-5)],color,2,true)
			_box(at+Vector2(10,-12),3,3,color)
			for i in 3: _box(at+Vector2(-12+i*3,-9),1.2,4,INK)
		"rifle":
			_poly(at,[-25,-5,-14,-5,-12,-8,14,-8,14,-1,5,-1,8,8,2,10,-1,-1,-7,-1,-10,7,-15,7,-12,-1,-25,4],color)
			_box(at+Vector2(12,-6),13,3,color)
			_box(at+Vector2(-11,-11),9,4,color)
			_box(at+Vector2(16,-9),2,5,color)
			for i in 3: _box(at+Vector2(5+i*3,-7),1,3,INK)
		"shotgun":
			_box(at+Vector2(-11,-6),36,4,color)
			_box(at+Vector2(-1,-2),15,4,GOLD)
			_poly(at,[-25,1,-11,-6,-2,-4,-7,1,-14,2,-25,9],color)
			_box(at+Vector2(20,-8),2,3,color)
		_:
			_box(at-Vector2(7,1),14,2,color)

func _gear():
	var a = Vector2(roundf(size.x*0.5)-191,size.y-96)
	for i in 5:
		var b = a+Vector2(i*78,0)
		var selected: bool = i == 0 and _p.weapon=="pistol" or i == 1 and _p.weapon!="pistol"
		var col = ORANGE if selected else MUTED
		_cut(b,70,68,Color("#281b14ee") if selected else PANEL)
		_box(b,70,3 if selected else 1,col if selected else FAINT)
		_text(b+Vector2(7,20),str(i+1),17,col)
		var c = b+Vector2(35,36)
		match i:
			0: _gun(c,"pistol",IVORY)
			1: _gun(c, _p.primary if _p.primary else "", IVORY if _p.primary else MUTED)
			2:
				draw_rect(Rect2(c-Vector2(15,10),Vector2(30,23)),ALERT)
				draw_rect(Rect2(c-Vector2(6,14),Vector2(12,5)),ALERT,false,2)
				_cross(c+Vector2(0,1),IVORY,7)
			3:
				_box(c-Vector2(10,13),20,26,GOLD)
				_box(c-Vector2(11,14),22,3,IVORY)
				_box(c+Vector2(-11,11),22,3,IVORY)
				for t in [-7,5]: _box(c+Vector2(-10,t),20,2,Color("#b06e3b"))
				draw_circle(c,4,INK)
			4:
				_poly(c,[-4,-11,4,-11,8,-6,8,13,-8,13,-8,-6],BLUE)
				_box(c-Vector2(5,15),10,3,IVORY)
				_box(c-Vector2(8,4),16,10,Color("#3985a5"))
				_box(c-Vector2(6,3),2,7,IVORY)
		if i>=2:
			var amount: int = _p[["med","food","water"][i-2]]
			_text(b+Vector2(49,60),str(amount),18,IVORY if amount else ALERT)

func _ammo():
	var a = size - Vector2(265,124)
	_cut(a,235,96)
	_text(a+Vector2(16,30),WEAPONS[_p.weapon],23,IVORY)
	draw_set_transform(a+Vector2(54,57),0,Vector2(1.5,1.5))
	_gun(Vector2.ZERO,_p.weapon,MUTED)
	draw_set_transform(Vector2.ZERO)
	_text(a+Vector2(108,67),"%02d"%_p.mag,42,ALERT if _p.mag<=3 else IVORY,HEAD)
	_text(a+Vector2(162,67),"/  %d"%_p.reserve,22,MUTED)
	if _p.reload>0:
		_cut(a+Vector2(90,-38),145,32)
		_text(a+Vector2(106,-15),"RECARGANDO",19,GOLD)
		_gauge(a+Vector2(16,81),203,5,100*(1.0-_p.reload/Sim.weapons[_p.weapon].reload),GOLD)
	else:
		_gauge(a+Vector2(16,81),203,5,100.0*_p.mag/Sim.weapons[_p.weapon].capacity,ORANGE)
		if _p.mag<Sim.weapons[_p.weapon].capacity:
			_text(a+Vector2(109,22),"R   RECARGAR" if _p.reserve else "SIN RESERVA",16,MUTED)

func _messages():
	if not _pickup.is_empty():
		var s = "RECOGER   "+_pickup.to_upper()
		var w = FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+66
		var a = (size*0.5+Vector2(-w*0.5,87)).round()
		_cut(a,w,40,Color("#0d1413ee"))
		_box(a+Vector2(7,7),26,26,ORANGE)
		_text(a+Vector2(16,27),"E",20,INK)
		_text(a+Vector2(44,27),s,19)
	if not toast.is_empty():
		var w = FONT.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+50
		_cut(Vector2((size.x-w)*0.5,53),w,43)
		_box(Vector2((size.x-w)*0.5,53),4,43,ORANGE)
		_center(Vector2(size.x*0.5,82),toast,23)

func _reticle():
	for i in 4:
		var d = Vector2.RIGHT.rotated(i*PI/2)
		draw_line(cursor+7*d,cursor+16*d,Color("#10100ecc"),4,true)
		draw_line(cursor+8*d,cursor+15*d,IVORY,2,true)
		if hit>0:
			var u = d.rotated(QUARTER)
			draw_line(cursor+10*u,cursor+22*u,Color(ORANGE,hit),3,true)
	draw_circle(cursor,2.7,INK)
	draw_circle(cursor,1.6,IVORY)
	if _p.reload>0:
		draw_arc(cursor,22,-PI/2,-PI/2+TAU*(1.0-_p.reload/Sim.weapons[_p.weapon].reload),40,GOLD,3,true)

# Both maps use the same bearing as the camera. No remote players are disclosed.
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

func _radar():
	var c = Vector2(size.x-120,123)
	draw_circle(c,95,PANEL)
	draw_circle(c,82, Color("#3b4a3ef2"))
	_stroke_map(c,_pos,2.65,81)
	draw_arc(c,83,0,TAU,96,INK,6,true)
	for i in 32:
		var dir = Vector2.RIGHT.rotated(i*TAU/32)
		draw_line(c+dir*84,c+dir*(92 if i%4==0 else 87),MUTED if i%4==0 else FAINT,1.3,true)
	draw_arc(c,81,0,TAU,96,FAINT,1.1,true)
	var north = c+Vector2(63,-63)
	draw_circle(north,12,INK)
	_center(north+Vector2(0,7),"N",19,ORANGE)
	_map_marker(c)
	_cut(c+Vector2(-43,84),86,31)
	_box(c+Vector2(-37,89),21,21,MUTED)
	_text(c+Vector2(-33,105),"M",16,INK)
	_text(c+Vector2(-9,105),"MAPA",16)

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
	_text(Vector2(38,132),"%s    /    %03d  %03d" % [_area.to_upper(), roundi(_pos.x),roundi(_pos.y)],21)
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

