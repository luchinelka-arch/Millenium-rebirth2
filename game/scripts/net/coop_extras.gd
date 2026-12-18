extends Node
## Дополнения кооператива (2 игрока):
##  - панель и фигура напарника вместо спутников: портрет расы, здоровье, блок, энергия, «ходит / ждёт / пал»;
##  - кооп-карты и кооп-реликвии: их эффекты на напарника уходят ему отдельным сообщением;
##  - «Узы наследия»: бонус обоим игрокам, если их расы из одного наследия;
##  - подарок золота напарнику у костра.
## Узел создаётся автозагрузкой NetSession под именем «CoopExtras»: путь должен совпадать у обоих игроков.

## Кооп-реликвии (названия совпадают с каталогом RELICS).
const R_THREAD := "Нить двоих"          # карты с блоком дают напарнику +2 блока
const R_GOBLET := "Кубок братства"      # в начале боя +1 силы вам и напарнику
const R_BANNER := "Знамя союза"         # каждый ход +3 блока вам и напарнику
const R_FLASK := "Походная фляга"       # после боя лечит вас и напарника на 4
const R_BELL := "Колокол павших"        # костёр: воскрешение дешевле; пока напарник пал — +1 энергии
const R_RINGS := "Кольца союза"         # карта, помогающая напарнику, даёт вам добор 1
const R_SHIELD := "Щит побратимов"      # +10 макс. HP (каталог) и +2 блока, пока напарник жив

const ALLY_KEYS := ["block", "heal", "energy", "draw", "strength", "thorns"]
const GIFT_GOLD := 50

## Узы наследия: бонус обоим игрокам, если расы из одного наследия.
const BOND := {
	"Кровь людей": {"title": "Узы людей", "desc": "+1 сила, +3 блока каждый ход", "strength": 1, "turn_block": 3},
	"Наследие эльфов": {"title": "Дозор леса", "desc": "+10% к криту, +1 регенерации", "crit": 0.10, "regen": 1},
	"Наследие ночи": {"title": "Ночная стая", "desc": "+2 вампиризма, +1 сила", "lifesteal": 2, "strength": 1},
	"Наследие орды": {"title": "Зов орды", "desc": "+2 силы, +1 к урону карт", "strength": 2, "flat_dmg": 1},
	"Наследие гор": {"title": "Горная стена", "desc": "+2 каменной брони, +2 шипов", "stone": 2, "thorns": 2},
	"Наследие драконов": {"title": "Драконья кровь", "desc": "Атаки поджигают (+1), +1 к урону", "burn": 1, "flat_dmg": 1},
	"Наследие монстров": {"title": "Глубинная стая", "desc": "Атаки отравляют (+1), +2 шипов", "poison": 1, "thorns": 2},
	"Наследие золота": {"title": "Общий кошель", "desc": "+10 Я-коинов за бой, +3 блока каждый ход", "gold": 10, "turn_block": 3},
	"Наследие случая": {"title": "Счастливая пара", "desc": "+10% к криту, +1 карта в первый ход", "crit": 0.10, "first_draw": 1},
}

var _layer: CanvasLayer = null
var _panel: Panel = null
var _portrait: TextureRect = null
var _lbl_name: Label = null
var _lbl_race: Label = null
var _lbl_state: Label = null
var _lbl_hp: Label = null
var _lbl_info: Label = null
var _lbl_bond: Label = null
var _emblem: TextureRect = null
var _hp_fill: Control = null
var _figure: Node2D = null
var _shown_race := ""
var _stats := {"seen": false, "hp": 0, "max_hp": 0, "block": 0, "ended": false, "energy": 0, "max_energy": 0}
var _queue: Array = []   # эффекты напарника, которые ждут моего хода
var _turn_no := 0
var _poll := 0.0


# ------------------------------------------------------------------ служебное

func _g() -> Variant:
	return NetSession._main()


func _cb() -> Node:
	return NetSession.battle()


