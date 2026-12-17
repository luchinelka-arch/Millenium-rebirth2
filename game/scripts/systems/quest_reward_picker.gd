extends "res://scripts/core/game_module_base.gd"

## V85: выдача наград за поручения с выбором.
## Карта из награды — три карты нужной редкости на выбор и кнопка «Отказаться».
## Реликвия — три реликвии на выбор и «Отказаться». Зелье — три зелья на выбор и «Отказаться».
## Шаги идут цепочкой: монеты и HP начисляются сразу, затем по очереди открываются окна выбора.
## Пока идёт выбор, поручение уже закрыто — двойного получения нет даже при повторном клике.

const Kit = preload("res://scripts/ui/runi_gothic_kit.gd")
const LAYER := 270

## Запустить выдачу награды. instant — монеты, HP, таланты (уже начислены вызывающим кодом);
## steps — массив шагов вида {"kind": "card", "rarity": "rare"} / {"kind": "relic"} / {"kind": "potion"}.
func run(title: String, steps: Array, on_done: Callable) -> void:
	if steps.is_empty():
		if on_done.is_valid():
			on_done.call()
		return
	var step: Dictionary = steps[0]
	var rest: Array = steps.slice(1)
	# Следующий шаг всегда вызывается отложенно: окно прошлого шага успевает закрыться,
	# а сбой одного шага не обрывает всю цепочку и не оставляет игру с замершим экраном.
	var next_cb := func() -> void: call_deferred("run", title, rest, on_done)
	match str(step.get("kind", "")):
		"card":
			_show_card_pick(title, str(step.get("rarity", "rare")), next_cb)
		"relic":
			_show_relic_pick(title, next_cb)
		"potion":
			_show_potion_pick(title, next_cb)
		"companion":
			_show_companion_offer(str(step.get("npc", "")), next_cb)
		_:
			next_cb.call()

## Шаги выбора из словаря награды поручения.
func steps_from_reward(r: Dictionary) -> Array:
	var steps: Array = []
	if r.has("card_random"):
		steps.append({"kind": "card", "rarity": str(r["card_random"])})
	if r.has("relic_random"):
		steps.append({"kind": "relic"})
	if r.has("potion_random"):
		steps.append({"kind": "potion"})
	return steps

# ---------- общее окно ----------

func _open_overlay(modal_name: String) -> Control:
	var previous_modal: Control = _game.settings_panel
	var overlay := ColorRect.new()
	overlay.name = modal_name
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = LAYER
	overlay.z_as_relative = false
	_game.add_child(overlay)
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.78)
	_game.settings_panel = overlay
	# Боевой интерфейс (рука, зелья, панели) лежит выше обычных окон и перехватывал клики по
	# наградам: прячем его, пока открыто окно, и возвращаем после закрытия.
	_game._sync_modal_battle_overlay()
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay:
			var ok: bool = previous_modal != null and is_instance_valid(previous_modal) and not previous_modal.is_queued_for_deletion()
			_game.settings_panel = previous_modal if ok else null
		_game.call_deferred("_sync_modal_battle_overlay"))
	return overlay

func _close(overlay: Control, then: Callable) -> void:
	if overlay == null or not is_instance_valid(overlay) or overlay.has_meta("pick_closed"):
		return
	overlay.set_meta("pick_closed", true)
	if _game.settings_panel == overlay:
		_game.settings_panel = null
	overlay.queue_free()
	if then.is_valid():
		then.call_deferred()

func _header(overlay: Control, title: String, sub: String) -> void:
	var w: float = 1200.0
	var x: float = (float(_game.VW) - w) * 0.5
	Kit.ribbon(overlay, title, float(_game.VW) * 0.5, 70.0, 520.0, Kit.GOLD_LIGHT, 22)
	overlay.add_child(Kit.label(sub, Vector2(x, 128), Vector2(w, 30), 18, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))

