extends RefCounted
## 燧原的钟与人。每秒结算一次，行动、天气和居民共用一条时间线。

enum Family { WAITING, HOME, STRANDED, LETTER, SETTLED }
enum Crop { VINE, BACKUP, RIPE, CELLAR, LOST }
enum Shop { UNDECIDED, OPEN, PLATFORM, FOLDED }
enum Cargo { AUTO, PEOPLE, FUEL, BOTH }

const NAMES := {
	"noodle": "陈姨 · 热汤面", "repair": "阿鲁 · 修车工", "rail": "秦班长 · 西货站",
	"east": "姜师傅 · 东街", "farm": "林禾 · 温室", "core": "老邱 · 热井塔", "below": "陶姐 · 换乘站"
}

# 操作名、工票开销、备件开销。对话和结算共用此表。
const OFFERS := {
	"bowl": ["寄两碗面在摊上  −1 工票", 1, 0],
	"wash": ["洗一摞碗  +1 工票 · 12 秒", 0, 0],
	"tow": ["给牵引车换件  −1 备件", 0, 1],
	"spare": ["收一个旧轴承  −2 工票", 2, 0],
	"haul": ["帮忙搬货  +2 工票 · 18 秒", 0, 0],
	"people": ["补上客厢包车费  −1 工票", 1, 0],
	"fuel": ["垫付燃料车运费  −1 工票", 1, 0],
	"note": ["代发家信  −1 工票", 1, 0],
	"seal": ["修好楼道气窗  −1 备件", 0, 1],
	"photo": ["听他讲照片里的事", 0, 0],
	"seed": ["给种子留个地下柜  −1 工票", 1, 0],
	"glass": ["给菜棚加厚帘  −1 备件", 0, 1],
	"pick": ["帮着分拣  +1 工票 · 15 秒", 0, 0],
	"home": ["认购东街热水  −1 工票", 1, 0],
	"plants": ["认购温室热水  −1 工票", 1, 0],
	"both": ["恢复两边均供", 0, 0],
	"cot": ["搭两张折叠床  −1 备件", 0, 1],
	"sort": ["拆旧座椅  +1 备件 · 24 秒", 0, 0],
	"nap": ["靠着暖气歇一阵  45 秒", 0, 0]
}

# 所有离散变量都以整数保存，避免 JSON 往返改变分支判定。
const START := {
	"t": 0, "tickets": 3, "parts": 1, "snow": 36, "target": 36, "weather_due": 0,
	"reserve": 40, "priority": 0, "heat_due": 0, "seal_until": 0, "curtain_until": 0,
	"chill": 0, "shelter": 0, "cots": 0, "excess": 0, "shop": Shop.UNDECIDED,
	"family": Family.WAITING, "letter": 0, "reply_due": 0, "service": 0, "rail_due": 0,
	"berthed": 0, "tow": 0, "order": Cargo.AUTO, "cargo": Cargo.AUTO,
	"crop": Crop.VINE, "frost": 0, "harvest_due": 0, "veg": 0, "bowls": 0,
	"meal_due": 0, "meals": 0, "shared": 0
}

var elapsed: float = 0.0
var cold: float = 0.0
var power: float = 0.0
var _rng := RandomNumberGenerator.new()
var _s: Dictionary[String, int] = {}


func reset(seed_value: int) -> void:
	_rng.seed = seed_value
	elapsed = 0.0
	_s.assign(START)
	_s.reserve = _rng.randi_range(32, 63)
	_s.snow = _rng.randi_range(20, 45)
	_s.target = _s.snow
	_s.weather_due = _rng.randi_range(23, 36)
	_s.rail_due = _rng.randi_range(79, 110)
	_s.harvest_due = _rng.randi_range(112, 145)
	_s.meal_due = _s.harvest_due + _rng.randi_range(7, 37)
	_s.bowls = maxi(0, _rng.randi_range(-2, 2))
	_heating()


func time_text() -> String:
	var minutes := (1060 + floori(_s.t / 3.0)) % 1440
	return "%02d:%02d" % [floori(minutes / 60.0), minutes % 60]