func coop_on() -> bool:
	return NetSession.coop_active()


func _has(relic: String) -> bool:
	var g: Variant = _g()
	return g != null and relic in g.relics


func partner_race() -> String:
	var me: int = NetSession.my_id()
	for id in NetSession.players:
		if int(id) != me:
			return str(NetSession.players[id].get("race", ""))
	return ""


func partner_name() -> String:
	var me: int = NetSession.my_id()
	for id in NetSession.players:
		if int(id) != me:
			return str(NetSession.players[id].get("name", "Напарник"))
	return "Напарник"


## Облик напарника (Руни или Эйры; приходит по сети вместе с расой).
func partner_skin() -> String:
	var me: int = NetSession.my_id()
	for id in NetSession.players:
		if int(id) != me:
			var sk: String = str(NetSession.players[id].get("skin", "default"))
			# Страховка: облик должен соответствовать выбранному герою.
			if NetSession.hero_of(int(id)) == "eira" and not sk.begins_with("eira_"):
				return "eira_default"
			if NetSession.hero_of(int(id)) != "eira" and sk.begins_with("eira_"):
				return "default"
			return sk
	return "default"


## Имя героя напарника для подписей.
func partner_hero_name() -> String:
	return "Эйра" if NetSession.partner_hero() == "eira" else "Руни"


## Кадры Руни в облике напарника (null — если ассеты недоступны).
func _partner_frames() -> SpriteFrames:
	var g: Variant = _g()
	if g == null:
		return null
	var skin: String = partner_skin()
	var skins_mod: Variant = g._architecture_modules.get("runi_skins")
	# Для Эйры всегда берём её собственные кадры (облик eira_default тоже лежит в assets/hero/eira).
	if skins_mod != null and skin != "default":
		var fr: SpriteFrames = skins_mod.sprite_frames_for(skin)
		if fr != null:
			return fr
	var art: Variant = g._architecture_modules.get("art")
	if art != null:
		return art._build_runi_v68_sprite_frames()
	return null


func my_race() -> String:
	var g: Variant = _g()
	var r := ""
	if g != null:
		r = str(g.player_race)
	if r == "":
		var me: Dictionary = NetSession.players.get(NetSession.my_id(), {})
		r = str(me.get("race", ""))
	return r


## Наследие, общее у обеих рас (пусто, если разные или расы ещё не выбраны).
func bond_heritage() -> String:
	var g: Variant = _g()
	if g == null or not coop_on():
		return ""
	var a: String = my_race()
	var b: String = partner_race()
	if a == "" or b == "":
		return ""
	var ha: String = str(g._race_heritage(a))
	var hb: String = str(g._race_heritage(b))
	return ha if ha == hb and BOND.has(ha) else ""


func _say(text: String, color: Color = Color("9fe0ff")) -> void:
	var g: Variant = _g()
	if g == null or g.player_visual == null or not is_instance_valid(g.player_visual):
		return
	g.float_text(g.player_visual.position + Vector2(-60.0, -230.0), text, color)


func _my_turn() -> bool:
	var cb: Node = _cb()
	return cb != null and bool(cb._in_battle) and bool(cb._ready_for_snapshots) and not bool(cb._ended_local)


# ------------------------------------------------------------------ сброс

func on_reset() -> void:
	_queue.clear()
	_turn_no = 0
	_stats = {"seen": false, "hp": 0, "max_hp": 0, "block": 0, "ended": false, "energy": 0, "max_energy": 0}
	_shown_race = ""
	_clear_figure()
	_refresh_panel()


func on_battle_end() -> void:
	_queue.clear()
	_turn_no = 0


# ------------------------------------------------------------------ эффекты на напарника

## Рассылаем напарнику, что делает наш герой (удар, урон, защита), чтобы он показал это на своей фигуре.
func broadcast_action(anim: String) -> void:
	if coop_on() and anim in ["attack", "hurt", "guard", "cast"]:
		rpc("_rpc_partner_action", anim)


