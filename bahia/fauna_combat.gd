extends RefCounted
## Bahía local. La simulación decide cada impacto, nunca el fin de un clip.
const MUTANTS=["rastrero","vocero","coraza","salobre"]
const ZOMBIES=["caminante","corredor","pesado"]
# Aviso, contacto, recuperación, alcance en metros y daño sin armadura.
const ATTACKS={
	"mordida":[.4,.15,1.1,1.3,12],
	"salto":[.9,.3,1.8,4.,18],
	"grito":[1.3,.5,3.,65.,0],
	"zarpazo":[.55,.2,1.2,1.6,14],
	"embestida":[1.2,.45,2.4,6.,28],
	"golpe":[.95,.2,1.9,2.,22],
	"escupitajo":[1.,.2,2.,9.,8],
	"barrido":[.7,.25,1.6,1.8,15],
	"dentellada":[.62,.18,1.35,1.15,13],
	"aranazo":[.32,.15,1.,1.45,10],
	"mazazo":[1.05,.23,2.,1.65,21],
}
const CHOICES={
	"rastrero":["mordida","salto"],"vocero":["zarpazo","grito"],
	"coraza":["golpe","embestida"],"salobre":["barrido","escupitajo"],
	"caminante":["dentellada"],"corredor":["aranazo"],"pesado":["mazazo"]
}
var pools=[]

func setup(p,species:String):
	p.merge({"species":species,"brain":"patrulla","attack":"","began":0.,
		"stun_until":0.,"scream_until":0.,"struck":{},"advance":0.,
		"locked":false,"aim_point":Vector2.ZERO,"last_seen":Vector2.ZERO},true)
	if p.infected:p.name=species.capitalize()

func interrupt(p,now:float,duration:float):
	p.attack=""
	p.stun_until=maxf(p.stun_until,now+duration)
	p.brain="aturdido" if p.alive else "muerto"

func start(sim,p,q,attack:String)->bool:
	if not p.alive or p.attack!="" or p.stun_until>sim._clock or p.reload>0.:return false
	if attack not in CHOICES[p.species] or not q or not q.alive or q.shield>0.:return false
	if attack=="grito" and sim._clock<p.scream_until:return false
	p.target=q.id
	p.began=sim._clock
	p.attack=attack
	p.brain="alerta"
	p.locked=false
	p.struck.clear()
	p.advance=0.
	p.aim_point=sim._pos(q)
	p.angle=sim._pos(p).direction_to(p.aim_point).angle()
	return true

func phase(p,now:float)->float:
	if p.attack=="":return 0.
	var spec=ATTACKS[p.attack]
	var t=now-p.began
	if t<spec[0]:return .45*t/spec[0]
	t-=spec[0]
	if t<spec[1]:return .45+.15*t/spec[1]
	return minf(1.,.6+.4*(t-spec[1])/spec[2])

func _valid(p,q)->bool:
	return p.id!=q.id and q.alive and q.shield<=0. and not (p.infected and q.infected)

func _strike(sim,p,spec,charging:bool):
	var origin=sim._pos(p)
	var axis=Vector2.from_angle(p.angle)
	for q in sim._players.values():
		if p.struck.has(q.id) or not _valid(p,q):continue
		var v=sim._pos(q)-origin
		if charging:
			if v.length()>.52:continue
		else:
			if v.length()>spec[3]:continue
			if p.attack!="barrido" and v.length()>.001 and axis.dot(v.normalized())<cos(deg_to_rad(50.)):continue
		if not sim._visible(p,q):continue
		p.struck[q.id]=true
		sim._damage(q,p,spec[4])

func _dash(sim,p,spec,fraction:float):
	# Los subpasos impiden atravesar blancos o muros incluso con un tick largo.
	var axis=Vector2.from_angle(p.angle)
	var goal=spec[3]*fraction
	_strike(sim,p,spec,true)
	while goal-p.advance>.00001:
		var length=minf(.15,goal-p.advance)
		var next=sim._pos(p)+axis*length
		if not sim._free(next) or sim._trace(sim._pos(p),axis,length)<length:
			interrupt(p,sim._clock,2.4 if p.attack=="embestida" else 1.1)
			return
		p.x=next.x
		p.y=next.y
		p.advance+=length
		_strike(sim,p,spec,true)

func _scream(sim,p):
	p.scream_until=sim._clock+25.
	for other in sim._players.values():
		if other.id==p.id or not other.alive or not other.infected:continue
		if sim._pos(other).distance_to(sim._pos(p))<=65. and sim._visible(p,other):
			other.alert=sim._clock+8.
			other.goal=p.aim_point
			other.route.clear()
	if sim.has_method("rally_scream"):sim.rally_scream(p)