func pocket() -> String:
	return "工票 %d   备件 %d" % [_s.tickets, _s.parts]


func name_of(id: String) -> String:
	return NAMES.get(id, "过路人")


func train_here() -> bool:
	return _s.berthed == 1


func shelter_count() -> int:
	return _s.shelter


func shop_state() -> Vector3i:
	return Vector3i(_s.shop, _s.meals, _s.shared)


func reunited() -> bool:
	return _s.family == Family.HOME


func _beds() -> int:
	# 姜小满带来一张行军床，缝衣摊在站台时能把两张破床补齐。
	return 6 + _s.cots + int(_s.family == Family.HOME) + 2 * int(_s.shop == Shop.PLATFORM)


func snapshot() -> Dictionary:
	return {"version": 1, "elapsed": elapsed, "vars": _s.duplicate(),
		"seed": str(_rng.seed), "rng": str(_rng.state)}


func restore(data: Dictionary) -> void:
	reset(int(data.get("seed", "1")))
	if int(data.get("version", 0)) != 1 or not (data.get("vars") is Dictionary):
		return
	var values: Dictionary = data.vars
	for key: String in START:
		_s[key] = int(values.get(key, START[key]))
	elapsed = float(data.get("elapsed", _s.t))
	if data.has("rng"):
		_rng.state = int(data.rng)
	_heating()


func advance(dt: float) -> void:
	if not is_finite(dt) or dt <= 0.0:
		return
	elapsed += dt
	var end := floori(elapsed + 0.0000001)
	while _s.t < end:
		_s.t += 1
		_weather()
		_freight()
		_heating()
		_east()
		_farm()
		_kitchen()


func _weather() -> void:
	if _s.t >= _s.weather_due:
		if _s.target < 62:
			_s.target = _rng.randi_range(62, 100)
			_s.weather_due = _s.t + _rng.randi_range(55, 102)
		else:
			_s.target = _rng.randi_range(14, 53)
			_s.weather_due = _s.t + _rng.randi_range(48, 113)

	_s.snow += signi(_s.target - _s.snow) * mini(3, absi(_s.target - _s.snow))
	if _s.t % 6 == 0:
		_s.reserve = maxi(0, _s.reserve - 1)
	if _s.t == _s.heat_due and _s.priority != 0:
		_s.priority = 0


func _heating() -> void:
	cold = _s.snow * 0.01
	power = clampf(0.86 + _s.reserve * 0.0036 - cold * 0.55, 0.22, 1.0)


func harvest_state() -> int:
	return int(_s.crop)


func district_heat(id: String) -> float:
	var heat := power
	match id:
		"farm":
			heat += -0.035 + _s.priority * 0.22 + (0.25 if _s.curtain_until > _s.t else 0.0)
		"east":
			heat += -0.11 - _s.priority * 0.22 + (0.24 if _s.seal_until > _s.t else 0.0)
		"below":
			heat = 0.52 + power * 0.43
		"core":
			heat += 0.12
	return clampf(heat, 0.1, 1.0)


func _freight() -> void:
	if _s.reply_due == _s.t:
		if _s.letter:
			_s.family = Family.LETTER
		else:
			_s.family = Family.SETTLED

	if _s.t < _s.rail_due:
		return
	if train_here():
		_s.berthed = 0
		_s.rail_due = _s.t + _rng.randi_range(87, 136)

		return
	_s.berthed = 1
	_s.rail_due = _s.t + _rng.randi_range(35, 57)
	_s.service += 1
	_s.cargo = _s.order
	if _s.tow:
		_s.cargo = Cargo.BOTH
	elif _s.cargo == Cargo.AUTO:
		_s.cargo = Cargo.FUEL if _s.reserve < 32 or _s.snow >= 82 else Cargo.PEOPLE
	_s.order = Cargo.AUTO
	_s.tow = 0
	if _s.cargo != Cargo.PEOPLE:
		_s.reserve = mini(82, _s.reserve + 42)
	if _s.family == Family.WAITING:
		var reply_delay := _rng.randi_range(70, 99)
		if _s.cargo == Cargo.FUEL:
			_s.family = Family.STRANDED
			_s.reply_due = _s.t + reply_delay
		else:
			_reunion()
	elif _s.family == Family.LETTER and _s.cargo != Cargo.FUEL:
		_reunion()