func _decline_button(overlay: Control, then: Callable, y: float) -> Button:
	var b := Button.new()
	b.name = "QuestRewardDeclineButton"
	b.text = "ОТКАЗАТЬСЯ"
	b.size = Vector2(280, 54)
	b.position = Vector2((float(_game.VW) - 280.0) * 0.5, y)
	b.add_theme_font_size_override("font_size", 18)
	_game._style_clean_gothic_button(b, Color("8d86a6"))
	b.pressed.connect(func() -> void: _close(overlay, then))
	overlay.add_child(b)
	overlay.set_meta("escape_closable", true)
	overlay.set_meta("escape_action", Callable(self, "_close").bind(overlay, then))
	return b

# ---------- карты ----------

func _card_pool(rarity: String) -> Array:
	var pool: Array = []
	for k in _game.CARDS:
		var info: Dictionary = _game.CARDS[k]
		if bool(info.get("curse", false)):
			continue
		if str(info.get("rarity", "common")) != rarity:
			continue
		if not _game._card_allowed_for_selected_heritage(str(k)):
			continue
		pool.append(str(k))
	if pool.is_empty():
		for k2 in _game.CARDS:
			if not bool(_game.CARDS[k2].get("curse", false)) and _game._card_allowed_for_selected_heritage(str(k2)):
				pool.append(str(k2))
	pool.shuffle()
	return pool.slice(0, mini(3, pool.size()))

func _show_card_pick(title: String, rarity: String, then: Callable) -> void:
	var picks: Array = _card_pool(rarity)
	if picks.is_empty():
		then.call()
		return
	var overlay := _open_overlay("QuestCardRewardModal")
	var rname: String = str(_game.RARITY_NAMES.get(rarity, rarity)).to_lower()
	_header(overlay, "НАГРАДА: КАРТА", "«%s» — выбери одну карту (%s) или откажись." % [title, rname])
	var cw: float = 220.0
	var ch: float = 308.0
	var gap: float = 46.0
	var total: float = float(picks.size()) * cw + float(picks.size() - 1) * gap
	var x0: float = (float(_game.VW) - total) * 0.5
	for i in picks.size():
		var cname: String = str(picks[i])
		_game._architecture_modules["heritage"].mark_card_seen(cname)
		var btn: Button = _game.make_card_frame(_game.card_info(cname), cname, false, Vector2(cw, ch))
		btn.name = "QuestRewardCard%d" % i
		btn.position = Vector2(x0 + float(i) * (cw + gap), 230)
		btn.pressed.connect(func() -> void:
			if overlay.has_meta("pick_closed"):
				return
			_game.deck.append(cname)
			if not cname in _game.meta["cards_seen"]:
				_game.meta["cards_seen"].append(cname)
			_game.play_sfx(_game.sfx_chest)
			_game.save_run_file()
			_close(overlay, then))
		overlay.add_child(btn)
		_game._pack_reveal(btn, 0.15 + 0.14 * float(i))
	_decline_button(overlay, then, 230.0 + ch + 90.0)

# ---------- реликвии ----------

func _show_relic_pick(title: String, then: Callable) -> void:
	var pool: Array = _game._architecture_modules["relic_fx"].reward_relic_pool()
	pool.shuffle()
	var offered: int = mini(3, pool.size())
	if offered == 0:
		then.call()
		return
	var overlay := _open_overlay("QuestRelicRewardModal")
	_header(overlay, "НАГРАДА: РЕЛИКВИЯ", "«%s» — выбери одну реликвию или откажись." % title)
	var cw: float = 280.0
	var ch: float = 360.0
	var gap: float = 52.0
	var total: float = float(offered) * cw + float(offered - 1) * gap
	var x0: float = (float(_game.VW) - total) * 0.5
	for i in offered:
		var rname: String = str(pool[i])
		var rdef: Dictionary = _game.RELICS[rname]
		var rarity: String = str(rdef.get("rarity", "common"))
		var accent: Color = _game.RARITY_COLORS.get(rarity, Color("b45adf"))
		var tex: Texture2D = _game._fit_ui_icon_texture(_game._relic_art_texture(rname, rarity), Vector2i(128, 128))
		var desc: String = "%s\n\nРедкость: %s" % [str(rdef.get("desc", "")), str(_game.RARITY_NAMES.get(rarity, rarity))]
		var btn: Button = _game._make_visual_choice_button(overlay, Vector2(x0 + float(i) * (cw + gap), 220), Vector2(cw, ch), rname, desc, tex, accent, false, rarity)
		btn.name = "QuestRewardRelic%d" % i
		btn.pressed.connect(func() -> void:
			if overlay.has_meta("pick_closed"):
				return
			overlay.set_meta("pick_closed", true)
			if _game.settings_panel == overlay:
				_game.settings_panel = null
			overlay.queue_free()
			# Окно «Новая реликвия» само добавляет её в забег; после него — следующий шаг.
			_game._show_relic_acquired(rname, then, then))
	_decline_button(overlay, then, 220.0 + ch + 70.0)