@rpc("any_peer", "call_remote", "unreliable")
func _rpc_partner_action(anim: String) -> void:
	if not coop_on() or not (anim in ["attack", "hurt", "guard", "cast"]):
		return
	if _figure == null or not is_instance_valid(_figure):
		return
	var spr: AnimatedSprite2D = _figure.get_node_or_null("Body") as AnimatedSprite2D
	if spr == null or spr.sprite_frames == null:
		return
	var want: String = "attack" if anim == "cast" else anim
	if not spr.sprite_frames.has_animation(want):
		return
	spr.play(want)
	# Короткий выпад вперёд: у атаки фигура напарника делает шаг к врагам.
	if want == "attack":
		var tw: Tween = _figure.create_tween()
		var x0: float = _figure.position.x
		tw.tween_property(_figure, "position:x", x0 + 34.0, 0.10)
		tw.tween_property(_figure, "position:x", x0, 0.13)
	if not spr.animation_finished.is_connected(_on_partner_anim_done):
		spr.animation_finished.connect(_on_partner_anim_done)


func _on_partner_anim_done() -> void:
	if _figure == null or not is_instance_valid(_figure):
		return
	var spr: AnimatedSprite2D = _figure.get_node_or_null("Body") as AnimatedSprite2D
	if spr != null and spr.animation in ["attack", "hurt"]:
		var has_block: bool = int(_stats.get("block", 0)) > 0 and spr.sprite_frames.has_animation("guard")
		spr.play("guard" if has_block else "idle")


func _send(kind: String, n: int) -> void:
	if n > 0 and coop_on():
		rpc("_rpc_ally", kind, n)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_ally(kind: String, n: int) -> void:
	if n <= 0 or n > 50 or not coop_on() or not (kind in ALLY_KEYS):
		return
	var g: Variant = _g()
	var cb: Node = _cb()
	if g == null or cb == null or bool(cb._fallen_local):
		return  # павшему герою помощь не нужна: он ждёт воскрешения
	if kind == "heal" or _my_turn():
		_apply(kind, n)
	else:
		_queue.append([kind, n])


func _apply(kind: String, n: int) -> void:
	var g: Variant = _g()
	if g == null:
		return
	var txt := ""
	match kind:
		"block":
			g.player_block += n
			txt = "Напарник: +%d блок" % n
		"heal":
			g.player_hp = mini(int(g.player_hp) + n, int(g.player_max_hp))
			txt = "Напарник: +%d HP" % n
		"energy":
			g.energy += n
			txt = "Напарник: +%d энергии" % n
		"draw":
			g.draw_cards(n)
			txt = "Напарник: +%d карт" % n
		"strength":
			g.battle_strength += n
			txt = "Напарник: +%d силы" % n
		"thorns":
			g.player_thorns += n
			txt = "Напарник: +%d шипов" % n
	_say(txt)
	if kind == "draw":
		g.refresh_hand()
	g.update_ui()


## Карта сыграна (вызывается из play_card перед снятием замка «занят»).
var _soul_cards := 0
var _soul_cured := false
func on_card_played(info: Dictionary, _card: String) -> void:
	if not coop_on():
		return
	var g: Variant = _g()
	if g == null:
		return
	var helped := false
	for k in ALLY_KEYS:
		var n: int = int(info.get("ally_" + k, 0))
		if n > 0:
			_send(k, n)
			helped = true
	if int(info.get("block", 0)) > 0 and _has(R_THREAD):
		_send("block", 2)
	if helped:
		var hall: Variant = g._architecture_modules["hall"]
		_soul_cards += 1
		if _soul_cards == 1 and hall.owned("soul_4"): _send("block", 2)
		if _soul_cards == 2 and hall.owned("soul_5"): _send("heal", 1)
		if _soul_cards == 3 and hall.owned("soul_6"): _send("draw", 1)
		if _soul_cards == 1 and hall.owned("soul_1"): _send("block",3)
		if _soul_cards == 2 and hall.owned("soul_2"): _send("energy",1)
		if not _soul_cured and hall.owned("soul_3"):
			_soul_cured = true
			_send("heal",3)
			_apply("heal",3)
		_say("Помощь напарнику", Color("ffd88a"))
		if _has(R_RINGS):
			g.draw_cards(1)
			g.refresh_hand()