func _reunion() -> void:
	_s.family = Family.HOME


func _east() -> void:
	# 楼体蓄热使搬家和返家都有滞后。清空冷量后才搬回。
	var heat := district_heat("east")
	if heat < 0.50:
		_s.chill = mini(32, _s.chill + 1)
	elif heat >= 0.61:
		_s.chill = maxi(0, _s.chill - 1)
	if _s.chill >= 17 and _s.shelter == 0:
		# 迁居取决于冷暖，不能因为玩家让某栋楼暖和了就改变天气的随机流。
		_s.shelter = clampi(6 + floori((_s.snow - 60) / 7.0), 6, 12)
	elif _s.chill == 0 and _s.shelter:
		_s.shelter = 0

	if _s.shelter > _beds():
		_s.excess += 1
	elif not _s.shelter:
		_s.excess = maxi(0, _s.excess - 1)


func _farm() -> void:
	if district_heat("farm") < 0.54:
		_s.frost += 1
	if _s.t < _s.harvest_due:
		return
	_s.harvest_due = _s.t + _rng.randi_range(123, 173)
	_s.veg = 1 if _s.frost < 24 else -1
	_s.frost = 0
	if _s.crop <= Crop.BACKUP:
		if _s.veg == 1:
			_s.crop = Crop.RIPE
		elif _s.crop == Crop.BACKUP:
			_s.crop = Crop.CELLAR
		else:
			_s.crop = Crop.LOST
	elif _s.crop == Crop.CELLAR and _s.veg == 1:
		_s.crop = Crop.RIPE


func _kitchen() -> void:
	if _s.t < _s.meal_due:
		return
	_s.meal_due = _s.t + _rng.randi_range(122, 161)
	_s.meals += 1
	var demand := 1 + (1 if _s.shelter > 0 else 0) + (2 if _s.excess >= 36 else 0)
	var food := _s.bowls + (3 if _s.veg == 1 else 0)
	_s.shared = 1 if food >= demand else 0
	_s.bowls = maxi(0, _s.bowls - demand)
	_s.excess = 0
	if _s.shop == Shop.UNDECIDED:
		if _s.shared and not _s.shelter:
			_s.shop = Shop.OPEN
		elif _s.shared:
			_s.shop = Shop.PLATFORM
		else:
			_s.shop = Shop.FOLDED