# ---------- зелья ----------

func _show_potion_pick(title: String, then: Callable) -> void:
	var pk: Array = _game._architecture_modules["relic_fx"].reward_potion_pool().duplicate()
	pk.shuffle()
	var offered: int = mini(3, pk.size())
	if offered == 0:
		then.call()
		return
	var overlay := _open_overlay("QuestPotionRewardModal")
	_header(overlay, "НАГРАДА: ЗЕЛЬЕ", "«%s» — выбери одно зелье или откажись." % title)
	var cw: float = 260.0
	var ch: float = 330.0
	var gap: float = 48.0
	var total: float = float(offered) * cw + float(offered - 1) * gap
	var x0: float = (float(_game.VW) - total) * 0.5
	for i in offered:
		var pname: String = str(pk[i])
		var pdef: Dictionary = _game.POTION_DEFS.get(pname, {})
		var tex: Texture2D = _game._architecture_modules["rooms"]._potion_texture(pname)
		var btn: Button = _game._make_visual_choice_button(overlay, Vector2(x0 + float(i) * (cw + gap), 230), Vector2(cw, ch), pname, str(pdef.get("desc", "")), tex, Color("58b6a1"), false, "rare")
		btn.name = "QuestRewardPotion%d" % i
		btn.pressed.connect(func() -> void:
			if overlay.has_meta("pick_closed"):
				return
			if _game.potions.size() < _game.MAX_POTIONS:
				_game.potions.append(pname)
				_game.save_run_file()
				_close(overlay, then)
			else:
				# Сумка полна: игрок решает, какое зелье заменить, или оставляет всё как есть.
				# Окно выбора пока прячем, чтобы диалог замены не оказался под ним.
				overlay.visible = false
				var on_replace := func(slot: int) -> void:
					if slot >= 0 and slot < _game.potions.size():
						_game.potions[slot] = pname
					_game.save_run_file()
					_close(overlay, then)
				var on_keep := func() -> void:
					if is_instance_valid(overlay):
						overlay.visible = true
				_game.show_potion_replace_dialog(pname, on_replace, on_keep))
	_decline_button(overlay, then, 230.0 + ch + 70.0)

# ---------- спутник ----------