# ------------------------------------------------------------------ бой: начало, ход, победа

## Начало боя (из combat_system): узы наследия и реликвии, действующие на весь бой.
func on_battle_start() -> void:
	if not coop_on():
		return
	var g: Variant = _g()
	if g == null:
		return
	_turn_no = 0
	_soul_cards = 0
	_soul_cured = false
	var h: String = bond_heritage()
	if h != "":
		var b: Dictionary = BOND[h]
		g.battle_strength += int(b.get("strength", 0))
		g.player_crit_chance += float(b.get("crit", 0.0))
		g.player_regen += int(b.get("regen", 0))
		g.player_lifesteal += int(b.get("lifesteal", 0))
		g.player_thorns += int(b.get("thorns", 0))
		g.stone_armor += int(b.get("stone", 0))
		g.player_attack_poison += int(b.get("poison", 0))
		g.player_attack_burn += int(b.get("burn", 0))
		g.player_flat_dmg += int(b.get("flat_dmg", 0))
		if int(b.get("gold", 0)) > 0:
			g.gold = int(g.gold) + int(b["gold"])
		NetSession.toast("Узы наследия — «%s»: %s" % [str(b["title"]), str(b["desc"])], 5.0)
	if _has(R_GOBLET):
		g.battle_strength += 1
		_send("strength", 1)


## Начало хода (из CoopBattle.on_turn_started).
func on_turn_start() -> void:
	if not coop_on():
		return
	var g: Variant = _g()
	var cb: Node = _cb()
	if g == null or cb == null:
		return
	_turn_no += 1
	_soul_cards = 0
	for item in _queue:
		_apply(str(item[0]), int(item[1]))
	_queue.clear()
	var h: String = bond_heritage()
	if h != "":
		var b: Dictionary = BOND[h]
		if int(b.get("turn_block", 0)) > 0:
			g.player_block += int(b["turn_block"])
		if _turn_no == 1 and int(b.get("first_draw", 0)) > 0:
			g.draw_cards(int(b["first_draw"]))
			g.refresh_hand()
	var partner_down: bool = bool(cb._partner_fallen)
	if _has(R_BANNER):
		g.player_block += 3
		_send("block", 3)
	if _has(R_SHIELD) and not partner_down:
		g.player_block += 2
	if _has(R_BELL) and partner_down:
		g.energy += 1
		_say("Колокол павших: +1 энергии", Color("ffd88a"))
	g.update_ui()


## Бой выигран (из CoopBattle.on_victory): фляга лечит обоих.
func on_battle_won() -> void:
	on_battle_end()
	var g: Variant = _g()
	var cb: Node = _cb()
	if g == null or cb == null or not coop_on():
		return
	if _has(R_FLASK) and not bool(cb._fallen_local):
		g.player_hp = mini(int(g.player_hp) + 4, int(g.player_max_hp))
		_send("heal", 4)
		g.update_ui()
	_coop_battle_achievements(g)


## Достижения кооператива за бой: первая победа, 10 побед, босс, 25 этаж.
func _coop_battle_achievements(g: Variant) -> void:
	g.unlock_achievement("coop_first")
	g.meta["coop_wins"] = int(g.meta.get("coop_wins", 0)) + 1
	if int(g.meta["coop_wins"]) >= 10:
		g.unlock_achievement("coop_duelists")
	if g.floor_in_biome() == g.FLOORS_PER_BIOME and not bool(g.event_battle_active):
		g.unlock_achievement("coop_boss")
	if int(g.floor_num) >= 25:
		g.unlock_achievement("coop_tower")
	g.save_meta()


