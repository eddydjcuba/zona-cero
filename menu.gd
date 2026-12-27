extends Control

signal select(key:String)
signal hover
const FACE=preload("res://public/Anton-Regular.ttf")
const FONT=preload("res://public/BarlowCondensed-SemiBold.ttf")
const COVER=preload("res://public/cover.png")
const TEXT=Color("f3eee0")
const DIM=Color("bcbcad")
const FIRE=Color("ff6021")
const INK=Color("141512")
var page="home"
var nickname=LineEdit.new()
var ip=LineEdit.new()
var status=""
var stats=""
var volume=.7
const VIDEO_ROWS=[
	["preset","Perfil"],["scale","Resolución 3D"],["shadows","Sombras"],
	["aa","Antialiasing"],["foliage","Vegetación"],["lighting","Iluminación"],
	["post","Posprocesado"]
]
var graphics
var video_focus:=0
var local_body=-1
var icons={}
var options=[]
var hot=""
var dragging=false
var t=0.0
var mark=Control.new()
var x:float
var y:float

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for id in ["crosshair","keyboard","users","settings","log-out","chevron-right","play","arrow-left","volume-2","maximize","shield","skull","radio","backpack","radio-tower"]:
		icons[id]=load("res://public/icons/"+id+".svg")
	for field in [nickname,ip]:
		add_child(field)
		field.size=Vector2(415,52)
		field.add_theme_font_override("font",FONT)
		field.add_theme_font_size_override("font_size",23)
		field.add_theme_color_override("font_color",TEXT)
		field.add_theme_color_override("caret_color",FIRE)
		for k in ["normal","focus"]:
			var style=StyleBoxFlat.new()
			style.bg_color=Color("171a18ee")
			style.content_margin_left=15
			style.set_border_width_all(1)
			style.border_color=FIRE if k=="focus" else Color("5a5b51")
			field.add_theme_stylebox_override(k,style)
		field.text_submitted.connect(func(_s):select.emit("connect"))
	nickname.max_length=16
	ip.max_length=80
	add_child(mark)
	mark.mouse_filter=MOUSE_FILTER_IGNORE
	mark.size=Vector2(650,181)
	var shader=Shader.new()
	shader.code="""
shader_type canvas_item;
float noise(vec2 v){return fract(52.982*fract(dot(v,vec2(.06711056,.00583715))));}
void fragment(){
	vec2 p=FRAGCOORD.xy;
	float n=noise(floor(p));
	float g=noise(floor(p*.32));
	float scratch=noise(floor((p+vec2(p.y*.6,0.))*vec2(.7,.06)));
	COLOR.a*=1.0-smoothstep(1.24,1.34,n+.3*g+.14*scratch);
	COLOR.rgb*=.90+.10*n;
}
"""
	mark.material=ShaderMaterial.new()
	mark.material.shader=shader
	mark.draw.connect(_title)
	set_page(page)