func _talk(id: String) -> String:
	match id:
		"noodle":
			if _s.meals > 1 and not _s.shared:
				return "这锅见了底了。昨儿还有人来问能不能先欠着。你看窗台上，寄下的碗还剩 %d 只。" % _s.bowls
			match _s.shop:
				Shop.OPEN: return "风把摊布撕了条口子，我妹三两针就补好了。她现在给邻居改棉袄，挣得比我多。"
				Shop.PLATFORM: return "我妹捎话来，说在站里补好了两张破帆布床。她那台缝纫机，抬下去可费了劲。"
				Shop.FOLDED: return "我妹跟车走了，留了把剪子。原本说好，我卖面，她就坐这儿补衣裳。"
			if _s.veg == 1: return "林禾的菜送来了。切开这番茄，香得跟城墙没修那会儿一样。"
			if _s.veg == -1: return "菜车没带东西来。晚上这么多人等着吃，我跟我妹也只剩一把挂面了。"
			if _s.bowls: return "瞧，窗台上倒扣了 %d 只碗，街坊寄的。没钱吃饭的人能揭一只。我妹还想挨着我摆个缝纫摊。" % _s.bowls
			return "你坐，炉子边空着。今天没人来寄面，窗台上连只碗也没有。我妹还想留着摆缝纫摊，哪养得起两口人。"
		"repair":
			if _s.tow: return "听这声儿，匀实！西站借走拉空车皮，跑完这趟，轴承怕是又得报废。"
			if train_here(): return "这班已经进站了。车头卸货那会儿，巷子里连说话都得靠喊。"
			return "我这牵引车就差个轴承。它要能跑一趟，把站里的空车皮拖出来，客厢和燃料车就都能放下。"
		"rail":
			if train_here():
				if _s.cargo == Cargo.BOTH: return "这可真难得，两边都卸上了。刚刚那阵鸣笛，是司机冲阿鲁道谢呢。"
				if _s.cargo == Cargo.FUEL: return "燃料接进来了。客厢上的人隔着玻璃跟我们挥手，手都贴白了。"
				return "人都下车了。热井那头问燃料什么时候到，我没敢把话说死。"
			if _s.tow: return "牵引车也到了。这次站台能多匀出一个位置。"
			if _s.order: return "这班运费有人垫了，我在单上签过字了。"
			if _s.reserve < 32 or _s.snow >= 82: return "白岭两节车，我只能拉进来一节。热井缺燃料，按惯例得先拉货，除非有人包下客厢。"
			return "白岭那班车要拆开接。客厢优先，除非天变了，或者谁把运费垫上了。"
		"east":
			match _s.family:
				Family.HOME:
					if _s.shelter: return "小满把行军床给换乘站了。她说坐了一路车，到家反而想站着，犟得跟她妈一样。"
					return "小满回来了！她带的红箱子底下，全是我年轻时录的磁带。你说她留这玩意儿干啥。"
				Family.STRANDED:
					if _s.letter: return "信托车长捎走了。也不知道小满看见新门牌没有。"
					return "车上没她。她打小晕车，这一来一回，又得吐一宿。"
				Family.LETTER: return "小满回信说先在白岭打个短工，等下趟有座位就回来。你看她这字，和我一模一样。"
				Family.SETTLED: return "她签了白岭的长工，我把小屋租出去了。两座城隔得不远，来去怎么这么难呢。"
			if _s.shelter: return "楼里搬了一半人下去。我怕小满从白岭回来扑个空，守着门呢。"
			return "我闺女小满坐白岭的客厢回来。她还记着老门牌，其实咱家早换楼了。"
		"farm":
			match _s.crop:
				Crop.BACKUP: return "种子已经入库了。上头的藤得看天，哪怕收不成，也还有个念想。"
				Crop.LOST: return "这架子空了。以后种新种吧，老番茄那股酸劲，我只在梦里尝得到喽。"
				Crop.CELLAR: return "藤都蔫了。地下还存着一包，等下一茬棚子热透了，咱再试。"
				Crop.RIPE: return "你瞧，红签那盘是老品种。每收一茬，我都把最好的籽留下来。"
			if _s.frost >= 20: return "你摸摸这叶子，脆了。最后这包老种还在手上。"
			return "这是我奶奶从老城带出来的番茄，最后几株了。棚里热水少，最怕连着冻。"
		"core":
			if _s.priority: return "这班热水多分给了%s。等交接班，我们再把两边调匀。" % ("东街" if _s.priority < 0 else "温室")
			if power < 0.55: return "燃料跟不上风。东街和温室共用一条干线，这会儿谁多分一口，另一头就得少一口。"
			return "热水两头平分。街坊可以出钱包下一班的富余热水，东街和温室，只能挑一头。"
		"below":
			if _s.shelter > _beds(): return "东街下来了 %d 个人，这儿只有 %d 张床。地砖凉，我往底下垫了旧时刻表。" % [_s.shelter, _beds()]
			if _s.shelter: return "东街下来了 %d 个人。算上这里的 %d 张床，大伙儿都有地儿睡了。" % [_s.shelter, _beds()]
			if _s.shop == Shop.PLATFORM: return "缝纫机在站台头上响，赶着上班的人也愿意停下来看两眼。"
			return "以前是等车，现在是等暖气回来。一冷，东街楼里的人就扛着铺盖来这儿。"
	return "他搓搓手，赶路去了。"