## Немного подтолкнуть выдачу: в коопе награда нередко содержит кооп-карту.
func bias_pool(pool: Array) -> Array:
	var g: Variant = _g()
	if g == null or not coop_on() or randf() > 0.30:
		return pool
	var only: Array = pool.filter(func(k): return g.CARDS.has(k) and bool(g.CARDS[k].get("coop", false)))
	return only if not only.is_empty() else pool


# ------------------------------------------------------------------ золото у костра

func gift_gold() -> bool:
	var g: Variant = _g()
	if g == null or not coop_on() or int(g.gold) < GIFT_GOLD:
		return false
	g.gold = int(g.gold) - GIFT_GOLD
	rpc("_rpc_gold", GIFT_GOLD)
	g.update_ui()
	NetSession.toast("Ты передал напарнику %d Я-коинов." % GIFT_GOLD, 3.0)
	return true


@rpc("any_peer", "call_remote", "reliable")
func _rpc_gold(n: int) -> void:
	if n != GIFT_GOLD or not coop_on():
		return
	var g: Variant = _g()
	if g == null:
		return
	g.gold = int(g.gold) + n
	g.update_ui()
	NetSession.toast("Напарник передал тебе %d Я-коинов." % n, 4.0)


# ------------------------------------------------------------------ панель напарника

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 95
	add_child(_layer)
	_panel = Panel.new()
	_panel.position = Vector2(26.0, 376.0)
	_panel.size = Vector2(330.0, 132.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.045, 0.10, 0.90)
	style.border_color = Color(0.66, 0.52, 0.85, 0.85)
	style.set_border_width_all(2)
	style.border_width_left = 5
	style.set_corner_radius_all(10)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	style.shadow_size = 8
	_panel.add_theme_stylebox_override("panel", style)
	_panel.visible = false
	_layer.add_child(_panel)
	# латунная филигрань по краю — как у панели первого героя
	var frame_tex: Texture2D = load("res://assets/ui/v60/panels/frame_light.png") as Texture2D
	if frame_tex != null:
		var border := NinePatchRect.new()
		border.name = "RunicFiligree"
		border.texture = frame_tex
		border.draw_center = false
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			border.set_patch_margin(side, 14)
		border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(border)
		border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		border.modulate = Color("e6c99b", 0.7)

	_portrait = TextureRect.new()
	_portrait.position = Vector2(10.0, 10.0)
	_portrait.size = Vector2(56.0, 56.0)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_portrait)

	_lbl_name = _make_label(Vector2(74.0, 4.0), 22, Color("ffe5ab"))
	var letters: Font = load("res://assets/fonts/CormorantSC-Bold.ttf") as Font
	if letters != null:
		_lbl_name.add_theme_font_override("font", letters)
	_lbl_race = _make_label(Vector2(74.0, 30.0), 14, Color("e0d4ed"))
	_lbl_state = _make_label(Vector2(214.0, 8.0), 15, Color("b8f0c8"))
	_lbl_state.size = Vector2(108.0, 22.0)
	_lbl_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var bar_bg := ColorRect.new()
	bar_bg.position = Vector2(74.0, 56.0)
	bar_bg.size = Vector2(244.0, 20.0)
	bar_bg.color = Color("171321", 0.98)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(bar_bg)
	var grad := Gradient.new()
	grad.set_color(0, Color("7a2638"))
	grad.set_color(1, Color("d6586a"))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.width = 256
	grad_tex.height = 20
	grad_tex.fill_from = Vector2(0.0, 0.0)
	grad_tex.fill_to = Vector2(1.0, 0.0)
	var fill_tex := TextureRect.new()
	fill_tex.texture = grad_tex
	fill_tex.position = Vector2(74.0, 56.0)
	fill_tex.size = Vector2(244.0, 20.0)
	fill_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fill_tex.stretch_mode = TextureRect.STRETCH_SCALE
	fill_tex.clip_contents = true
	fill_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(fill_tex)
	_hp_fill = fill_tex
	_lbl_hp = _make_label(Vector2(74.0, 57.0), 14, Color("fff0df"))
	_lbl_hp.size = Vector2(244.0, 20.0)
	_lbl_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_lbl_info = _make_label(Vector2(10.0, 80.0), 15, Color("9fd4ff"))
	_emblem = TextureRect.new()
	_emblem.position = Vector2(10.0, 102.0)
	_emblem.size = Vector2(24.0, 24.0)
	_emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem.visible = false
	var rings: Texture2D = load("res://assets/relics/relics/coop_rings.png") as Texture2D
	if rings != null:
		_emblem.texture = rings
	_panel.add_child(_emblem)
	_lbl_bond = _make_label(Vector2(38.0, 104.0), 13, Color("ffd88a"))
	_lbl_bond.size = Vector2(284.0, 22.0)