func _title():
	var fs=144
	var w=FACE.get_string_size("ZONA",HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
	mark.draw_string(FACE,Vector2(0,141),"ZONA",HORIZONTAL_ALIGNMENT_LEFT,-1,fs,TEXT)
	mark.draw_string(FACE,Vector2(w+19,141),"CERO",HORIZONTAL_ALIGNMENT_LEFT,-1,fs,FIRE)

func set_page(id:String):
	page=id
	status=""
	hot=""
	video_focus=0
	mouse_default_cursor_shape=CURSOR_ARROW
	dragging=false
	visible=page!=""
	mark.visible=page=="home"
	ip.visible=page=="network"
	nickname.visible=ip.visible
	options.clear()
	queue_redraw()

func _process(delta):
	if visible:
		t+=delta
		queue_redraw()

func _txt(px,py,s,fs=25,c=TEXT,face=FONT):
	draw_string(face,Vector2(px,py),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)

func _caps(px,py,s,spacing=3.0,fs=18,c=DIM):
	for a in s:
		_txt(px,py,a,fs,c)
		px+=FONT.get_string_size(a,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+spacing

func _icon(id,px,py,sz,c):
	draw_texture_rect(icons[id],Rect2(px,py,sz,sz),false,c)

func _btn(key,label,icon,top,primary=false,w=334):
	var h=62 if primary else 50
	var r=Rect2(x,y+top,w,h)
	options.append([key,r])
	var on=hot==key
	var fg=INK if primary else (FIRE if on else TEXT)
	if primary:
		var p=r.position
		var a=Vector2(w,0)
		var b=Vector2(0,h)
		draw_colored_polygon(PackedVector2Array([p,p+a,p+a+b-Vector2(0,10),p+a+b-Vector2(10,0),p+b]),Color("ff8b44") if on else FIRE)
		_icon("chevron-right",r.end.x-44,r.position.y+18,26,INK)
	elif on:
		draw_rect(r,Color("ff712113"))
		draw_rect(Rect2(r.position,Vector2(3,h)),FIRE)
	var offset=6 if on and not primary else 0
	_icon(icon,x+19+offset,r.get_center().y-12,24,fg)
	_caps(x+61+offset,r.get_center().y+9,label,1.6,26 if primary else 24,fg)

func _pointer(pos):
	for item in options:
		if item[1].has_point(pos): return item[0]
	return ""

func _unhandled_key_input(e:InputEvent) -> void:
	if page!="video" or not visible or not e is InputEventKey or not e.pressed or e.echo:return
	match e.keycode:
		KEY_UP,KEY_DOWN,KEY_TAB:
			var back=e.keycode==KEY_UP or (e.keycode==KEY_TAB and e.shift_pressed)
			video_focus=wrapi(video_focus+(-1 if back else 1),0,VIDEO_ROWS.size()+2)
			hot="next:"+VIDEO_ROWS[video_focus][0] if video_focus<VIDEO_ROWS.size() else ("settings" if video_focus==VIDEO_ROWS.size() else "reset_video")
			hover.emit()
		KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_SPACE:
			if video_focus<VIDEO_ROWS.size():
				hot=("prev:" if e.keycode==KEY_LEFT else "next:")+VIDEO_ROWS[video_focus][0]
				if graphics:select.emit(hot)
			elif e.keycode in [KEY_ENTER,KEY_SPACE]:
				select.emit("settings" if video_focus==VIDEO_ROWS.size() else "reset_video")
			else:
				video_focus=VIDEO_ROWS.size() if e.keycode==KEY_LEFT else VIDEO_ROWS.size()+1
				hot="settings" if video_focus==VIDEO_ROWS.size() else "reset_video"
		_:return
	get_viewport().set_input_as_handled()

func _gui_input(e):
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		var prev=hot
		hot=_pointer(e.position)
		if page=="video" and hot!="":
			if hot=="settings":video_focus=VIDEO_ROWS.size()
			elif hot=="reset_video":video_focus=VIDEO_ROWS.size()+1
			else:
				for i in VIDEO_ROWS.size():
					if hot.ends_with(":"+VIDEO_ROWS[i][0]):video_focus=i
		mouse_default_cursor_shape=CURSOR_POINTING_HAND if hot!="" else CURSOR_ARROW
		if hot!="" and prev!=hot: hover.emit()
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			dragging=e.pressed and hot=="volume"
			if e.pressed and hot!="" and not dragging: select.emit(hot)
		if dragging:
			volume=clampf((e.position.x-x)/390,0,1)
			select.emit("volume")

func _background():
	if page in ["pause","dead"]:
		draw_rect(Rect2(Vector2.ZERO,size),Color("090d0ccc"))
		return
	var scale_factor=maxf(size.x/COVER.get_width(),size.y/COVER.get_height())
	var extent=COVER.get_size()*scale_factor
	draw_texture_rect(COVER,Rect2((size-extent)/2,extent),false)
	var tint=Color("07090797") if page=="home" else Color("070907e9")
	var clear=Color("07090700")
	draw_polygon([Vector2.ZERO,Vector2(size.x*.54,0),Vector2(size.x*.54,size.y),Vector2(0,size.y)],[tint,clear,clear,tint])
	draw_polygon([Vector2.ZERO,Vector2(780,0),Vector2(780,size.y),Vector2(0,size.y)],[Color("0709079a"),clear,clear,Color("07090750")])
	if page!="home": draw_rect(Rect2(Vector2.ZERO,size),Color("05090567"))
	for i in 58:
		var fy=fmod(i*147.3+t*(7+i%16),size.y*.72)
		var at=Vector2(fmod(i*377.4,size.x)+sin(i*11+t*.7)*16,size.y-fy)
		var a=(1-fy/(size.y*.72))*(.54+.46*cos(i+t))
		draw_line(at,at+Vector2(1,-2-i%4),Color(FIRE,a),1+i%2,true)

func _eyebrow(label):
	for i in 3:
		var p=Vector2(x+i*10,y+5)
		draw_colored_polygon(PackedVector2Array([p,p+Vector2(7,0),p+Vector2(13,-18),p+Vector2(6,-18)]),FIRE)
	_caps(x+48,y+3,label,3.5,19,TEXT)

func _video_settings():
	y-=44
	_eyebrow("AJUSTES   /   VÍDEO")
	_txt(x,y+89,"GRÁFICOS",70,TEXT,FACE)
	var panel_width=552
	for i in VIDEO_ROWS.size():
		var key:String=VIDEO_ROWS[i][0]
		var r=Rect2(x,y+119+i*52,panel_width,50)
		var mid=r.get_center().y
		var on=hot.ends_with(":"+key) or (hot.is_empty() and video_focus==i)
		draw_rect(r,Color("33241ae8") if on else Color("111713d9"))
		if on:draw_rect(Rect2(r.position,Vector2(4,50)),FIRE)
		_txt(x+20,mid+8,VIDEO_ROWS[i][1],23,TEXT if on or i==0 else DIM)
		var value=str(graphics.label(key)) if graphics else "—"
		var tone=FIRE if i==0 else TEXT
		draw_string(FONT,Vector2(x+280,mid+8),value,HORIZONTAL_ALIGNMENT_CENTER,220,23,tone)
		for direction in [-1,1]:
			var id=("prev:" if direction==-1 else "next:")+key
			var p=Vector2(x+390+direction*136,mid)
			var accent=FIRE if hot==id else (TEXT if on else DIM)
			draw_polyline([p+Vector2(-3*direction,-6),p+Vector2(3*direction,0),p+Vector2(-3*direction,6)],accent,2.4,true)
			if graphics:options.append([id,Rect2(p-Vector2(26,25),Vector2(52,50))])
		# Arrows take precedence over the whole-row forward action.
		if graphics:options.append(["next:"+key,r])
	_txt(x,y+516,"Los cambios se guardan automáticamente y se aplican al jugar.",20,DIM)
	_btn("settings","VOLVER","arrow-left",545,false,195)
	var reset=Rect2(x+299,y+545,253,50)
	options.append(["reset_video",reset])
	var active=hot=="reset_video"
	draw_rect(reset,Color("ff712113") if active else Color("1013118c"))
	draw_rect(reset,FIRE if active else Color("abae9655"),false,1)
	var width=FONT.get_string_size("RESTABLECER",HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+26
	_caps(reset.get_center().x-width*.5,reset.position.y+33,"RESTABLECER",2.6,23,FIRE if active else TEXT)

func _draw():
	if not visible:return
	options.clear()
	x=roundf(size.x*.078)
	y=roundf(size.y*.5-256)
	_background()
	match page:
		"home":
			_eyebrow("SUPERVIVENCIA   /   PVP")
			mark.position=Vector2(x-3,y+16)
			_btn("network","JUGAR EN RED","radio-tower",221,true)
			if OS.get_name() in ["Windows","Linux","macOS"]:
				_btn("local","JUGAR LOCAL","crosshair",301)
			else:
				_btn("offline","ENTRENAMIENTO","crosshair",301)
			_btn("help","CONTROLES","keyboard",357)
			_btn("settings","AJUSTES","settings",413)
			_btn("exit","SALIR","log-out",469)
			_caps(x,size.y-39,"V. 1.5   /   ALFA",2.4,16,Color("b4b3a4"))
		"local":
			_eyebrow("PARTIDA LOCAL   /   PC")
			_txt(x,y+100,"SUPERVIVAL",72,TEXT,FACE)
			_txt(x,y+157,"Bahía del Vigía   ·   8 × 8 km   ·   Con bots",23)
			_btn("bahia","BAHÍA DEL VIGÍA","play",202,true,420)
			_btn("offline","ENTRENAMIENTO","crosshair",290)
			_btn("body","PERSONAJE   /   "+["BRUNO","INÉS","DARÍO","VERA"][maxi(local_body,0)],"chevron-right",350,false,420)
			_txt(x,y+438,"Partida sin conexión. Al salir se reinicia.",20)
			_btn("home","VOLVER","arrow-left",469)
		"loading_bay":
			_eyebrow("SUPERVIVAL   /   PC")
			_txt(x,y+130,"BAHÍA DEL VIGÍA",65,TEXT,FACE)
			_txt(x,y+215,"Cargando la isla y los interiores…",27)
			_txt(x,y+266,"La primera carga puede tardar varios minutos.",20)
		"network","connecting":
			_eyebrow("SERVIDOR DEDICADO")
			_txt(x,y+100,"JUGAR EN RED",75,TEXT,FACE)
			if page=="network":
				_caps(x,y+162,"SUPERVIVIENTE")
				nickname.position=Vector2(x,y+176)
				_caps(x,y+273,"IP DEL SERVIDOR")
				ip.position=Vector2(x,y+286)
				_txt(x,y+369,status if status else "UDP 27740    /    Hasta 16 jugadores en el mismo mapa",20,Color("ffa269") if status else DIM)
				_btn("connect","CONECTAR","radio-tower",400,true,415)
			else:
				_txt(x,y+226,"Conectando con "+ip.text+"…",30)
			_btn("home","VOLVER","arrow-left",483)
		"help":
			_eyebrow("GUÍA DE CAMPO")
			_txt(x,y+89,"CONTROLES",70,TEXT,FACE)
			var lines=[["W A S D","Moverte"],["MAYÚS","Correr"],["C  /  Z","Agacharte / tumbarte en Bahía"],["CLIC DER. / IZQ.","Apuntar en Bahía / disparar"],["RUEDA","Acercar o alejar la cámara"],["E  /  R","Recoger / Recargar"],["1  /  2","Pistola / Arma principal"],["3  /  4  /  5","Curarte / Comer / Beber"],["M  /  ESC","Mapa / Menú"]]
			for i in lines.size():
				_txt(x,y+144+i*36,lines[i][0],21,FIRE)
				_txt(x+193,y+144+i*36,lines[i][1],23)
			_txt(x,y+464,"TAB",21,FIRE)
			_txt(x+193,y+464,"Ver supervivientes en red",23)
			_btn("home","VOLVER","arrow-left",493)
		"settings":
			_eyebrow("CONFIGURACIÓN")
			_txt(x,y+90,"AJUSTES",70,TEXT,FACE)
			_caps(x,y+162,"VOLUMEN    "+str(roundi(volume*100))+" %")
			draw_rect(Rect2(x,y+188,390,5),Color("5b5d55"))
			draw_rect(Rect2(x,y+188,390*volume,5),FIRE)
			draw_rect(Rect2(x+390*volume-5,y+179,10,22),TEXT)
			options.append(["volume",Rect2(x-7,y+168,410,46)])
			_btn("fullscreen","MODO VENTANA" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "PANTALLA COMPLETA","maximize",242,false,400)
			_btn("video","GRÁFICOS","settings",310,false,400)
			if graphics:
				draw_string(FONT,Vector2(x+206,y+342),graphics.label("preset"),HORIZONTAL_ALIGNMENT_RIGHT,147,22,DIM)
				_icon("chevron-right",x+364,y+324,22,FIRE if hot=="video" else DIM)
			_btn("home","VOLVER","arrow-left",466)
		"video":
			_video_settings()
		"pause","dead":
			_eyebrow("ZONA CERO")
			_txt(x,y+123,"HAS MUERTO" if page=="dead" else "MENÚ DE PARTIDA",83,FIRE if page=="dead" else TEXT,FACE)
			_txt(x,y+185,stats,25)
			_btn("respawn" if page=="dead" else "resume","REAPARECER" if page=="dead" else "CONTINUAR","play",246,true)
			_btn("home","SALIR AL MENÚ","log-out",335)