func _offers(id: String) -> Array[String]:
	var keys: Array[String] = []
	match id:
		"noodle":
			if _s.bowls < 6: keys.append("bowl")
			keys.append("wash")
		"repair":
			if not _s.tow: keys.append("tow")
			keys.append("spare")
		"rail":
			if train_here() or _s.tow or _s.order:
				keys.append("haul")
			else:
				keys.assign(["people", "fuel"])
		"east":
			if _s.family in [Family.WAITING, Family.STRANDED] and not _s.letter: keys.append("note")
			else: keys.append("photo")
			if _s.seal_until <= _s.t: keys.append("seal")
		"farm":
			if _s.crop == Crop.VINE: keys.append("seed")
			if _s.curtain_until <= _s.t: keys.append("glass")
			if keys.size() < 2: keys.append("pick")
		"core":
			if _s.priority: keys.append("both")
			else: keys.assign(["home", "plants"])
		"below":
			if _s.cots < 6: keys.append("cot")
			else: keys.append("nap")
			keys.append("sort")
	return keys


func dialogue(id: String) -> Dictionary:
	var choices: Array[String] = []
	for key: String in _offers(id):
		choices.append(OFFERS[key][0])
	return {"text": _talk(id), "choices": choices}


func act(id: String, index: int) -> String:
	var actions := _offers(id)
	if index < 0 or index >= actions.size():
		return "你让开了半步。"
	var key := actions[index]
	var cost: Array = OFFERS[key]
	if _s.tickets < int(cost[1]): return "你摸了摸衣袋，工票不够。"
	if _s.parts < int(cost[2]): return "包里没剩下能用的备件。"
	_s.tickets -= int(cost[1])
	_s.parts -= int(cost[2])
	match key:
		"bowl":
			_s.bowls += 2
			return "陈姨把两只蓝边碗倒扣在窗台上。"
		"wash", "haul", "pick":
			advance(float({"wash": 12, "haul": 18, "pick": 15}[key]))
			_s.tickets += 2 if key == "haul" else 1
			return "扛完最后一包，你领了两张工票。" if key == "haul" else "忙完这阵，你收下一张沾着水的工票。"
		"tow":
			_s.tow = 1
			return "阿鲁拍了拍引擎盖，打电话让西站来人试车。"
		"spare":
			_s.parts += 1
			return "一个裹着油纸的旧轴承落进了你的口袋。"
		"people", "fuel":
			_s.order = Cargo.PEOPLE if key == "people" else Cargo.FUEL
			return "秦班长把客厢写在第一行。" if key == "people" else "运单上多了个红戳，燃料车优先。"
		"note":
			_s.letter = 1
			return "姜师傅口述了两遍新门牌。信里最后四个字是“家里等你”。"
		"seal":
			_s.seal_until = _s.t + 155
			return "气窗严实了。姜师傅说，这点胶条能顶一阵。"
		"photo":
			return "“照这张相那年，咱家窗外还是条河。小满说，爸，水怎么会流呢？”"
		"seed":
			_s.crop = Crop.BACKUP
			return "林禾把种子装进铁皮盒，写下奶奶的名字。"
		"glass":
			_s.curtain_until = _s.t + 140
			return "厚帘放了下来。旧滚轴还能撑一两班。"
		"home", "plants", "both":
			_s.priority = {"home": -1, "plants": 1, "both": 0}[key]
			_s.heat_due = _s.t + 100
			if not _s.priority: return "老邱重新调匀了热水。工票已经入账。"
			return "水管响了一阵。热水多分给了%s。" % ("东街" if key == "home" else "温室")
		"cot":
			_s.cots += 2
			return "两张床沿着墙支了起来。陶姐往上铺了厚毯。"
		"sort":
			advance(24.0)
			_s.parts += 1
			return "拆了几排座椅，才找出一只完好的备件。"
		"nap":
			advance(45.0)
			return "醒来时，手里的茶已经凉了。"
	return ""