func _make_label(pos: Vector2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("050711"))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(l)
	return l


func _process(delta: float) -> void:
	_poll += delta
	if _poll < 0.2:
		return
	_poll = 0.0
	var cb: Node = _cb()
	var visible_now: bool = coop_on() and cb != null and bool(cb._in_battle)
	if visible_now and is_instance_valid(_panel):
		var g: Variant = _g()
		if is_instance_valid(g) and is_instance_valid(g.player_visual):
			var origin: Vector2 = g.get_global_transform_with_canvas() * Vector2(g.VW * 0.24, g.base_player_pos.y)
			var local_anchor: Vector2 = _panel.get_canvas_transform().affine_inverse() * origin
			var scale_ui := clampf((local_anchor.x - 144.0) / 330.0, 0.62, 1.0)
			_panel.scale = Vector2.ONE * scale_ui
			_panel.position = Vector2(12.0, maxf(85.0, local_anchor.y - 225.0 - 132.0 * scale_ui))
			if 12.0 + 330.0 * scale_ui > local_anchor.x - 126.0:
				_panel.position.y = maxf(56.0, local_anchor.y - 346.0 - 132.0 * scale_ui)
	if _panel != null and _panel.visible != visible_now:
		_panel.visible = visible_now
		if visible_now:
			_refresh_panel()


func update_partner(hp: int, max_hp: int, block: int, ended: bool, energy: int, max_energy: int) -> void:
	_stats = {"seen": true, "hp": hp, "max_hp": max_hp, "block": block, "ended": ended, "energy": energy, "max_energy": max_energy}
	_refresh_panel()


func _refresh_panel() -> void:
	if _panel == null:
		return
	var g: Variant = _g()
	var race: String = partner_race()
	_lbl_name.text = partner_name()
	_lbl_race.text = race if race != "" else "выбирает расу…"
	var shown_key: String = race + "|" + partner_skin()
	if shown_key != _shown_race:
		_shown_race = shown_key
		_portrait.texture = null
		if g != null and race != "":
			var skins_mod: Variant = g._architecture_modules.get("runi_skins")
			var ptex: Texture2D = null
			if skins_mod != null:
				ptex = skins_mod.preview_texture(partner_skin())
			if ptex == null:
				ptex = g._race_art_texture(race)
			if ptex != null:
				_portrait.texture = ptex
	var seen: bool = bool(_stats["seen"])
	var hp: int = int(_stats["hp"])
	var max_hp: int = maxi(1, int(_stats["max_hp"]))
	var fallen: bool = seen and hp <= 0
	if fallen:
		_lbl_state.text = "ПАЛ"
		_lbl_state.add_theme_color_override("font_color", Color("ff7a7a"))
	elif bool(_stats["ended"]):
		_lbl_state.text = "ХОД ЗАКОНЧЕН"
		_lbl_state.add_theme_color_override("font_color", Color("9fd4ff"))
	else:
		_lbl_state.text = "ХОДИТ" if seen else "…"
		_lbl_state.add_theme_color_override("font_color", Color("b8f0c8"))
	_hp_fill.size.x = 244.0 * clampf(float(hp) / float(max_hp), 0.0, 1.0)
	_lbl_hp.text = ("%d / %d" % [hp, max_hp]) if seen else "—"
	if seen and not fallen:
		_lbl_info.text = "БЛОК %d     ЭНЕРГИЯ %d / %d" % [int(_stats["block"]), int(_stats["energy"]), int(_stats["max_energy"])]
	elif fallen:
		_lbl_info.text = "Воскресите у костра"
	else:
		_lbl_info.text = ""
	var h: String = bond_heritage()
	_emblem.visible = h != "" and _emblem.texture != null
	_lbl_bond.text = ("Узы: %s" % str(BOND[h]["title"])) if h != "" else ""
	_lbl_bond.tooltip_text = str(BOND[h]["desc"]) if h != "" else ""
	if _figure != null and is_instance_valid(_figure):
		var guard := _figure.get_node_or_null("EmberShield") as Sprite2D
		if guard != null: guard.visible = int(_stats.get("block",0)) > 0 and not fallen
		_figure.modulate = Color(0.55, 0.55, 0.7, 0.55) if fallen else Color.WHITE


