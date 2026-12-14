extends Node
# All 21 islands. Autoloaded as `Islands`.
# style: volcano, forest, swamp, atoll, canyon, tundra, desert, karst, highlands, jungle, crater, pillars, badlands
var list: Array[Dictionary] = []

func _d(i:int, id:String, nm:String, mand:bool, style:String, hazard:String, lo:Color, mid:Color, hi:Color,
		fog:Color, sky:Color, fog_d:float, h:float, rad:float, boss:String, land:String) -> void:
	list.append({"index":i,"id":id,"name":nm,"mandatory":mand,"style":style,"hazard":hazard,
		"lo":lo,"mid":mid,"hi":hi,"fog":fog,"sky":sky,"fog_density":fog_d,"height":h,"radius":rad,
		"boss":boss,"landmark":land,"seed":1000 + i * 7919})

func _ready() -> void:
	var c := func(r:float, g:float, b:float) -> Color: return Color(r, g, b)
	_d(0,"havens_edge","Haven's Edge",true,"forest","none",c.call(.10,.28,.08),c.call(.30,.24,.14),c.call(.55,.52,.46),c.call(.55,.65,.70),c.call(.35,.55,.85),.004,35,550,"Alpha Bog-Crawler","Fortified coastal village")
	_d(1,"kurogane","Kurogane-jima",true,"volcano","ash",c.call(.25,.35,.12),c.call(.12,.10,.12),c.call(.95,.96,1.0),c.call(.45,.40,.45),c.call(.55,.35,.45),.010,140,750,"Oni Warlord Shuten","Snow volcano, torii shrines, pagoda castle")
	_d(2,"mirewood","Mirewood Hollow",true,"swamp","spores",c.call(.08,.20,.10),c.call(.20,.28,.12),c.call(.40,.45,.25),c.call(.30,.45,.25),c.call(.30,.45,.30),.020,18,600,"The Drowned Matriarch","Sunken cypress cathedral")
	_d(3,"saltbone","Saltbone Atoll",true,"atoll","tide",c.call(.92,.88,.70),c.call(.20,.60,.65),c.call(.95,.95,.90),c.call(.65,.85,.90),c.call(.25,.65,.95),.003,9,700,"Leviathan Crab King","Bone-white reef ring")
	_d(4,"emberfall","Emberfall Canyon",true,"canyon","lava",c.call(.55,.20,.08),c.call(.35,.12,.08),c.call(.85,.45,.15),c.call(.60,.25,.10),c.call(.75,.35,.15),.007,50,650,"Magma Wyrm Ignarok","Lava-fall canyons")
	_d(5,"frostveil","Frostveil Reach",true,"tundra","blizzard",c.call(.85,.92,.98),c.call(.65,.78,.90),c.call(1,1,1),c.call(.80,.88,.95),c.call(.55,.70,.90),.015,70,650,"Rimefang Direwolf Queen","Glacier ship-graveyard")
	_d(6,"sandglass","Sandglass Expanse",true,"desert","sandstorm",c.call(.88,.72,.40),c.call(.75,.55,.28),c.call(.95,.85,.60),c.call(.85,.70,.45),c.call(.95,.75,.40),.010,25,700,"Sand Colossus Khepru","Buried ship tombs")
	_d(7,"whisperjade","Whisperjade Karst",true,"karst","mist",c.call(.10,.35,.25),c.call(.35,.45,.40),c.call(.70,.80,.75),c.call(.55,.75,.70),c.call(.45,.70,.65),.018,90,600,"Mist Serpent Jiaolong","Limestone spires & rope monasteries")
	_d(8,"ravencrag","Ravencrag Highlands",true,"highlands","lightning",c.call(.18,.25,.15),c.call(.30,.30,.35),c.call(.65,.65,.72),c.call(.35,.38,.48),c.call(.25,.28,.40),.009,80,650,"Storm Roc Thunderwing","Gothic cliff-castle")
	_d(9,"gloamroot","Gloamroot Jungle",true,"jungle","spores",c.call(.05,.30,.12),c.call(.10,.45,.20),c.call(.50,.80,.35),c.call(.20,.50,.30),c.call(.15,.55,.35),.014,45,700,"World-Tree Hydra Yggmaw","Giant glowing tree-city")
	_d(10,"hollowthrone","Hollowthrone Crater",true,"crater","mist",c.call(.12,.10,.14),c.call(.22,.16,.25),c.call(.50,.35,.55),c.call(.30,.20,.35),c.call(.35,.15,.40),.018,60,800,"The Curse-Born King","Obsidian palace, origin of the curse")
	_d(11,"skyspire","Skyspire Pillars",false,"pillars","lightning",c.call(.60,.75,.90),c.call(.55,.60,.70),c.call(1,.98,.92),c.call(.75,.85,.95),c.call(.40,.65,1),.003,200,600,"Cloud Titan Aeolus","Floating rock pillars")
	_d(12,"bloodtide","Bloodtide Shallows",false,"atoll","tide",c.call(.55,.10,.12),c.call(.40,.08,.12),c.call(.80,.30,.30),c.call(.50,.15,.18),c.call(.65,.15,.20),.012,12,650,"Crimson Kraken Mother","Blood-red tidal flats")
	_d(13,"ashen","Ashen Wastes",false,"badlands","ash",c.call(.20,.20,.22),c.call(.30,.28,.28),c.call(.60,.58,.56),c.call(.40,.38,.38),c.call(.45,.40,.40),.016,35,650,"Phoenix of Cinders","Burnt black forest")
	_d(14,"glasswake","Glasswake Salt Flats",false,"desert","sandstorm",c.call(.90,.92,.95),c.call(.70,.80,.90),c.call(1,1,1),c.call(.85,.90,.95),c.call(.55,.75,.95),.005,8,750,"Mirror Mantis Lord","Mirror-flat salt lake")
	_d(15,"thornheart","Thornheart Maze",false,"forest","spores",c.call(.15,.10,.18),c.call(.30,.12,.30),c.call(.60,.25,.55),c.call(.30,.15,.35),c.call(.35,.15,.45),.020,30,600,"Briar Queen Mordessa","Living hedge labyrinth")
	_d(16,"ironmaw","Ironmaw Foundry",false,"badlands","lava",c.call(.25,.22,.20),c.call(.45,.30,.18),c.call(.80,.55,.25),c.call(.35,.25,.18),c.call(.50,.30,.18),.013,40,650,"Iron Colossus Ferrox","Colossal abandoned shipyard-forge")
	_d(17,"lanternmoor","Lanternmoor Fens",false,"swamp","mist",c.call(.10,.15,.25),c.call(.20,.30,.45),c.call(.50,.75,.95),c.call(.20,.30,.50),c.call(.15,.20,.45),.019,15,650,"Will-o-Wisp Sovereign","Floating lantern marsh")
	_d(18,"voidmarrow","Voidmarrow Rift",false,"crater","mist",c.call(.03,.02,.06),c.call(.15,.05,.25),c.call(.55,.20,.85),c.call(.20,.05,.30),c.call(.10,.02,.18),.020,70,700,"Void Eater Nihilax","Inverted-gravity fractured island")
	_d(19,"tidebreak","Tidebreak Fjords",false,"canyon","blizzard",c.call(.20,.35,.45),c.call(.35,.45,.55),c.call(.90,.95,1),c.call(.60,.75,.85),c.call(.40,.60,.85),.010,90,700,"Frost Leviathan Hrimthur","Longship fjords under ice cliffs")
	_d(20,"worldsend","Worldsend Throne",false,"pillars","mist",c.call(.15,.05,.05),c.call(.40,.10,.10),c.call(1,.80,.30),c.call(.30,.08,.10),c.call(.60,.15,.10),.014,250,800,"The First Butcher","Golden throne on a blood-red mountain")