func _spit(sim,p,spec):
	var origin=sim._pos(p)
	var delta=(p.aim_point-origin).limit_length(spec[3])
	if sim._trace(origin,delta,1.)<1.:return
	var at=origin+delta
	if not sim._free(at):return
	var pool={"x":at.x,"y":at.y,"radius":1.15,"owner":p.id,"tick":sim._clock+1.,"remaining":3}
	pools.append(pool)
	_splash(sim,pool,spec[4])

func _splash(sim,pool,power:int):
	var source=sim._players.get(pool.owner)
	var at=sim._pos(pool)
	for q in sim._players.values():
		if not q.alive or q.infected or q.shield>0.:continue
		var delta=sim._pos(q)-at
		if delta.length()<=pool.radius and sim._trace(at,delta,1.)>=1.:
			sim._damage(q,source,power)

func tick_pools(sim):
	for i in range(pools.size()-1,-1,-1):
		var pool=pools[i]
		while pool.remaining>0 and pool.tick<=sim._clock+.00001:
			_splash(sim,pool,3)
			pool.remaining-=1
			pool.tick+=1.
		if pool.remaining==0:pools.remove_at(i)

func _advance(sim,p)->Dictionary:
	var spec=ATTACKS[p.attack]
	var elapsed=sim._clock-p.began
	var target=sim._players.get(p.target)
	if not p.locked:
		# Al cargar peso o lanzar saliva ya no pueden girar detrás de quien esquiva.
		var commit_time=spec[0]*.68 if p.attack in ["salto","embestida","escupitajo","mazazo","golpe"] else spec[0]
		if elapsed<commit_time and target and _valid(p,target) and sim._visible(p,target):
			p.aim_point=sim._pos(target)
			p.angle=sim._pos(p).direction_to(p.aim_point).angle()
		if elapsed+.00001<spec[0]:return {}
		p.locked=true
		p.brain="ataque"
		if p.attack=="grito":_scream(sim,p)
		if p.attack=="escupitajo":_spit(sim,p,spec)
	var fraction=clampf((elapsed-spec[0])/spec[1],0.,1.)
	match p.attack:
		"salto","embestida":
			if p.advance<spec[3]-.00001:_dash(sim,p,spec,fraction)
		"grito","escupitajo":pass
		_:
			if fraction<1.:_strike(sim,p,spec,false)
	if elapsed>=spec[0]+spec[1]+spec[2]:
		p.attack=""
		p.rethink=0.
		p.brain="busca"
	return {}

func _intent(direction:Vector2,angle:float)->Dictionary:
	return {"dx":direction.x,"dy":direction.y,"angle":angle}

func _route(sim,p)->Dictionary:
	var origin=sim._pos(p)
	p.brain="busca" if p.alert>sim._clock else "patrulla"
	while not p.route.is_empty() and origin.distance_to(p.route[0])<.21:
		p.route.remove_at(0)
	if p.route.is_empty():return {}
	var heading=origin.direction_to(p.route[0])
	return _intent(heading,heading.angle())

func ai(sim,p)->Dictionary:
	if p.stun_until>sim._clock:return {}
	if p.attack!="":return _advance(sim,p)
	var origin=sim._pos(p)
	if sim._clock>=p.rethink:
		var previous=p.target
		sim._think(p,origin)
		if previous and not p.target and p.last_seen!=Vector2.ZERO:
			p.alert=sim._clock+5.
			p.goal=p.last_seen
			p.route=sim._path(origin,p.goal)
	var q=sim._players.get(p.target)
	if not q or not _valid(p,q) or not sim._visible(p,q):
		if not p.infected and p.use_delay<=0.:
			if p.hp<46 and p.med:sim._perform(p,"med")
			elif p.hunger<42 and p.food:sim._perform(p,"food")
			elif p.thirst<42 and p.water:sim._perform(p,"water")
		return _route(sim,p)
	p.last_seen=sim._pos(q)
	var offset=p.last_seen-origin
	var d=offset.length()
	var axis=offset.normalized()
	var choice=""
	p.brain="persigue"
	match p.species:
		"rastrero":choice="mordida" if d<=1.3 else "salto"
		"vocero":
			if d<=1.6:choice="zarpazo"
			elif sim._clock>=p.scream_until:choice="grito"
		"coraza":choice="golpe" if d<=2. else "embestida"
		"salobre":choice="barrido" if d<=1.8 else "escupitajo"
		"caminante","corredor","pesado":choice=CHOICES[p.species][0]
	if choice!="" and d<=ATTACKS[choice][3]:
		if sim._clock>=p.next_shot:start(sim,p,q,choice)
		return _intent(Vector2.ZERO,axis.angle())
	return _intent(axis,axis.angle())