# ------------------------------------------------------------------ фигура напарника в бою

func _clear_figure() -> void:
	if _figure != null and is_instance_valid(_figure):
		_figure.queue_free()
	_figure = null


## Вместо спутников рядом с героем стоит напарник: тоже Руни, в своём облике.
func refresh_figure() -> void:
	_clear_figure()
	if not coop_on():
		return
	var g: Variant = _g()
	if g == null or g.player_visual == null or not is_instance_valid(g.player_visual):
		return
	if partner_race() == "":
		return
	var frames: SpriteFrames = _partner_frames()
	var root := Node2D.new()
	root.name = "CoopPartnerFigure"
	root.position = Vector2(-190.0, 0.0)
	var shadow := Polygon2D.new()
	shadow.polygon = g.circle(40, 20)
	shadow.scale = Vector2(1.5, 0.28)
	shadow.position = Vector2(0.0, 4.0)
	shadow.color = Color(0.0, 0.0, 0.0, 0.42)
	root.add_child(shadow)
	if frames != null:
		var spr := AnimatedSprite2D.new()
		spr.name = "Body"
		spr.sprite_frames = frames
		spr.animation = "idle"
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var k: float = 0.74
		spr.scale = Vector2(k, k)
		spr.position = Vector2(0.0, -(313.0 - 160.0) * k)
		root.add_child(spr)
		spr.play("idle")
		RuniFx.attach(spr, partner_skin())
	else:
		# запасной вариант: портрет расы, если кадры Руни не нашлись
		var tex: Texture2D = g._race_art_texture(partner_race())
		if tex == null:
			root.queue_free()
			return
		var sp2 := Sprite2D.new()
		sp2.name = "Body"
		sp2.texture = tex
		sp2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var k2: float = 190.0 / maxf(1.0, float(tex.get_height()))
		sp2.scale = Vector2(k2, k2)
		sp2.position = Vector2(0.0, -95.0)
		root.add_child(sp2)
	var tag := Label.new()
	tag.text = partner_name()
	tag.position = Vector2(-70.0, -222.0)
	tag.size = Vector2(140.0, 24.0)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color("fff1c7"))
	tag.add_theme_color_override("font_outline_color", Color("050711"))
	tag.add_theme_constant_override("outline_size", 4)
	root.add_child(tag)
	var buckler := Sprite2D.new()
	buckler.name = "EmberShield"
	buckler.texture = preload("res://assets/ember/buckler.png")
	buckler.position = Vector2(53,-82)
	buckler.scale = Vector2(0.5,0.5)
	buckler.visible = int(_stats.get("block",0)) > 0
	root.add_child(buckler)
	g.player_visual.add_child(root)
	g.player_visual.move_child(root, 0)
	_figure = root
	_refresh_panel()