## Итог поручения-вербовки: спутник рассказывает о себе и предлагает идти вместе.
## «Принять» — спутник в отряде и его личная история (cq_*) во вкладке «Квесты».
## «Отказаться» — спутник уходит; его поручение может снова появиться на доске в следующем забеге.
func _show_companion_offer(npc: String, then: Callable) -> void:
	if npc == "" or not _game.NPC_DEFS.has(npc) or npc in _game.companions:
		then.call()
		return
	var def: Dictionary = _game.NPC_DEFS[npc]
	var overlay := _open_overlay("QuestCompanionOfferModal")
	_header(overlay, "%s ХОЧЕТ ПРИСОЕДИНИТЬСЯ" % npc.to_upper(), "%s — %s" % [npc, str(def.get("title", "Спутник"))])
	var w: float = 980.0
	var x: float = (float(_game.VW) - w) * 0.5
	var win: Panel = Kit.make_window(overlay, Vector2(x, 190), Vector2(w, 540), "violet")
	# Портрет — тот же, что у спутника в бою.
	var portrait_tex: Texture2D = _game._load_pixel_png(str(_game.COMPANION_SPRITES.get(npc, "")))
	if portrait_tex != null:
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.texture = portrait_tex
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		win.add_child(pic)
		pic.position = Vector2(40, 60)
		pic.size = Vector2(260, 300)
	var tx: float = 330.0 if portrait_tex != null else 50.0
	var tw: float = w - tx - 50.0
	var lines: Array = def.get("dialogs", [])
	var greet: String = str(lines[0]) if not lines.is_empty() else "%s: Ты справился. Я пойду с тобой." % npc
	win.add_child(Kit.label(greet, Vector2(tx, 56), Vector2(tw, 110), 18, Kit.PARCH_TEXT, HORIZONTAL_ALIGNMENT_LEFT, true))
	var arc: Dictionary = _game.COMPANION_ARCS.get(npc, {})
	if not arc.is_empty():
		win.add_child(Kit.label(str(arc.get("why", "")), Vector2(tx, 170), Vector2(tw, 60), 15, Kit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, true))
	win.add_child(Kit.label("Умение: " + str(def.get("desc", "")), Vector2(tx, 240), Vector2(tw, 70), 16, Color("7fe0b0"), HORIZONTAL_ALIGNMENT_LEFT, true))
	var cq: Dictionary = _game.NPC_QUESTS.get(npc, {})
	if not cq.is_empty():
		win.add_child(Kit.label("Личная история: «%s» — %s" % [str(cq.get("name", "")), str(cq.get("desc", ""))], Vector2(tx, 320), Vector2(tw, 60), 15, Kit.GOLD_LIGHT, HORIZONTAL_ALIGNMENT_LEFT, true))
	var full: bool = _game.companions.size() >= 5
	var accept := Button.new()
	accept.name = "QuestCompanionAccept"
	accept.text = "ПРИНЯТЬ В ОТРЯД" if not full else "ОТРЯД ПОЛОН"
	accept.disabled = full
	accept.size = Vector2(320, 58)
	accept.position = Vector2(w * 0.5 - 340.0, 440)
	accept.add_theme_font_size_override("font_size", 18)
	_game._style_clean_gothic_button(accept, Color("5ec27a"))
	accept.pressed.connect(func() -> void:
		if overlay.has_meta("pick_closed"):
			return
		_recruit(npc)
		_close(overlay, then))
	win.add_child(accept)
	var refuse := Button.new()
	refuse.name = "QuestCompanionRefuse"
	refuse.text = "ОТКАЗАТЬСЯ"
	refuse.size = Vector2(320, 58)
	refuse.position = Vector2(w * 0.5 + 20.0, 440)
	refuse.add_theme_font_size_override("font_size", 18)
	_game._style_clean_gothic_button(refuse, Color("8d86a6"))
	refuse.pressed.connect(func() -> void:
		_game._show_dialogue("%s кивает и уходит своей дорогой." % npc, 2.6, Color(0.8, 0.8, 1.0))
		_close(overlay, then))
	win.add_child(refuse)
	overlay.set_meta("escape_closable", true)
	overlay.set_meta("escape_action", Callable(self, "_close").bind(overlay, then))
	_game._animate_modal_entrance(win)

func _recruit(npc: String) -> void:
	if npc in _game.companions or _game.companions.size() >= 5:
		return
	_game.companions.append(npc)
	_game.quest_counters["companion_count"] = _game.companions.size()
	if not npc in _game.meta["companions_seen"]:
		_game.meta["companions_seen"].append(npc)
	_game.unlock_achievement("friend")
	_game.unlock_achievement("companion_1")
	if _game.companions.size() >= 3:
		_game.unlock_achievement("companion_3")
	if _game.companions.size() >= 5:
		_game.unlock_achievement("companion_5")
	var qid: String = "cq_" + npc
	if not bool(_game.companion_quests_done.get(npc, false)) and _game.NPC_QUESTS.has(npc):
		_game.active_quests[qid] = {"progress": 0, "done": false}
	_game.check_quests()
	_game.refresh_companions_visual()
	_game.play_sfx(_game.sfx_chest)
	_game._show_dialogue("%s теперь в отряде!" % npc, 3.0, Color(0.6, 1.0, 0.7))
	_game.save_meta()
	_game.save_run_file()
