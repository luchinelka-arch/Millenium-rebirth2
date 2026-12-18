extends "res://scripts/core/game_module_base.gd"

const RuniKit = preload("res://scripts/ui/runi_gothic_kit.gd")
const CAMP_LETTERS = preload("res://assets/fonts/CormorantSC-Bold.ttf")

## Extracted rooms responsibilities.
## Method bodies are migrated from the original GameRoot without gameplay/content changes.

func _roll_shop() -> void:
	_game.shop_cards = []
	_game.shop_items = []
	var card_pool: Array = []
	for k in _game.CARDS:
		if _game.CARDS[k].get("curse", false): continue
		if not _game._card_allowed_for_selected_heritage(str(k)): continue
		var r = str(_game.CARDS[k].get("rarity", "common"))
		if r == "common" or r == "rare" or r == "epic": card_pool.append(k)
	card_pool.shuffle()
	for i in 3:
		if i < card_pool.size(): _game.shop_cards.append(card_pool[i])
	var cursed_pool: Array = []
	var eq_pool: Array = []
	for item_key in _game.EQUIP_DEFS.keys():
		if bool(_game.EQUIP_DEFS[item_key].get("cursed", false)):
			cursed_pool.append(str(item_key))
		else:
			eq_pool.append(str(item_key))
	eq_pool.shuffle()
	for i in 4:
		if i < eq_pool.size(): _game.shop_items.append(eq_pool[i])
	# V81: всё проклятое (снаряжение, карты, реликвии, зелья) продаётся только
	# в Тёмном Магазинчике. Проклятия игрок получает в событиях и от карт сделок.
	_game.shop_potions = []
	var potion_pool: Array = _game._architecture_modules["relic_fx"].reward_potion_pool()
	potion_pool.shuffle()
	for i in 3:
		if i < potion_pool.size(): _game.shop_potions.append(str(potion_pool[i]))
	_game.dark_shop_stock = {}
	var board_shop = _game._architecture_modules.get("quest_board")
	if board_shop != null: board_shop.roll_offers()
func _refill_shop_card_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _game.shop_cards.size(): return
	var pool: Array = []
	for card_name in _game.CARDS.keys():
		if bool(_game.CARDS[card_name].get("curse", false)) or str(_game.CARDS[card_name].get("rarity", "common")) == "legendary": continue
		if not _game._card_allowed_for_selected_heritage(str(card_name)): continue
		if not _game.shop_cards.has(card_name) and not str(card_name).ends_with("+"): pool.append(str(card_name))
	_game.shop_cards[slot_index] = str(pool[randi() % pool.size()]) if not pool.is_empty() else ""

func _refill_shop_item_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= _game.shop_items.size(): return
	var pool: Array = []
	for item_name in _game.EQUIP_DEFS.keys():
		if bool(_game.EQUIP_DEFS[item_name].get("cursed", false)): continue
		if not _game.shop_items.has(item_name): pool.append(str(item_name))
	_game.shop_items[slot_index] = str(pool[randi() % pool.size()]) if not pool.is_empty() else ""

const COMPARE_STAT_NAMES := {
	"attack":"Урон", "block":"Блок", "max_hp":"Макс. HP", "strength":"Сила", "draw":"Добор карт",
	"energy":"Энергия", "crit":"Шанс крита", "crit_damage":"Урон крита", "regen":"Регенерация",
	"burn":"Горение", "pierce":"Пробитие", "lifesteal":"Вампиризм", "dodge":"Уклонение",
	"freeze":"Заморозка", "execute":"Казнь", "gold_kill":"Золото за убийство", "gold_win":"Золото за победу"
}

func _compare_stat_text(stat: String, value: float) -> String:
	if stat in ["crit", "dodge", "freeze", "crit_damage"]:
		return "%d%%" % int(round(value * 100.0))
	return str(int(round(value)))

# Строки сравнения: что надето сейчас и что изменится, если взять новый предмет.
func equipment_compare_rows(new_name: String) -> Array:
	var rows: Array = []
	if not _game.EQUIP_DEFS.has(new_name): return rows
	var slot = str(_game.EQUIP_DEFS[new_name].get("slot", ""))
	var cur_name = str(_game.equipment.get(slot, ""))
	var cur_stats: Dictionary = _game.EQUIP_PASSIVES.get(cur_name, {}) if cur_name != "" else {}
	var new_stats: Dictionary = _game.EQUIP_PASSIVES.get(new_name, {})
	var keys: Array = []
	for k in new_stats.keys(): keys.append(k)
	for k in cur_stats.keys():
		if not keys.has(k): keys.append(k)
	for k in keys:
		var a: float = float(cur_stats.get(k, 0.0))
		var b: float = float(new_stats.get(k, 0.0))
		var diff: float = b - a
		var label = str(COMPARE_STAT_NAMES.get(k, k))
		var sign_txt = "+" if diff > 0.0 else ""
		var delta_txt = "без изменений" if is_zero_approx(diff) else sign_txt + _compare_stat_text(str(k), diff)
		rows.append({"label": label, "old": _compare_stat_text(str(k), a), "new": _compare_stat_text(str(k), b), "diff": diff, "delta": delta_txt})
	return rows

func equipment_compare_text(new_name: String, with_names := true) -> String:
	if not _game.EQUIP_DEFS.has(new_name): return ""
	var slot = str(_game.EQUIP_DEFS[new_name].get("slot", ""))
	var cur_name = str(_game.equipment.get(slot, ""))
	var lines: Array[String] = []
	if with_names:
		lines.append("СЕЙЧАС: %s" % (cur_name if cur_name != "" else "слот свободен"))
	for row in equipment_compare_rows(new_name):
		lines.append("%s: %s → %s (%s)" % [row["label"], row["old"], row["new"], row["delta"]])
	return "\n".join(lines)

func equipment_compare_color(diff: float) -> Color:
	if diff > 0.0: return Color("7fe39a")
	if diff < 0.0: return Color("f07a86")
	return Color("b8c5dc")

# Готовая панель сравнения: цветные строки «показатель: было → станет».
func build_compare_box(new_name: String, width: float, font_size: int = 11) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.name = "EquipmentCompareBox"
	box.custom_minimum_size = Vector2(width, 0)
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var slot = str(_game.EQUIP_DEFS.get(new_name, {}).get("slot", ""))
	var cur_name = str(_game.equipment.get(slot, ""))
	var head := Label.new()
	head.text = ("НАДЕТО: %s" % cur_name) if cur_name != "" else "СЛОТ СВОБОДЕН"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(width, 0)
	head.add_theme_font_size_override("font_size", font_size)
	head.add_theme_color_override("font_color", Color("c4d2e8"))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	for row in equipment_compare_rows(new_name):
		var line := Label.new()
		line.text = "%s %s→%s" % [row["label"], row["old"], row["new"]]
		if not is_zero_approx(float(row["diff"])):
			line.text += "  (%s)" % row["delta"]
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size = Vector2(width, 0)
		line.add_theme_font_size_override("font_size", font_size)
		line.add_theme_color_override("font_color", equipment_compare_color(float(row["diff"])))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(line)
	return box

func _shop_need_more_gold() -> void:
	_game._play_external_audio(_game.AUDIO_NEED_MORE_GOLD_PATH, 1.0)
	_game._show_dialogue("Не хватает Я-коинов!", 2.6, Color("f2ce7e"))

func _set_shop_dialogue_reply(reply: Label, answer: String) -> void:
	if reply != null and is_instance_valid(reply): reply.text = answer

func _bind_room_escape_action(overlay: Control, register_modal: bool = false) -> void:
	if overlay == null or not is_instance_valid(overlay):
		return
	if register_modal:
		_game.settings_panel = overlay
		overlay.tree_exiting.connect(func() -> void:
			if _game.settings_panel == overlay:
				_game.settings_panel = null)
	overlay.set_meta("escape_action", Callable(_game, "_finish_encounter_to_map").bind(overlay))

func _escape_curse_removal(overlay: Control, return_to_shop: bool) -> void:
	if return_to_shop:
		if overlay != null and is_instance_valid(overlay):
			if _game.settings_panel == overlay: _game.settings_panel = null
			overlay.queue_free()
		_game.show_shop_room(true)
	else:
		_game._finish_encounter_to_map(overlay)

func _escape_shop_card_chooser(overlay: Control) -> void:
	if overlay != null and is_instance_valid(overlay):
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
	_game.show_shop_room(true)

func _show_shopkeeper_dialogue(shop_overlay: Control) -> void:
	if shop_overlay == null or not is_instance_valid(shop_overlay): return
	var previous = shop_overlay.get_node_or_null("MerchantDialogue")
	if previous != null: previous.queue_free()
	var talk_control = shop_overlay.get_node_or_null("MerchantTalkButton")
	if talk_control is Control: talk_control.visible = false
	# Keep the shop modal registered while the merchant dialogue is on top.
	var previous_modal: Control = _game.settings_panel if _game.settings_panel != null and is_instance_valid(_game.settings_panel) else shop_overlay
	var dialogue = Panel.new()
	dialogue.name = "MerchantDialogue"
	dialogue.set_meta("escape_closable", true)
	dialogue.z_index = 250
	dialogue.z_as_relative = false
	_game.settings_panel = dialogue
	dialogue.tree_exiting.connect(func() -> void:
		if talk_control is Control and is_instance_valid(talk_control): talk_control.visible = true
		if _game.settings_panel == dialogue:
			_game.settings_panel = previous_modal if previous_modal != null and is_instance_valid(previous_modal) and not previous_modal.is_queued_for_deletion() else null)
	dialogue.position = Vector2(46.0, _game.VH - 510.0)
	dialogue.size = Vector2(540.0, 270.0)
	_game._style_fantasy_panel(dialogue, Color(0.018, 0.022, 0.045, 0.97), Color("8f77b5"), 12)
	shop_overlay.add_child(dialogue)
	var heading = Label.new()
	heading.text = "РАЗГОВОР У ПРИЛАВКА"
	heading.position = Vector2(12, 8)
	heading.size = Vector2(516, 28)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 16)
	heading.add_theme_color_override("font_color", Color("d9c8ef"))
	dialogue.add_child(heading)
	var reply = Label.new()
	reply.position = Vector2(18, 44)
	reply.size = Vector2(504, 132)
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reply.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	reply.add_theme_font_size_override("font_size", 13)
	reply.add_theme_color_override("font_color", Color("f1e8dc"))
	dialogue.add_child(reply)
	var jokes: Array = [
		{"ask":"Есть скидка за спасение мира?", "answer":"Руни: «Я вообще-то спасаю этот замок».\nСтранник: «Замечательно. Тогда после спасения пришлёшь чек. Я вычту его из следующей жизни» ."},
		{"ask":"Почему зелье шепчет?", "answer":"Странник: «Оно просит, чтобы его выпили».\nРуни: «А если откажусь?»\nСтранник: «Тогда начнёт рассказывать, сколько ты на него потратил» ."},
		{"ask":"Товар проверен?", "answer":"Странник: «Лично».\nРуни: «И как?»\nСтранник: «Я жив. Товар — не весь» ."},
		{"ask":"Можно вернуть покупку?", "answer":"Странник: «Конечно. Вернись с товаром, чеком и тем же количеством органов».\nРуни: «А если проклятие уже сработало?»\nСтранник: «Тогда это не возврат, а гарантийный случай с некромантом» ."},
		{"ask":"Почему так дорого?", "answer":"Странник: «Редкость, ручная работа, древняя магия».\nРуни: «Это обычный камень».\nСтранник: «Обычный камень не лежал бы в такой дорогой пыли» ."},
		{"ask":"Есть что-нибудь полезное?", "answer":"Странник: «Есть зеркало. Помогает увидеть главную причину твоих бед».\nРуни: «Врагов?»\nСтранник: «Твои решения. Зеркало, кстати, не продаётся. Оно уже достаточно страдает» ."},
		{"ask":"Ты не боишься монстров?", "answer":"Странник: «Монстры предсказуемы. Они хотят меня съесть».\nРуни: «А чего боишься?»\nСтранник: «Покупателя, который просит сдачу с проклятой монеты» ."},
		{"ask":"Есть карта выхода?", "answer":"Странник: «Есть. На ней нарисована дверь».\nРуни: «И где дверь?»\nСтранник: «На обратной стороне. За неё отдельная плата» ."},
		{"ask":"Ты торгуешь с боссами?", "answer":"Странник: «Разумеется. У них отличный вкус и ужасная платёжная дисциплина».\nРуни: «И как выбиваешь долги?»\nСтранник: «Жду, пока герой придёт и всё испортит» ."},
		{"ask":"Это проклятый предмет?", "answer":"Странник: «Нет. Это предмет с очень сильным мнением о владельце».\nРуни: «Он меня ненавидит».\nСтранник: «Значит, вы уже нашли общий язык» ."},
		{"ask":"Что входит в цену?", "answer":"Странник: «Сам предмет, упаковка и маленькая надежда».\nРуни: «А гарантия?»\nСтранник: «Надежда и есть гарантия. Мелкий шрифт — на надгробии» ."},
		{"ask":"У тебя есть зелье бессмертия?", "answer":"Странник: «Было. Купил один герой».\nРуни: «И где он?»\nСтранник: «Не знаю. Но чек до сих пор не оплатил — видимо, бессмертен» ."},
		{"ask":"Сделай цену ниже", "answer":"Странник: «Могу опустить цену».\nРуни: «Правда?»\nСтранник: «Конечно. На полку ниже. Там товар ещё дороже» ."},
		{"ask":"Ты вообще на чьей стороне?", "answer":"Странник: «На стороне покупателя».\nРуни: «Тогда помоги мне».\nСтранник: «Я и помогаю. Покупатель — тот, кто платит» ."},
		{"ask":"Что будет, если я умру?", "answer":"Странник: «Твой долг перейдёт наследникам».\nРуни: «У меня нет наследников».\nСтранник: «Тогда придётся воскреснуть. Бухгалтерия у нас строгая» ."},
		{"ask":"А это точно легендарная вещь?", "answer":"Странник: «Легендарная».\nРуни: «Почему она скрипит?»\nСтранник: «От осознания собственной цены» ."},
		{"ask":"Ты когда-нибудь ошибался?", "answer":"Странник: «Однажды продал герою честность».\nРуни: «И что случилось?»\nСтранник: «Он вернулся и потребовал возврат. С тех пор честность не держу на складе» ."},
		{"ask":"Дай бесплатно хоть что-нибудь", "answer":"Странник: «Совет: не доверяй торговцам».\nРуни: «Ты сейчас серьёзно?»\nСтранник: «За серьёзность доплата. Совет был бесплатный» ."}
	]

	if _game.shop_joke_for_visit.is_empty():
		var joke_bag: Array = jokes.duplicate(true)
		joke_bag.shuffle()
		_game.shop_joke_for_visit = (joke_bag[0] as Dictionary).duplicate(true) if not joke_bag.is_empty() else {"ask":"Тихая лавка", "answer":"Странник молчит. Даже он устал от Замка."}
	reply.text = "СТРАННИК · " + str(_game.shop_joke_for_visit.get("ask", "")) + "\n\n" + str(_game.shop_joke_for_visit.get("answer", ""))
	var close = Button.new()
	close.text = "ЗАКРЫТЬ"
	close.position = Vector2(150, 188)
	close.size = Vector2(220, 42)
	close.add_theme_font_size_override("font_size", 12)
	_game._style_clean_gothic_button(close, Color("a18a69"))
	close.pressed.connect(func() -> void:
		dialogue.queue_free())
	dialogue.add_child(close)

func show_shop_room(is_reroll := false) -> void:
	_game.busy = true
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true
	_game.switch_music("calm")
	# Перерисовка после покупки тихая: без звука входа, анимации и со старой прокруткой.
	var kept_scroll := 0
	if is_reroll:
		var old_shop = _game.get_node_or_null("ShopModal")
		if old_shop != null:
			for old_child in old_shop.get_children():
				if old_child is ScrollContainer:
					kept_scroll = (old_child as ScrollContainer).scroll_vertical
					break
	else:
		_game.play_sfx(_game.sfx_chest)
	if not is_reroll:
		# Звук входа — только при настоящем входе, а не при перерисовке после покупки.
		_game._play_shop_enter_sound()
		_game.shop_reroll_count = 0
		# Одна случайная реплика на одно посещение; обновление ассортимента её не меняет.
		_game.shop_joke_for_visit.clear()
		_game._roll_shop()
		_game.shop_heal_bought = false
		_game.shop_quest_bought = false

	var overlay = ColorRect.new()
	overlay.name = "ShopModal"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 180
	overlay.z_as_relative = false
	_game.add_child(overlay)
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay:
			_game.settings_panel = null)
	_bind_room_escape_action(overlay)
	_game._add_scene_backdrop(overlay, _game.SHOP_BACKGROUND_ART, 0.68)
	var amb_shop = _game._architecture_modules.get("ambient_fx")
	if amb_shop != null: amb_shop.decorate_shop(overlay)

	# The merchant is painted into the scene art. No duplicate merchant card or oversized black window.
	var shop_x = _game.VW * 0.46
	var shop_w = _game.VW - shop_x - 34.0
	var status_width = 410.0
	var status_x = _game.VW - status_width - 34.0
	var title = Label.new()
	title.text = "ЛАВКА СТРАННИКА"
	title.position = Vector2(shop_x + 8.0, 27.0)
	title.size = Vector2(maxf(330.0, status_x - shop_x - 34.0), 48.0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("f1d49a"))
	title.add_theme_color_override("font_outline_color", Color("080713"))
	title.add_theme_constant_override("outline_size", 4)
	overlay.add_child(title)
	var status_panel = Panel.new()
	status_panel.name = "ShopResourceStatus"
	status_panel.position = Vector2(status_x, 18.0)
	status_panel.size = Vector2(status_width, 66.0)
	var status_style = StyleBoxFlat.new()
	status_style.bg_color = Color("100d1d", 0.94)
	status_style.border_color = Color("9573c4", 0.94)
	status_style.set_border_width_all(2)
	status_style.set_corner_radius_all(10)
	status_style.shadow_color = Color("3b235e", 0.42)
	status_style.shadow_size = 8
	status_panel.add_theme_stylebox_override("panel", status_style)
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(status_panel)
	var shop_hp_icon = TextureRect.new()
	shop_hp_icon.name = "ShopHPIcon"
	shop_hp_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shop_hp_icon.texture = _game.CUSTOM_HP_ART
	shop_hp_icon.position = Vector2(14, 12)
	shop_hp_icon.size = Vector2(42, 42)
	shop_hp_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shop_hp_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shop_hp_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_child(shop_hp_icon)
	var shop_hp_lbl = Label.new()
	shop_hp_lbl.name = "ShopHPValue"
	shop_hp_lbl.text = "%d / %d" % [_game.player_hp, _game.player_max_hp]
	shop_hp_lbl.position = Vector2(59, 12)
	shop_hp_lbl.size = Vector2(128, 42)
	shop_hp_lbl.add_theme_font_size_override("font_size", 17)
	shop_hp_lbl.add_theme_color_override("font_color", Color("f2b2c8"))
	shop_hp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	shop_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_hp_lbl.add_theme_color_override("font_outline_color", Color("080713"))
	shop_hp_lbl.add_theme_constant_override("outline_size", 2)
	status_panel.add_child(shop_hp_lbl)
	var divider = ColorRect.new()
	divider.position = Vector2(197, 13)
	divider.size = Vector2(1, 40)
	divider.color = Color("8f77ae", 0.62)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_child(divider)
	var shop_coin_icon = TextureRect.new()
	shop_coin_icon.name = "ShopCoinIcon"
	shop_coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shop_coin_icon.texture = _game.CUSTOM_COIN_ART
	shop_coin_icon.position = Vector2(211, 12)
	shop_coin_icon.size = Vector2(42, 42)
	shop_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shop_coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shop_coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_child(shop_coin_icon)
	var gold_lbl = Label.new()
	gold_lbl.name = "ShopGoldValue"
	gold_lbl.text = "%d" % _game.gold
	gold_lbl.position = Vector2(259, 12)
	gold_lbl.size = Vector2(132, 42)
	gold_lbl.add_theme_font_size_override("font_size", 18)
	gold_lbl.add_theme_color_override("font_color", Color("f4d17e"))
	gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gold_lbl.add_theme_color_override("font_outline_color", Color("080713"))
	gold_lbl.add_theme_constant_override("outline_size", 2)
	status_panel.add_child(gold_lbl)

	var merchant_note = Label.new()
	merchant_note.text = "Хороший выбор, путник.\nНе задерживайся — впереди ещё долгий путь."
	merchant_note.position = Vector2(40.0, _game.VH - 166.0)
	merchant_note.size = Vector2(shop_x - 90.0, 78.0)
	merchant_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	merchant_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	merchant_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	merchant_note.add_theme_font_size_override("font_size", 15)
	merchant_note.add_theme_color_override("font_color", Color("e8d8c6"))
	merchant_note.add_theme_color_override("font_outline_color", Color("080713"))
	merchant_note.add_theme_constant_override("outline_size", 3)
	overlay.add_child(merchant_note)
	var talk_button = Button.new()
	talk_button.name = "MerchantTalkButton"
	talk_button.text = "ПОГОВОРИТЬ С ПРОДАВЦОМ"
	talk_button.position = Vector2(58.0, _game.VH - 226.0)
	talk_button.size = Vector2(330.0, 52.0)
	talk_button.add_theme_font_size_override("font_size", 13)
	_game._style_clean_gothic_button(talk_button, Color("ad83d7"))
	talk_button.pressed.connect(_game._show_shopkeeper_dialogue.bind(overlay))
	overlay.add_child(talk_button)

	var shop_scroll = ScrollContainer.new()
	shop_scroll.position = Vector2(shop_x + 4.0, 98.0)
	shop_scroll.size = Vector2(shop_w - 10.0, _game.VH - 286.0)
	shop_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	shop_scroll.clip_contents = true
	shop_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	overlay.add_child(shop_scroll)
	if not is_reroll:
		_game._animate_modal_entrance(shop_scroll, 0.04)
	var shop_content = Control.new()
	shop_content.name = "ShopContent"
	shop_content.custom_minimum_size = Vector2(shop_w - 22.0, 1010.0)
	shop_content.size = Vector2(shop_w - 22.0, 1010.0)
	shop_content.mouse_filter = Control.MOUSE_FILTER_PASS
	shop_scroll.add_child(shop_content)
	if kept_scroll > 0:
		_game.get_tree().create_timer(0.05).timeout.connect(func() -> void:
			if is_instance_valid(shop_scroll): shop_scroll.scroll_vertical = kept_scroll)
	var content_w = shop_w - 22.0

	var cards_lbl = Label.new()
	cards_lbl.text = "КАРТЫ"
	cards_lbl.position = Vector2(0, 2)
	cards_lbl.size = Vector2(content_w, 24)
	cards_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cards_lbl.add_theme_font_size_override("font_size", 15)
	cards_lbl.add_theme_color_override("font_color", Color("dbc7f1"))
	shop_content.add_child(cards_lbl)
	var card_w = 204.0
	var card_h = 284.0
	var card_gap = 18.0
	var card_total = _game.shop_cards.size() * card_w + maxi(0, _game.shop_cards.size() - 1) * card_gap
	var cards_start = maxf(0.0, (content_w - card_total) * 0.5)
	for i in _game.shop_cards.size():
		var cname: String = str(_game.shop_cards[i])
		if cname == "" or not _game.CARDS.has(cname):
			continue
		var price: int = _game._architecture_modules["heritage"].shop_price(40 + int(_game.CARDS[cname]["cost"]) * 15)
		var wrap = Control.new()
		wrap.position = Vector2(cards_start + i * (card_w + card_gap), 30.0)
		wrap.size = Vector2(card_w, card_h + 42.0)
		wrap.clip_contents = true
		shop_content.add_child(wrap)
		_game._architecture_modules["heritage"].mark_card_seen(cname)
		var card_btn = _game.make_card_frame(_game.card_info(cname), cname, false, Vector2(card_w, card_h))
		card_btn.name = "ShopMarketCard_%d" % i
		# A shop card needs a real surface behind transparent pixels in its frame.
		# Use a deep plum/indigo plate (not flat black), keeping the original ornate art.
		var shop_card_surface = StyleBoxFlat.new()
		shop_card_surface.bg_color = Color("19162f")
		shop_card_surface.border_color = Color("76649b", 0.62)
		shop_card_surface.set_border_width_all(1)
		shop_card_surface.set_corner_radius_all(9)
		shop_card_surface.shadow_color = Color(0.025, 0.018, 0.055, 0.72)
		shop_card_surface.shadow_size = 7
		shop_card_surface.content_margin_left = 0
		shop_card_surface.content_margin_right = 0
		shop_card_surface.content_margin_top = 0
		shop_card_surface.content_margin_bottom = 0
		var shop_card_hover = shop_card_surface.duplicate() as StyleBoxFlat
		shop_card_hover.bg_color = Color("241d3d")
		shop_card_hover.border_color = Color("aa91d7", 0.92)
		var shop_card_pressed = shop_card_surface.duplicate() as StyleBoxFlat
		shop_card_pressed.bg_color = Color("120f25")
		var shop_card_disabled = shop_card_surface.duplicate() as StyleBoxFlat
		shop_card_disabled.bg_color = Color("17142a")
		shop_card_disabled.shadow_size = 2
		card_btn.add_theme_stylebox_override("normal", shop_card_surface)
		card_btn.add_theme_stylebox_override("hover", shop_card_hover)
		card_btn.add_theme_stylebox_override("pressed", shop_card_pressed)
		card_btn.add_theme_stylebox_override("disabled", shop_card_disabled)
		card_btn.add_theme_stylebox_override("focus", shop_card_hover)
		card_btn.set_meta("shop_backing_restored", true)
		card_btn.position = Vector2.ZERO
		card_btn.pressed.connect(func() -> void:
			if _game.gold < price: _game._shop_need_more_gold()
			else: _game._show_dialogue("На карточке — описание. Покупка оформляется кнопкой с ценой под ней.", 2.4, Color("e8d6a4")))
		wrap.add_child(card_btn)
		var price_btn = Button.new()
		price_btn.text = ""
		price_btn.position = Vector2(2.0, card_h + 4.0)
		price_btn.size = Vector2(card_w - 4.0, 36.0)
		price_btn.add_theme_font_size_override("font_size", 12)
		_game._style_clean_gothic_button(price_btn, Color("55bd78"))
		var price_coin = TextureRect.new()
		price_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		price_coin.texture = _game.CUSTOM_COIN_ART
		price_coin.position = Vector2(70.0, 8.0)
		price_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		price_coin.size = Vector2(20.0, 20.0)
		price_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		price_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		price_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price_btn.add_child(price_coin)
		var price_number = Label.new()
		price_number.text = "%d" % price
		price_number.position = Vector2(94.0, 4.0)
		price_number.size = Vector2(48.0, 28.0)
		price_number.add_theme_font_size_override("font_size", 13)
		price_number.add_theme_color_override("font_color", Color("fff0c8"))
		price_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		price_btn.add_child(price_number)
		var ci = i
		price_btn.tooltip_text = "Цена: %d" % price
		price_btn.pressed.connect(func() -> void:
			if _game.gold < price:
				_game._shop_need_more_gold()
				return
			if ci < _game.shop_cards.size() and _game.shop_cards[ci] != "":
				_game.gold -= price
				_game._play_shop_purchase_sound()
				_game.deck.append(_game.shop_cards[ci])
				_game._refill_shop_card_slot(ci)
				_game.quest_counters["purchases"] = int(_game.quest_counters.get("purchases", 0)) + 1
				_game._architecture_modules["heritage"].life_add("shop_purchases", 1)
				_game.check_quests()
				overlay.queue_free()
				_game.show_shop_room(true))
		wrap.add_child(price_btn)

	var eq_lbl = Label.new()
	eq_lbl.text = "СНАРЯЖЕНИЕ"
	eq_lbl.position = Vector2(0, 376.0)
	eq_lbl.size = Vector2(content_w, 24.0)
	eq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eq_lbl.add_theme_font_size_override("font_size", 15)
	eq_lbl.add_theme_color_override("font_color", Color("dbc7f1"))
	shop_content.add_child(eq_lbl)
	var equip_h = 270.0
	var equip_gap = 14.0
	var equip_count = maxi(1, _game.shop_items.size())
	var equip_w = minf(224.0, (content_w - maxf(0.0, float(maxi(0, _game.shop_items.size() - 1)) * equip_gap) - 24.0) / float(equip_count))
	var equip_total = _game.shop_items.size() * equip_w + maxi(0, _game.shop_items.size() - 1) * equip_gap
	var equip_start = maxf(12.0, (content_w - equip_total) * 0.5)
	for i in _game.shop_items.size():
		var ename: String = str(_game.shop_items[i])
		if ename == "" or not _game.EQUIP_DEFS.has(ename):
			continue
		var base_item_price: int = _game._architecture_modules["heritage"].shop_price(60 + int(_game.EQUIP_DEFS[ename]["val"]) * 10)
		var item_is_cursed = bool(_game.EQUIP_DEFS[ename].get("cursed", false))
		var price: int = maxi(1, int(round(float(base_item_price) * 0.50))) if item_is_cursed else base_item_price
		var slot: String = str(_game.EQUIP_DEFS[ename]["slot"])
		var rarity: String = str(_game.EQUIP_DEFS[ename].get("rarity", "common"))
		var rarity_tint: Color = _game.RARITY_COLORS.get(rarity, Color("a8a8a8"))
		var cur: String = str(_game.equipment.get(slot, "—"))
		var cur_desc = "—" if cur == "—" else str(_game.EQUIP_DEFS.get(cur, {}).get("desc", "—"))
		var ebtn = Button.new()
		ebtn.name = "ShopEquipmentCard_%d" % i
		ebtn.text = ""
		ebtn.position = Vector2(equip_start + i * (equip_w + equip_gap), 405.0)
		ebtn.size = Vector2(equip_w, equip_h)
		ebtn.custom_minimum_size = Vector2(equip_w, equip_h)
		ebtn.clip_contents = true
		_game._style_clean_gothic_button(ebtn, rarity_tint)
		# Restore a fully opaque jewel-toned surface under the whole frame. The old
		# portrait-button fallback used alpha=0.10, which made the shop look see-through.
		# Deep indigo/plum is deliberately used instead of pure black.
		var gear_surface = StyleBoxFlat.new()
		gear_surface.bg_color = Color("17152d")
		gear_surface.border_color = Color(rarity_tint.r, rarity_tint.g, rarity_tint.b, 0.44)
		gear_surface.set_border_width_all(1)
		gear_surface.set_corner_radius_all(12)
		gear_surface.shadow_color = Color(0.025, 0.016, 0.06, 0.78)
		gear_surface.shadow_size = 7
		gear_surface.shadow_offset = Vector2(0, 2)
		gear_surface.content_margin_left = 0
		gear_surface.content_margin_right = 0
		gear_surface.content_margin_top = 0
		gear_surface.content_margin_bottom = 0
		var gear_hover_surface = gear_surface.duplicate() as StyleBoxFlat
		gear_hover_surface.bg_color = Color("211b3c")
		gear_hover_surface.border_color = Color(rarity_tint.r, rarity_tint.g, rarity_tint.b, 0.88)
		var gear_pressed_surface = gear_surface.duplicate() as StyleBoxFlat
		gear_pressed_surface.bg_color = Color("100e22")
		ebtn.add_theme_stylebox_override("normal", gear_surface)
		ebtn.add_theme_stylebox_override("hover", gear_hover_surface)
		ebtn.add_theme_stylebox_override("pressed", gear_pressed_surface)
		ebtn.add_theme_stylebox_override("disabled", gear_surface)
		ebtn.add_theme_stylebox_override("focus", gear_hover_surface)
		ebtn.set_meta("shop_backing_restored", true)
		# A separate inset backing fills only the safe aperture inside the metal frame.
		# It is fully opaque, slightly lighter than the outer card, and softly outlined.
		var gear_inner_backing = Panel.new()
		gear_inner_backing.name = "GearInnerBacking"
		gear_inner_backing.position = Vector2(21.0, 20.0)
		gear_inner_backing.size = Vector2(equip_w - 42.0, equip_h - 40.0)
		gear_inner_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gear_inner_backing.clip_contents = true
		var gear_inner_style = StyleBoxFlat.new()
		gear_inner_style.bg_color = Color("211b39")
		gear_inner_style.border_color = Color(rarity_tint.r, rarity_tint.g, rarity_tint.b, 0.24)
		gear_inner_style.set_border_width_all(1)
		gear_inner_style.set_corner_radius_all(8)
		gear_inner_style.shadow_color = Color(0.035, 0.02, 0.075, 0.32)
		gear_inner_style.shadow_size = 3
		gear_inner_backing.add_theme_stylebox_override("panel", gear_inner_style)
		ebtn.add_child(gear_inner_backing)
		var gear_art = TextureRect.new()
		gear_art.name = "GearArt"
		gear_art.position = Vector2((equip_w - 56.0) * 0.5, 16.0)
		gear_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gear_art.texture = _game._fit_ui_icon_texture(_game._equipment_art_texture(ename, slot), Vector2i(56, 56))
		gear_art.size = Vector2(56, 56)
		gear_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gear_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gear_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebtn.add_child(gear_art)
		if item_is_cursed:
			var curse_badge = Label.new()
			curse_badge.name = "ShopEquipmentCurseBadge"
			curse_badge.text = "ПРОКЛЯТИЕ"
			curse_badge.position = Vector2(30, 72)
			curse_badge.size = Vector2(equip_w - 60.0, 13)
			curse_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			curse_badge.add_theme_font_size_override("font_size", 9)
			curse_badge.add_theme_color_override("font_color", Color("f08bb8"))
			curse_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ebtn.add_child(curse_badge)
		var ename_lbl = Label.new()
		ename_lbl.name = "ShopEquipmentTitle"
		ename_lbl.text = ename
		ename_lbl.position = Vector2(30, 74)
		ename_lbl.size = Vector2(equip_w - 60.0, 26)
		var equip_name_font = 14 if ename.length() <= 18 else (12 if ename.length() <= 25 else 11)
		ename_lbl.add_theme_font_size_override("font_size", equip_name_font)
		ename_lbl.add_theme_color_override("font_color", Color("f0e5d4"))
		ename_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ename_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ename_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ename_lbl.clip_text = false
		ename_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebtn.add_child(ename_lbl)
		var rarity_lbl = Label.new()
		rarity_lbl.name = "ShopEquipmentRarity"
		rarity_lbl.text = str(_game.RARITY_NAMES.get(rarity, rarity)).to_upper()
		rarity_lbl.position = Vector2(30, 100)
		rarity_lbl.size = Vector2(equip_w - 60.0, 14)
		rarity_lbl.add_theme_font_size_override("font_size", 11)
		rarity_lbl.add_theme_color_override("font_color", rarity_tint)
		rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rarity_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebtn.add_child(rarity_lbl)
		# Полное сравнение помещено в отдельную прокручиваемую область:
		# длинные эффекты больше не выходят за рамку карточки.
		var compare_scroll = ScrollContainer.new()
		compare_scroll.name = "ShopEquipmentDescriptionViewport"
		compare_scroll.position = Vector2(30, 116)
		compare_scroll.size = Vector2(equip_w - 60.0, 52)
		compare_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		# Shop effects are deliberately wrapped into the card; no intrusive scrollbar on the frame.
		compare_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		compare_scroll.clip_contents = true
		compare_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ebtn.add_child(compare_scroll)
		var compare_content = VBoxContainer.new()
		compare_content.custom_minimum_size = Vector2(equip_w - 64.0, 0)
		compare_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		compare_content.add_theme_constant_override("separation", 5)
		compare_scroll.add_child(compare_content)
		var edesc_lbl = Label.new()
		edesc_lbl.name = "ShopEquipmentDescription"
		var full_shop_equipment_description = str(_game.EQUIP_DEFS[ename]["desc"])
		var shop_equipment_description = full_shop_equipment_description
		# Keep the card face concise; the complete effect remains in the tooltip.
		# The cursed purchase consequence is shown as a short second line.
		if item_is_cursed and full_shop_equipment_description.contains(". "):
			var cursed_effect_parts = full_shop_equipment_description.split(". ", false)
			shop_equipment_description = str(cursed_effect_parts[0]) + "\nПокупка: проклятие"
		else:
			shop_equipment_description = shop_equipment_description.replace(". ", ".\n")
		# Wrap by words at a fixed character width so long Russian effects never
		# stretch across the frame when the viewport or font metrics change.
		var wrapped_shop_description: Array[String] = []
		for shop_paragraph in shop_equipment_description.split("\n"):
			var shop_line = ""
			for shop_word in shop_paragraph.split(" ", false):
				var candidate_line = str(shop_word) if shop_line.is_empty() else shop_line + " " + str(shop_word)
				if not shop_line.is_empty() and candidate_line.length() > 17:
					wrapped_shop_description.append(shop_line)
					shop_line = str(shop_word)
				else:
					shop_line = candidate_line
			if not shop_line.is_empty():
				wrapped_shop_description.append(shop_line)
		shop_equipment_description = "\n".join(wrapped_shop_description)
		edesc_lbl.text = "ЭФФЕКТ\n" + shop_equipment_description
		edesc_lbl.custom_minimum_size = Vector2(equip_w - 64.0, 0)
		edesc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var description_line_count = shop_equipment_description.split("\n").size() + 1
		var equipment_desc_font = 12 if description_line_count <= 2 else (11 if description_line_count <= 3 else 10)
		edesc_lbl.add_theme_font_size_override("font_size", equipment_desc_font)
		edesc_lbl.add_theme_color_override("font_color", Color("e4dfef"))
		edesc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		edesc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		edesc_lbl.clip_text = false
		edesc_lbl.tooltip_text = "Полный эффект: " + str(_game.EQUIP_DEFS[ename]["desc"])
		edesc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		compare_content.add_child(edesc_lbl)
		var current_effect_text = cur_desc if cur != "—" else "слот свободен"
		var current_lbl = Label.new()
		current_lbl.text = ("СЕЙЧАС: %s\n%s" % [cur, current_effect_text]) if cur != "—" else "СЕЙЧАС: слот свободен"
		current_lbl.name = "ShopEquipmentCurrentItem"
		current_lbl.position = Vector2(22, 220)
		current_lbl.size = Vector2(equip_w - 44.0, 42)
		current_lbl.add_theme_font_size_override("font_size", 9)
		current_lbl.add_theme_color_override("font_color", Color("b8c5dc"))
		current_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		current_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		current_lbl.clip_text = false
		current_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		current_lbl.tooltip_text = "СРАВНЕНИЕ\nСейчас: %s\nЭффект сейчас: %s\nПосле покупки: %s\nНовый эффект: %s" % [cur if cur != "—" else "пустой слот", current_effect_text, ename, str(_game.EQUIP_DEFS[ename].get("desc", ""))]
		current_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		current_lbl.queue_free()
		# Вместо серой строки — цветное сравнение: что надето и как изменятся показатели.
		var compare_clip = Control.new()
		compare_clip.name = "ShopEquipmentCompare"
		compare_clip.position = Vector2(30, 170)
		compare_clip.size = Vector2(equip_w - 60.0, 60)
		compare_clip.clip_contents = true
		compare_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		compare_clip.add_child(build_compare_box(ename, equip_w - 60.0, 10))
		ebtn.add_child(compare_clip)
		_game._add_runi_card_frame(ebtn, rarity_tint, rarity)
		ebtn.tooltip_text = "%s\nРедкость: %s\nЭффект: %s\nСейчас надето: %s\nТекущий эффект: %s\nЦена: %d" % [ename, str(_game.RARITY_NAMES.get(rarity, rarity)), str(_game.EQUIP_DEFS[ename]["desc"]), cur if cur != "—" else "ничего", current_effect_text, price]
		ebtn.tooltip_text = "%s\nРедкость: %s\nНОВЫЙ ЭФФЕКТ: %s\nСЕЙЧАС НАДЕТО: %s\nТЕКУЩИЙ ЭФФЕКТ: %s\nЦена: %d%s" % [ename, str(_game.RARITY_NAMES.get(rarity, rarity)), str(_game.EQUIP_DEFS[ename]["desc"]), cur if cur != "—" else "пустой слот", current_effect_text, price, " (старая цена: %d; скидка 50%%)" % base_item_price if item_is_cursed else ""]
		ebtn.tooltip_text += "\n\nСРАВНЕНИЕ:\n" + equipment_compare_text(ename)
		var ei = i
		var purchase_equipment = func() -> void:
			if _game.gold < price:
				_game._shop_need_more_gold()
				return
			if ei < _game.shop_items.size() and _game.shop_items[ei] != "":
				_game.gold -= price
				_game._play_shop_purchase_sound()
				if item_is_cursed:
					var curse_pool = _game._curse_card_pool()
					var shop_curse: String = curse_pool[randi() % curse_pool.size()] if not curse_pool.is_empty() else "Проклятие"
					_game.deck.append(shop_curse)
					_game.unlock_achievement("cursed")
					_game._show_dialogue("Скидка сработала. В колоду добавлено: %s." % shop_curse, 2.4, Color("e58aa8"))
				_game.put_on(ename)
				_game._refill_shop_item_slot(ei)
				_game.quest_counters["purchases"] = int(_game.quest_counters.get("purchases", 0)) + 1
				_game._architecture_modules["heritage"].life_add("shop_purchases", 1)
				_game.check_quests()
				overlay.queue_free()
				_game.show_shop_room(true)
		ebtn.pressed.connect(purchase_equipment)
		shop_content.add_child(ebtn)
		if not is_reroll:
			_game._animate_modal_entrance(ebtn, 0.04 * float(i))

		# A separate price tag sits below the product frame, like a real shop shelf.
		# Cursed stock shows the original price struck through and the discounted total.
		var gear_price_btn = Button.new()
		gear_price_btn.name = "GearPriceButton_%d" % i
		gear_price_btn.text = ""
		gear_price_btn.position = Vector2(equip_start + i * (equip_w + equip_gap), 405.0 + equip_h + 5.0)
		gear_price_btn.size = Vector2(equip_w, 34.0)
		gear_price_btn.add_theme_font_size_override("font_size", 12)
		_game._style_clean_gothic_button(gear_price_btn, Color("d45a62") if _game.gold < price else (Color("d5a85c") if not item_is_cursed else Color("d77c9d")))
		gear_price_btn.tooltip_text = ("Не хватает Я-коинов. Цена: %d." % price) if _game.gold < price else (("Старая цена: %d Я-коинов. Скидка 50%%. Новая цена: %d Я-коинов." % [base_item_price, price]) if item_is_cursed else ("Цена: %d Я-коинов." % price))
		var gear_price_coin = TextureRect.new()
		gear_price_coin.name = "GearPriceCoin"
		gear_price_coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gear_price_coin.texture = _game.CUSTOM_COIN_ART
		gear_price_coin.position = Vector2(9, 8)
		gear_price_coin.size = Vector2(18, 18)
		gear_price_coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gear_price_coin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gear_price_coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gear_price_btn.add_child(gear_price_coin)
		if item_is_cursed:
			var old_price_lbl = Label.new()
			old_price_lbl.name = "GearOldPrice_%d" % i
			old_price_lbl.text = str(base_item_price)
			old_price_lbl.position = Vector2(31, 4)
			old_price_lbl.size = Vector2(42, 24)
			old_price_lbl.add_theme_font_size_override("font_size", 11)
			old_price_lbl.add_theme_color_override("font_color", Color("c4b8c0"))
			old_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			old_price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			old_price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gear_price_btn.add_child(old_price_lbl)
			var old_price_strike = ColorRect.new()
			old_price_strike.name = "GearOldPriceStrike_%d" % i
			old_price_strike.position = Vector2(38, 16)
			old_price_strike.size = Vector2(28, 2)
			old_price_strike.color = Color("e99aaa")
			old_price_strike.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gear_price_btn.add_child(old_price_strike)
			var price_arrow = Label.new()
			price_arrow.text = "→"
			price_arrow.position = Vector2(73, 4)
			price_arrow.size = Vector2(18, 24)
			price_arrow.add_theme_font_size_override("font_size", 12)
			price_arrow.add_theme_color_override("font_color", Color("e7c8d2"))
			price_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			price_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			price_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gear_price_btn.add_child(price_arrow)
			var sale_price_lbl = Label.new()
			sale_price_lbl.name = "GearSalePrice_%d" % i
			sale_price_lbl.text = str(price)
			sale_price_lbl.position = Vector2(91, 3)
			sale_price_lbl.size = Vector2(48, 26)
			sale_price_lbl.add_theme_font_size_override("font_size", 14)
			sale_price_lbl.add_theme_color_override("font_color", Color("fff0c1"))
			sale_price_lbl.add_theme_color_override("font_outline_color", Color("412237"))
			sale_price_lbl.add_theme_constant_override("outline_size", 2)
			sale_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sale_price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			sale_price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gear_price_btn.add_child(sale_price_lbl)
			var discount_badge = Label.new()
			discount_badge.name = "GearDiscountBadge_%d" % i
			discount_badge.text = "−50%"
			discount_badge.position = Vector2(equip_w - 61.0, 4)
			discount_badge.size = Vector2(53, 24)
			discount_badge.add_theme_font_size_override("font_size", 11)
			discount_badge.add_theme_color_override("font_color", Color("ff9fbb"))
			discount_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			discount_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			discount_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gear_price_btn.add_child(discount_badge)
		else:
			var normal_price_lbl = Label.new()
			normal_price_lbl.name = "GearPriceValue_%d" % i
			normal_price_lbl.text = str(price)
			normal_price_lbl.position = Vector2(31, 3)
			normal_price_lbl.size = Vector2(equip_w - 42.0, 26)
			normal_price_lbl.add_theme_font_size_override("font_size", 13)
			normal_price_lbl.add_theme_color_override("font_color", Color("fff0c8"))
			normal_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			normal_price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			normal_price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gear_price_btn.add_child(normal_price_lbl)
		gear_price_btn.pressed.connect(purchase_equipment)
		shop_content.add_child(gear_price_btn)

	_build_shop_potion_shelf(overlay, shop_content, content_w)
	_build_dark_shop_door(overlay)

	var action_y = _game.VH - 160.0
	var action_w = 156.0
	var action_gap = 6.0
	var action_total = action_w * 5.0 + action_gap * 4.0
	var action_x = shop_x + (shop_w - action_total) * 0.5
	var action_back = Panel.new()
	action_back.position = Vector2(action_x - 12.0, action_y - 10.0)
	action_back.size = Vector2(action_total + 24.0, 76.0)
	var action_back_style = StyleBoxFlat.new()
	action_back_style.bg_color = Color(0.012, 0.012, 0.030, 0.86)
	action_back_style.border_color = Color("766092", 0.76)
	action_back_style.set_border_width_all(1)
	action_back_style.set_corner_radius_all(9)
	action_back.add_theme_stylebox_override("panel", action_back_style)
	overlay.add_child(action_back)

	# V82: квесты больше не продаются. Вместо кнопки покупки — доска объявлений
	# с бесплатными поручениями (scripts/systems/quest_board_service.gd).
	var quest_btn = Button.new()
	quest_btn.name = "ShopQuestBoardButton"
	var board_offers: int = int(_game._architecture_modules["quest_board"].offer_count())
	# Надпись в две строки внутри кнопки (раньше длинное имя вылезало на соседние тексты);
	# число свитков — отдельный значок в углу.
	quest_btn.text = "ДОСКА\nОБЪЯВЛЕНИЙ"
	quest_btn.clip_text = true
	quest_btn.tooltip_text = "Бесплатные поручения: возьми свиток — квест появится в журнале (Q)."
	quest_btn.position = Vector2(action_x, action_y)
	quest_btn.size = Vector2(action_w, 56)
	quest_btn.add_theme_font_size_override("font_size", 13)
	quest_btn.add_theme_constant_override("line_spacing", -2)
	_game._style_clean_gothic_button(quest_btn, Color("c79a52"))
	quest_btn.pressed.connect(func() -> void:
		_game._architecture_modules["quest_board"].show_board(func() -> void:
			if is_instance_valid(overlay): overlay.queue_free()
			_game.show_shop_room(true)))
	if board_offers > 0:
		var offer_badge := Panel.new()
		offer_badge.name = "BoardOffersBadge"
		offer_badge.size = Vector2(24, 24)
		offer_badge.position = Vector2(action_w - 16.0, -9.0)
		offer_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		offer_badge.z_index = 5
		var obs := StyleBoxFlat.new()
		obs.bg_color = Color("c79a52")
		obs.border_color = Color("3a2610")
		obs.set_border_width_all(2)
		obs.set_corner_radius_all(12)
		offer_badge.add_theme_stylebox_override("panel", obs)
		var ob_lbl := Label.new()
		ob_lbl.text = str(board_offers)
		ob_lbl.size = Vector2(24, 24)
		ob_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ob_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ob_lbl.add_theme_font_size_override("font_size", 14)
		ob_lbl.add_theme_color_override("font_color", Color("1a1008"))
		ob_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		offer_badge.add_child(ob_lbl)
		quest_btn.add_child(offer_badge)
	overlay.add_child(quest_btn)

	var heal_btn = Button.new()
	# V79: лечение оформлено как соседние «КВЕСТ · 50» и «УДАЛИТЬ · 50» — та же надпись без отдельной плашки.
	heal_btn.name = "ShopHealButton"
	heal_btn.text = "ЛЕЧЕНИЕ КУПЛЕНО" if _game.shop_heal_bought else "ЛЕЧЕНИЕ · 35"
	heal_btn.position = Vector2(action_x + action_w + action_gap, action_y)
	heal_btn.size = Vector2(action_w, 56)
	heal_btn.add_theme_font_size_override("font_size", 15)
	_game._style_clean_gothic_button(heal_btn, Color("8271a8"))
	heal_btn.tooltip_text = "Лечение куплено" if _game.shop_heal_bought else ("Здоровье полное" if _game.player_hp >= _game.player_max_hp else "Восстановить 20 HP за 35 Я-коинов")
	heal_btn.disabled = _game.shop_heal_bought or _game.player_hp >= _game.player_max_hp
	heal_btn.pressed.connect(func() -> void:
		if _game.gold < 35:
			_game._shop_need_more_gold()
			return
		if not _game.shop_heal_bought and _game.player_hp < _game.player_max_hp:
			_game.gold -= 35
			_game._play_shop_purchase_sound()
			_game.player_hp = mini(_game.player_hp + 20, _game.player_max_hp)
			_game.shop_heal_bought = true
			overlay.queue_free()
			_game.show_shop_room(true))
	overlay.add_child(heal_btn)

	var remove_btn = Button.new()
	remove_btn.text = "УДАЛИТЬ · 50"
	remove_btn.position = Vector2(action_x + 2.0 * (action_w + action_gap), action_y)
	remove_btn.size = Vector2(action_w, 56)
	remove_btn.add_theme_font_size_override("font_size", 15)
	_game._style_clean_gothic_button(remove_btn, Color("bd6878"))
	var has_non_curse_card = false
	for shop_deck_card in _game.deck:
		if not bool(_game.card_info(str(shop_deck_card)).get("curse", false)):
			has_non_curse_card = true
			break
	remove_btn.disabled = not has_non_curse_card
	remove_btn.tooltip_text = "Проклятия можно удалить только у костра" if not has_non_curse_card else "Удаляет обычную карту; проклятия здесь не удаляются"
	remove_btn.pressed.connect(func() -> void:
		if _game.gold < 50:
			_game._shop_need_more_gold()
			return
		if has_non_curse_card:
			_game.gold -= 50
			_game._play_shop_purchase_sound()
			overlay.queue_free()
			_game.show_card_chooser("Выберите карту для удаления", false, func(cname: String) -> void:
				_game._deck_remove_one(cname)
				_game.save_run_file()
				_game.show_shop_room(true))
			if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
				_game.settings_panel.set_meta("escape_action", Callable(self, "_escape_shop_card_chooser").bind(_game.settings_panel)))
	overlay.add_child(remove_btn)

	var reroll_btn = Button.new()
	var reroll_cost = 20 + _game.shop_reroll_count * 20
	reroll_btn.text = "ОБНОВИТЬ · %d" % reroll_cost
	reroll_btn.position = Vector2(action_x + 3.0 * (action_w + action_gap), action_y)
	reroll_btn.size = Vector2(action_w, 56)
	reroll_btn.add_theme_font_size_override("font_size", 15)
	_game._style_clean_gothic_button(reroll_btn, Color("8271a8"))
	reroll_btn.disabled = false
	reroll_btn.pressed.connect(func() -> void:
		if _game.gold < reroll_cost:
			_game._shop_need_more_gold()
			return
		if _game.gold >= reroll_cost:
			_game.gold -= reroll_cost
			_game._play_shop_purchase_sound()
			_game.shop_reroll_count += 1
			_game._roll_shop()
			overlay.queue_free()
			_game.show_shop_room(true))
	overlay.add_child(reroll_btn)

	var close = Button.new()
	close.text = "УЙТИ"
	close.position = Vector2(action_x + 4.0 * (action_w + action_gap), action_y)
	close.size = Vector2(action_w, 56)
	close.add_theme_font_size_override("font_size", 17)
	_game._style_clean_gothic_button(close, Color("bd6878"))
	close.pressed.connect(func() -> void:
		overlay.queue_free()
		if _game.settings_panel == overlay: _game.settings_panel = null
		_game.save_run_file()
		_game.show_map())
	overlay.add_child(close)

# ---------------------------------------------------------------- V81: зелья и вход в Тёмный Магазинчик

func shop_potion_price(potion_name: String) -> int:
	var base_price := int(_game.POTION_DEFS.get(potion_name, {}).get("price", 40))
	var heritage_price: int = _game._architecture_modules["heritage"].shop_price(base_price)
	return int(_game._architecture_modules["relic_fx"].shop_price(heritage_price))

func _potion_texture(potion_name: String) -> Texture2D:
	var info: Dictionary = _game.POTION_DEFS.get(potion_name, {})
	var icon_key := str(info.get("icon", ""))
	# Сначала — настоящая иллюстрация бутылки из библиотеки зелий (заглушки только в крайнем случае).
	var real_art: Texture2D = _game.PotionArt.get_texture(info) if not info.is_empty() else null
	if real_art != null:
		return real_art
	if _game.POTION_ICON_TEXTURES.has(icon_key):
		return _game.POTION_ICON_TEXTURES[icon_key]
	return _game.make_game_icon_art(potion_name, "potion", info.get("color", Color("8fc8ff")), icon_key)

func _build_shop_potion_shelf(overlay: Control, shop_content: Control, content_w: float) -> void:
	var potion_lbl = Label.new()
	potion_lbl.text = "ЗЕЛЬЯ  ·  сумка %d / %d" % [_game.potions.size(), _game.MAX_POTIONS]
	potion_lbl.position = Vector2(0, 708.0)
	potion_lbl.size = Vector2(content_w, 24.0)
	potion_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	potion_lbl.add_theme_font_size_override("font_size", 15)
	potion_lbl.add_theme_color_override("font_color", Color("dbc7f1"))
	shop_content.add_child(potion_lbl)
	var slot_w := 208.0
	var slot_h := 236.0
	var gap := 18.0
	var count: int = _game.shop_potions.size()
	var total := count * slot_w + maxi(0, count - 1) * gap
	var start_x := maxf(0.0, (content_w - total) * 0.5)
	for i in count:
		var pname := str(_game.shop_potions[i])
		if pname == "" or not _game.POTION_DEFS.has(pname):
			continue
		var info: Dictionary = _game.POTION_DEFS[pname]
		var price := shop_potion_price(pname)
		var card = Panel.new()
		card.name = "ShopPotion_%d" % i
		card.position = Vector2(start_x + i * (slot_w + gap), 738.0)
		card.size = Vector2(slot_w, slot_h)
		var tint: Color = info.get("color", Color("8fc8ff"))
		card.add_theme_stylebox_override("panel", RuniKit.surface(Color(0.040, 0.032, 0.070, 0.96), tint, 10, 2))
		card.tooltip_text = "%s\n%s\nЦена: %d" % [pname, str(info.get("desc", "")), price]
		shop_content.add_child(card)
		# V85: бутылочка в круглом слоте-медальоне. Иконка 60 px строго внутри круга 88 px,
		# clip_contents у слота не даёт крупным спрайтам вылезать на текст.
		var glow = Panel.new()
		glow.name = "PotionSlot"
		glow.position = Vector2(slot_w * 0.5 - 44.0, 14.0)
		glow.size = Vector2(88.0, 88.0)
		glow.clip_contents = true
		var glow_sb := StyleBoxFlat.new()
		glow_sb.bg_color = Color(tint.r * 0.25, tint.g * 0.25, tint.b * 0.25, 0.92)
		glow_sb.border_color = Color(tint.r, tint.g, tint.b, 0.85)
		glow_sb.set_border_width_all(2)
		glow_sb.set_corner_radius_all(44)
		glow_sb.shadow_color = Color(tint.r, tint.g, tint.b, 0.35)
		glow_sb.shadow_size = 8
		glow.add_theme_stylebox_override("panel", glow_sb)
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(glow)
		var icon = TextureRect.new()
		icon.position = Vector2(14.0, 14.0)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = _potion_texture(pname)
		icon.size = Vector2(60.0, 60.0)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.add_child(icon)
		RuniKit.divider(card, 112.0, slot_w - 60.0, "silver")
		var name_lbl = Label.new()
		name_lbl.text = pname
		name_lbl.position = Vector2(8.0, 120.0)
		name_lbl.size = Vector2(slot_w - 16.0, 24.0)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.clip_text = true
		name_lbl.add_theme_color_override("font_color", Color("f1d49a"))
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(name_lbl)
		var desc_lbl = Label.new()
		desc_lbl.text = str(info.get("desc", ""))
		desc_lbl.position = Vector2(12.0, 144.0)
		desc_lbl.size = Vector2(slot_w - 24.0, 46.0)
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.clip_text = true
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color("cfc6e0"))
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(desc_lbl)
		var buy = Button.new()
		buy.name = "ShopPotionBuy_%d" % i
		buy.text = "%d Я-коинов" % price
		buy.position = Vector2(14.0, slot_h - 44.0)
		buy.size = Vector2(slot_w - 28.0, 34.0)
		buy.add_theme_font_size_override("font_size", 14)
		var bag_full: bool = _game.potions.size() >= _game.MAX_POTIONS
		_game._style_clean_gothic_button(buy, Color("d45a62") if _game.gold < price else (Color("d8a24a") if bag_full else Color("55bd78")))
		if bag_full: buy.tooltip_text = "Сумка полна: при покупке можно заменить одно из зелий"
		var pi := i
		var finish_buy := func(replace_slot: int) -> void:
			if pi >= _game.shop_potions.size() or str(_game.shop_potions[pi]) == "": return
			if _game.gold < price:
				_game._shop_need_more_gold()
				return
			_game.gold -= price
			_game._play_shop_purchase_sound()
			if replace_slot >= 0 and replace_slot < _game.potions.size():
				_game.potions[replace_slot] = str(_game.shop_potions[pi])
			elif _game.potions.size() < _game.MAX_POTIONS:
				_game.potions.append(str(_game.shop_potions[pi]))
			else:
				_game.gold += price
				return
			_game.shop_potions[pi] = ""
			_game.quest_counters["purchases"] = int(_game.quest_counters.get("purchases", 0)) + 1
			var heritage = _game._architecture_modules.get("heritage")
			if heritage != null:
				heritage.life_add("shop_purchases", 1)
				heritage.life_add("gold_spent", price)
			_game.check_quests()
			_game.save_run_file()
			overlay.queue_free()
			_game.show_shop_room(true)
		buy.pressed.connect(func() -> void:
			if pi >= _game.shop_potions.size() or str(_game.shop_potions[pi]) == "": return
			if _game.gold < price:
				_game._shop_need_more_gold()
				return
			if _game.potions.size() >= _game.MAX_POTIONS:
				_game.show_potion_replace_dialog(str(_game.shop_potions[pi]), func(slot: int) -> void: finish_buy.call(slot))
				return
			finish_buy.call(-1))
		card.add_child(buy)

func _build_dark_shop_door(overlay: Control) -> void:
	var synergy = _game._architecture_modules.get("synergy")
	var curses: int = int(synergy.curse_count()) if synergy != null else 0
	var dark_shop = _game._architecture_modules.get("dark_shop")
	var need: int = int(dark_shop.REQUIRED_CURSES) if dark_shop != null else 3
	var open := curses >= need
	var door = Button.new()
	door.name = "DarkShopDoorButton"
	door.text = "ТЁМНЫЙ МАГАЗИНЧИК" if open else "ТЁМНЫЙ МАГАЗИНЧИК  ·  %d/%d" % [curses, need]
	door.position = Vector2(58.0, _game.VH - 290.0)
	door.size = Vector2(330.0, 54.0)
	door.add_theme_font_size_override("font_size", 14)
	_game._style_clean_gothic_button(door, Color("b04ad8") if open else Color("5c4a6e"))
	door.tooltip_text = "За чёрной шторой торгуют проклятым товаром" if open else "Дверь запечатана: нужно %d проклятия в колоде (у вас %d)" % [need, curses]
	if open:
		var pulse: Tween = door.create_tween().set_loops()
		pulse.tween_property(door, "modulate", Color(1.15, 0.92, 1.25, 1.0), 0.9)
		pulse.tween_property(door, "modulate", Color(1, 1, 1, 1), 0.9)
	door.pressed.connect(func() -> void:
		if _game._architecture_modules.get("dark_shop") == null: return
		_game._architecture_modules["dark_shop"].try_open(overlay))
	overlay.add_child(door)

func _event_scene_texture(event_data: Dictionary) -> Texture2D:
	var event_title = str(event_data.get("title", "")).to_lower()
	if event_data.has("scene"): return load("res://assets/ember/room%d.webp" % clampi(int(event_data["scene"]),0,3))
	for hint in [["вод",0],["колод",0],["куз",1],["огн",1],["книг",2],["архив",2],["лес",3],["дерев",3]]:
		if event_title.contains(hint[0]): return load("res://assets/ember/room%d.webp" % hint[1])
	if event_title.contains("знам") or event_title.contains("флаг"):
		return _game.EVENT_RUINS_ART
	if event_title.contains("торгов") or event_title.contains("купец") or event_title.contains("лавк") or event_title.contains("гадал"):
		return _game.SHOPKEEPER_ART
	if event_title.contains("кост") or event_title.contains("привал") or event_title.contains("лагер"):
		return _game.CAMPFIRE_REFUGE_ART
	var biome_index = -1
	if event_title.contains("гриб") or event_title.contains("спор"):
		biome_index = 1
	elif event_title.contains("лед") or event_title.contains("мороз"):
		biome_index = 2
	elif event_title.contains("кузн") or event_title.contains("огонь") or event_title.contains("пепел"):
		biome_index = 3
	elif event_title.contains("кристалл") or event_title.contains("обелиск"):
		biome_index = 4
	elif event_title.contains("болот") or event_title.contains("топь"):
		biome_index = 5
	elif event_title.contains("бог") or event_title.contains("алтар") or event_title.contains("свет"):
		biome_index = 7
	elif event_title.contains("врем") or event_title.contains("портал") or event_title.contains("зеркал"):
		biome_index = 8
	if biome_index >= 0 and biome_index < _game.BIOME_BATTLE_ART_PATHS.size():
		var biome_art = _game._load_pixel_png(str(_game.BIOME_BATTLE_ART_PATHS[biome_index]))
		if biome_art != null:
			return biome_art
	return _game.EVENT_RUINS_ART

func _event_choice_art(choice: Dictionary) -> Texture2D:
	# V84: иконки выбора берутся из общего набора игры (монета, сердце, колода, зелья…).
	var eff: Dictionary = choice.get("eff", {})
	var chips: Array = RuniKit.effect_chips(eff)
	for chip in chips:
		if bool(chip.get("good", false)):
			return RuniKit.reward_icon(str(chip.get("key", "")))
	if not chips.is_empty():
		return RuniKit.reward_icon(str(chips[0].get("key", "")))
	return RuniKit.ICON_SCROLL

func _style_event_dialog_surface(panel: Panel, fill: Color = Color("100c1b", 0.92), radius: int = 16, accent: Color = Color("9874c8")) -> void:
	if panel == null or not is_instance_valid(panel):
		return
	var surface = StyleBoxFlat.new()
	surface.bg_color = fill
	# Event windows use a quiet velvet edge instead of the large ornamental frame.
	surface.border_color = Color(accent.r, accent.g, accent.b, 0.20)
	surface.set_border_width_all(1)
	surface.set_corner_radius_all(radius)
	surface.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	surface.shadow_size = 22
	surface.content_margin_left = 18.0
	surface.content_margin_right = 18.0
	surface.content_margin_top = 14.0
	surface.content_margin_bottom = 14.0
	panel.add_theme_stylebox_override("panel", surface)

const HIDDEN_CHAMBERS := [{"id": 910, "title": "Чёрный архив", "type": "neutral", "scene": 2, "desc": "В читальном зале нет окон. Старая книга предлагает переписать одну страницу, прежде чем свеча погаснет.", "choices": [{"text": "Переписать страницу", "eff": {"card_random": "rare"}}, {"text": "Взять чернила на продажу", "eff": {"gold": 23}}], "seven": true}, {"id": 911, "title": "Колокольня без лестниц", "type": "neutral", "scene": 1, "desc": "За потайной стеной висит колокол. Звонарь чередует блок и тяжёлый удар. Победа принесёт ещё 35 золота.", "choices": [{"text": "Бросить вызов", "eff": {"start_battle": true, "seven_keeper": 1}}, {"text": "Уйти тихо", "eff": {}}], "seven": true}, {"id": 912, "title": "Обсерватория затмения", "type": "neutral", "scene": 0, "desc": "Картограф ночи рисует ваш путь на небе. Он чередует яд, удар и двойной урон. За победу — ещё 50 золота.", "choices": [{"text": "Бросить вызов", "eff": {"start_battle": true, "seven_keeper": 2}}, {"text": "Уйти тихо", "eff": {}}], "seven": true}]
func show_event_room() -> void:
	_game.busy = true
	if _game.end_btn != null and is_instance_valid(_game.end_btn):
		_game.end_btn.disabled = true
	# V85: спутники больше не встречаются в событиях — их приводят поручения доски объявлений.
	var vault: int = 0 if NetSession.coop_active() else _game._architecture_modules["hall"].next_vault()
	if vault == 0 and not NetSession.coop_active() and randf() < 0.24 and not _game.WANDERERS.is_empty():
		_game._show_wanderer(_game.WANDERERS[randi() % _game.WANDERERS.size()])
		return

	# Кооп: событие общее для двоих — его выбирает хозяин, исход один на обоих.
	var coop_ev: Node = NetSession.coop_events() if NetSession.coop_active() else null
	if coop_ev != null and coop_ev.try_show():
		return
	var ev: Dictionary
	if vault > 0:
		ev = HIDDEN_CHAMBERS[vault-1].duplicate(true)
	else:
		var bag: Array = _game.run_stats.get("encounter_bag", [])
		if bag.is_empty():
			bag = range(_game.EVENTS.size())
			bag.shuffle()
		var key := clampi(int(bag.pop_back()),0,_game.EVENTS.size()-1)
		_game.run_stats["encounter_bag"] = bag
		ev = _game.EVENTS[key]
	var overlay = ColorRect.new()
	overlay.name = "ReadableEventDialogueOverlay"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay:
			_game.settings_panel = null)
	_bind_room_escape_action(overlay)
	_game._add_scene_backdrop(overlay, _game._event_scene_texture(ev), 0.42)
	var amb_ev = _game._architecture_modules.get("ambient_fx")
	if amb_ev != null: amb_ev.decorate_event(overlay)

	var ev2 = _game._architecture_modules.get("events_v2")
	if ev2 != null:
		ev2.show_event(ev, overlay)
	else:
		_game.event_resolve({}, overlay, str(ev.get("type", "neutral")))
	return

func _show_wanderer(w: Dictionary) -> void:
	# НПС-СТРАННИКИ: история листается по индексу в самой кнопке.
	# Это исключает зависание на последней реплике из-за состояния lambda.
	_game.busy = true
	if _game.end_btn: _game.end_btn.disabled = true
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_bind_room_escape_action(overlay, true)
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.68)
	var spr = Sprite2D.new()
	var wanderer_texture = _game._load_pixel_png(str(_game.WANDERER_SPRITES.get(str(w.get("name", "")), "")))
	var art: Dictionary = _game.ENEMY_ART.get(str(w.get("map", "skel")), _game.ENEMY_ART["skel"])
	spr.texture = wanderer_texture if wanderer_texture != null else _game.pixel_texture(art["map"], art["colors"])
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = Vector2(0.34, 0.34) if wanderer_texture != null else Vector2(6, 6)
	spr.position = Vector2(_game.VW / 2.0, _game.VH * 0.24)
	overlay.add_child(spr)
	var story_panel = Panel.new()
	story_panel.position = Vector2(_game.VW * 0.5 - 390, _game.VH * 0.37)
	story_panel.size = Vector2(780, _game.VH * 0.52)
	_game._style_fantasy_panel(story_panel, Color(0.018, 0.022, 0.036, 0.92), Color(0.38, 0.34, 0.27, 0.56), 14)
	story_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(story_panel)
	var nm = Label.new()
	nm.text = str(w.get("name", "Путник"))
	nm.position = Vector2(_game.VW / 2.0 - 300, _game.VH * 0.40)
	nm.size = Vector2(600, 40)
	nm.add_theme_font_size_override("font_size", 20)
	nm.add_theme_color_override("font_color", Color("fff0c8"))
	nm.add_theme_color_override("font_outline_color", Color("090b12"))
	nm.add_theme_constant_override("outline_size", 3)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(nm)
	var txt = Label.new()
	var story: Array = w.get("story", ["Путник молча кивает."])
	if story.is_empty(): story = ["Путник молча кивает."]
	txt.text = str(story[0])
	txt.position = Vector2(_game.VW / 2.0 - 350, _game.VH * 0.47)
	txt.size = Vector2(700, 186)
	txt.add_theme_font_size_override("font_size", 15)
	txt.add_theme_color_override("font_color", Color("fff7e9"))
	txt.add_theme_color_override("font_outline_color", Color("090b12"))
	txt.add_theme_constant_override("outline_size", 2)
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.clip_text = true
	overlay.add_child(txt)
	var next = Button.new()
	next.text = "Дальше · 1/%d" % story.size() if story.size() > 1 else "Завершить встречу"
	next.position = Vector2(_game.VW / 2.0 - 130, _game.VH * 0.74)
	next.size = Vector2(260, 52)
	next.focus_mode = Control.FOCUS_NONE
	next.set_meta("line_index", 0)
	next.add_theme_font_size_override("font_size", 17)
	_game.style_button(next, Color("d8a83a"))
	next.pressed.connect(_game._advance_wanderer_story.bind(next, txt, overlay, story, w))
	overlay.add_child(next)

func _advance_wanderer_story(next_button: Button, story_label: Label, overlay: Control, story: Array, wanderer: Dictionary) -> void:
	if next_button == null or not is_instance_valid(next_button): return
	if overlay == null or not is_instance_valid(overlay): return
	var line_index = int(next_button.get_meta("line_index", 0))
	if line_index + 1 < story.size():
		line_index += 1
		next_button.set_meta("line_index", line_index)
		if story_label != null and is_instance_valid(story_label):
			story_label.text = str(story[line_index])
		next_button.text = "Завершить встречу" if line_index >= story.size() - 1 else "Дальше · %d/%d" % [line_index + 1, story.size()]
		return
	next_button.disabled = true
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.queue_free()
	_game._resolve_wanderer_gift(wanderer)

func _resolve_wanderer_gift(w: Dictionary) -> void:
	var g: Dictionary = w.get("gift", {})
	var wanderer_rewards: Array = []
	var wanderer_lines: Array[String] = ["Встреча завершена. Подарок можно принять или оставить страннику."]
	if g.has("gold"):
		var gift_gold = int(g["gold"])
		wanderer_rewards.append({"kind":"Монеты", "name":"%d Я-коинов" % gift_gold, "desc":"Добавит монеты к вашему запасу.", "grant":func() -> void: _game.gold += gift_gold})
	if g.has("heal"):
		var gift_heal = int(g["heal"])
		wanderer_rewards.append({"kind":"Лечение", "name":"Лечение на %d HP" % gift_heal, "desc":"Восстановит здоровье, не превышая максимальное HP.", "grant":func() -> void: _game.player_hp = mini(_game.player_hp + gift_heal, _game.player_max_hp)})
	if g.has("card_random"):
		var pool: Array = []
		for k in _game.CARDS:
			if str(_game.CARDS[k].get("rarity", "common")) == str(g["card_random"]) and not _game.CARDS[k].get("curse", false) and _game._card_allowed_for_selected_heritage(str(k)): pool.append(str(k))
		if not pool.is_empty():
			var gift_card = str(pool[randi() % pool.size()])
			wanderer_rewards.append({"kind":"Карта", "name":gift_card, "desc":str(_game.card_info(gift_card).get("desc", "")), "grant":func() -> void: _game.deck.append(gift_card)})
	if g.has("relic"):
		var gift_relic = str(g["relic"])
		if _game.RELICS.has(gift_relic) and not _game.relics.has(gift_relic):
			wanderer_rewards.append({"kind":"Реликвия", "name":gift_relic, "hidden_name":gift_relic, "desc":str(_game.RELICS[gift_relic].get("desc", "")), "grant":Callable()})
		else:
			wanderer_rewards.append({"kind":"Дар механика", "name":"Запасная шестерня", "desc":"Даёт +12 начального блока в следующем бою.", "grant":func() -> void: _game.player_block_next += 12})
	if g.has("potion_random") and _game.potions.size() < _game.MAX_POTIONS:
		var potion_pool: Array = _game.POTION_DEFS.keys()
		if not potion_pool.is_empty():
			var gift_potion = str(potion_pool[randi() % potion_pool.size()])
			wanderer_rewards.append({"kind":"Зелье", "name":gift_potion, "desc":str(_game.POTION_DEFS[gift_potion].get("desc", "")), "grant":func() -> void: _game.potions.append(gift_potion)})
	_game.quest_counters["events_done"] = int(_game.quest_counters.get("events_done", 0)) + 1
	_game._earn_quest_slot()
	_game.check_quests()
	_game.save_run_file()
	if wanderer_rewards.is_empty():
		_game._show_event_result(wanderer_lines, false)
	else:
		_game._show_optional_event_rewards(wanderer_rewards, 0, wanderer_lines, false)

## Итоговые числа выбора события — ровно те, что применит event_resolve (глубина, тип события).
## Окно выбора показывает их же, чтобы «−8 HP» на кнопке не превращалось в «29 урона» в итоге.
func event_effect_preview(eff_in: Dictionary, event_type: String = "neutral") -> Dictionary:
	var eff: Dictionary = eff_in.duplicate(true)
	var is_bad: bool = event_type == "bad"
	var ev_biome: float = float(_game.biome_index())
	var reward_scale: float = (1.35 + ev_biome * 0.18) * (1.15 if is_bad else 1.0)
	if eff.has("gold") and int(eff["gold"]) > 0:
		eff["gold"] = maxi(12, int(ceil(float(eff["gold"]) * reward_scale)))
	if eff.has("heal") and int(eff["heal"]) > 0:
		eff["heal"] = maxi(10, int(ceil(float(eff["heal"]) * (1.25 + ev_biome * 0.12))))
	if eff.has("block") and int(eff["block"]) > 0:
		eff["block"] = int(ceil(float(eff["block"]) * (1.3 + ev_biome * 0.12)))
	if eff.has("max_hp") and int(eff["max_hp"]) > 0:
		eff["max_hp"] = int(ceil(float(eff["max_hp"]) * 1.25))
	if eff.has("self_damage"):
		var sd: int = int(ceil(float(eff["self_damage"]) * (1.0 + ev_biome * 0.08)))
		eff["self_damage"] = int(ceil(float(sd) * (1.6 if is_bad else 1.0)))
	return eff


## Подпись выбора с итоговыми числами: «Отдать 8 HP» → «Отдать 29 HP», если так посчитает event_resolve.
func event_choice_text(text: String, eff_in: Dictionary, event_type: String = "neutral") -> String:
	var prev: Dictionary = event_effect_preview(eff_in, event_type)
	var rx := RegEx.new()
	rx.compile("([0-9]+)")
	var used: Dictionary = {}
	var out := ""
	var last := 0
	for m in rx.search_all(text):
		var num := int(m.get_string(1))
		var tail: String = text.substr(m.get_end(1), 16).to_lower()
		var key := ""
		if tail.contains("макс"):
			key = "max_hp"
		elif tail.contains("коин") or tail.contains("монет"):
			key = "gold"
		elif tail.contains("hp") or tail.contains("хп") or tail.contains("урон"):
			for k in ["self_damage", "heal"]:
				if eff_in.has(k) and absi(int(eff_in[k])) == num and not used.has(k):
					key = k
					break
		if key == "" or not eff_in.has(key) or used.has(key) or absi(int(eff_in[key])) != num:
			continue
		used[key] = true
		out += text.substr(last, m.get_start(1) - last) + str(absi(int(prev[key])))
		last = m.get_end(1)
	return out + text.substr(last)


func event_resolve(eff: Dictionary, overlay: Control, event_type: String = "neutral") -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.hide()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.queue_free()
	_game.quest_counters["events_done"] = int(_game.quest_counters.get("events_done", 0)) + 1
	_game._earn_quest_slot()
	var start_battle = false
	var lines: Array[String] = []
	var pending_rewards: Array = []
	# Кооп: общий текст исхода события для двоих идёт первой строкой итога.
	if _game.has_meta("coop_event_story"):
		lines.append(str(_game.get_meta("coop_event_story")))
		_game.remove_meta("coop_event_story")
	# Любое решение имеет базовый результат и скрытый дополнительный бросок.
	# 70% — без модификатора, 20% — приятный бонус, 10% — осложнение.
	var event_roll = randf()
	var is_bad_event = event_type == "bad"
	var is_good_event = event_type == "good"
	var boon_scale = 1.25 if is_good_event else 1.0
	var harm_scale = 1.6 if is_bad_event else 1.0

	# V69: награды событий растут с глубиной и стоят риска. Небольшие значения подтягиваются вверх,
	# штрафы растут медленнее наград, а за проклятие и «плохие» исходы добавляется компенсация.
	var ev_biome: float = float(_game.biome_index())
	var reward_scale: float = (1.35 + ev_biome * 0.18) * (1.15 if is_bad_event else 1.0)
	eff = eff.duplicate(true)
	# V85: исход броска d20 — честный: при неудаче награды нет, компенсаций не добавляем.
	var from_dice: bool = bool(eff.get("_dice", false))
	eff.erase("_dice")
	if eff.has("gold") and int(eff["gold"]) > 0:
		eff["gold"] = maxi(12, int(ceil(float(eff["gold"]) * reward_scale)))
	if eff.has("heal") and int(eff["heal"]) > 0:
		eff["heal"] = maxi(10, int(ceil(float(eff["heal"]) * (1.25 + ev_biome * 0.12))))
	if eff.has("block") and int(eff["block"]) > 0:
		eff["block"] = int(ceil(float(eff["block"]) * (1.3 + ev_biome * 0.12)))
	if eff.has("max_hp") and int(eff["max_hp"]) > 0:
		eff["max_hp"] = int(ceil(float(eff["max_hp"]) * 1.25))
	if eff.has("self_damage"):
		eff["self_damage"] = int(ceil(float(eff["self_damage"]) * (1.0 + ev_biome * 0.08)))
		# Заплатил здоровьем и ничего не получил? Добавляем плату золотом.
		if not from_dice and not eff.has("gold") and not eff.has("card_random") and not eff.has("heal") and not eff.has("strength") and not eff.has("regen") and not eff.has("max_hp") and not eff.has("equip_random") and not eff.has("relic_random") and not eff.has("energy_per_turn") and not eff.has("max_energy") and not eff.has("draw_per_turn") and not eff.has("draw") and not eff.has("upgrade_random_card") and not eff.has("flat_dmg") and is_bad_event and not eff.has("start_battle"):
			eff["gold"] = int(ceil(18.0 * reward_scale))
	if eff.has("curse") and not from_dice:
		# Проклятие — самая дорогая цена: оно должно окупаться.
		if not eff.has("card_random") and not eff.has("strength") and not eff.has("equip_random") and not eff.has("energy_per_turn"):
			eff["relic_random"] = true
		if not eff.has("gold"):
			eff["gold"] = int(ceil(20.0 * reward_scale))
	if eff.has("seven_keeper"):
		_game.run_stats["seven_keeper"] = int(eff["seven_keeper"])
		lines.append("Страж принял вызов. Дополнительное золото — только за победу.")
	elif eff.has("start_battle"):
		# Засада — рискованный выбор: за согласие на бой игрок сразу получает золото и зелье.
		eff["gold"] = int(ceil(25.0 * reward_scale))
		eff["potion_random"] = true
	if eff.has("poison_player") and not eff.has("gold") and not from_dice:
		eff["gold"] = int(ceil(15.0 * reward_scale))

	if eff.has("start_battle"): start_battle = true
	if eff.has("quest") and not _game.available_quests.is_empty(): # ПУНКТ 11: квест из события
		var qid: String = _game.available_quests[0]
		_game._track_quest(qid)
		for q in _game.QUESTS:
			if str(q["id"]) == qid:
				lines.append("Взят квест: " + str(q["name"]))
				break
	if eff.has("heal"):
		var h = int(ceil(float(eff["heal"]) * boon_scale))
		_game.player_hp = mini(_game.player_hp + h, _game.player_max_hp)
		_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + h
		lines.append("Вы восстановили %d HP." % h)
	if eff.has("heal_full"):
		_game.player_hp = _game.player_max_hp
		lines.append("Вы полностью исцелились!")
	if eff.has("gold"):
		var raw_gold = int(eff["gold"])
		var g = raw_gold
		_game.gold = maxi(0, _game.gold + g)
		lines.append("Вы получили %d Я-коинов." % g if g > 0 else "Вы потеряли %d Я-коинов." % -g)
	if eff.has("strength"):
		var s = int(ceil(float(eff["strength"]) * boon_scale)) if int(eff["strength"]) > 0 else int(eff["strength"])
		_game.player_strength += s
		lines.append("Вы получили %d силы." % s if s > 0 else "Вы потеряли %d силы." % -s)
	if eff.has("flat_dmg"):
		var flat_gain = int(ceil(float(eff["flat_dmg"]) * boon_scale)) if int(eff["flat_dmg"]) > 0 else int(eff["flat_dmg"])
		_game.player_flat_dmg += flat_gain
		lines.append("Постоянный бонус к урону атак: %+d." % flat_gain)
	if eff.has("draw"):
		var draw_now = maxi(0, int(eff["draw"]))
		_game.draw_cards(draw_now)
		if _game.player_hp <= 0:
			_game.game_over()
			return
		lines.append("Добрано карт: %d." % draw_now)
	if eff.has("draw_per_turn"):
		var draw_gain = int(eff["draw_per_turn"])
		_game.player_draw_per_turn += draw_gain
		lines.append("Дополнительный добор в начале хода: %+d." % draw_gain)
	if eff.has("stone"):
		var stone_gain = int(ceil(float(eff["stone"]) * boon_scale))
		_game.stone_armor += stone_gain
		lines.append("Постоянный блок за ход: +%d." % stone_gain)
	if eff.has("regen"):
		_game.player_regen += int(eff["regen"])
		lines.append("Регенерация увеличена на %d HP за ход." % int(eff["regen"]))
	if eff.has("thorns"):
		var thorn_gain = int(ceil(float(eff["thorns"]) * boon_scale))
		_game.player_thorns += thorn_gain
		lines.append("Шипы увеличены на %d." % thorn_gain)
	if eff.has("energy_per_turn"):
		_game.player_energy_per_turn += int(eff["energy_per_turn"])
		lines.append("Энергия за ход увеличена на %d." % int(eff["energy_per_turn"]))
	if eff.has("max_energy"):
		_game.max_energy = mini(10, _game.max_energy + int(eff["max_energy"]))
		lines.append("Максимум энергии: %d." % _game.max_energy)
	if eff.has("block"):
		var block_gain = int(ceil(float(eff["block"]) * boon_scale))
		_game.player_block_next += block_gain
		lines.append("В следующем бою начальный блок: +%d." % block_gain)
	if eff.has("max_hp"):
		var m = int(eff["max_hp"])
		_game.player_max_hp += m; _game.player_hp += m
		lines.append("Макс. HP увеличено на %d." % m)
	if eff.has("self_damage"):
		var d = int(ceil(float(eff["self_damage"]) * harm_scale))
		_game.player_hp = maxi(1, _game.player_hp - d)
		lines.append("Вы получили %d урона." % d)
	if eff.has("curse"):
		var curses = _game._curse_card_pool()
		var c: String = curses[randi() % curses.size()] if not curses.is_empty() else "Проклятие"
		_game.deck.append(c)
		_game.unlock_achievement("cursed")
		lines.append("В колоду навсегда добавлено проклятие: " + c)
	if eff.has("curse_count"):
		var curse_total: int = maxi(0, int(eff["curse_count"]))
		var curse_pool = _game._curse_card_pool()
		var added: Array[String] = []
		for _ci in range(curse_total):
			var cc: String = str(curse_pool[randi() % curse_pool.size()]) if not curse_pool.is_empty() else "Проклятие"
			_game.deck.append(cc)
		if curse_total > 0:
			_game.unlock_achievement("cursed")
			lines.append("В колоду навсегда добавлено проклятий: %d" % curse_total)
	if eff.has("card_random"):
		var card_rarity = str(eff["card_random"])
		var card_pool: Array = []
		for card_key in _game.CARDS:
			if str(_game.CARDS[card_key].get("rarity", "common")) == card_rarity and not _game.CARDS[card_key].get("curse", false) and _game._card_allowed_for_selected_heritage(str(card_key)):
				card_pool.append(card_key)
		if card_pool.is_empty(): card_pool = ["Удар"]
		var card_reward_name = str(card_pool[randi() % card_pool.size()])
		pending_rewards.append({"kind":"Карта","name":card_reward_name,"desc":str(_game.card_info(card_reward_name).get("desc", "")),"grant":func() -> void: _game.deck.append(card_reward_name)})
	if eff.has("relic_random"):
		var relic_fx = _game._architecture_modules.get("relic_fx")
		var relic_pool: Array = relic_fx.reward_relic_pool() if relic_fx != null else []
		if not relic_pool.is_empty():
			var relic_reward_name = str(relic_pool[randi() % relic_pool.size()])
			var relic_known: bool = relic_reward_name in _game.meta.get("relics_seen", [])
			pending_rewards.append({"kind":"Реликвия","name":relic_reward_name if relic_known else "Таинственная реликвия","hidden_name":relic_reward_name,"desc":str(_game.RELICS[relic_reward_name].get("desc", "")) if relic_known else "Свойства неизвестны. Их можно изучить после принятия находки.","grant":func() -> void: _game._obtain_relic(relic_reward_name)})
	if eff.has("potion_random"):
		if _game.potions.size() < _game.MAX_POTIONS:
			var potion_fx = _game._architecture_modules.get("relic_fx")
			var potion_pool: Array = potion_fx.reward_potion_pool() if potion_fx != null else _game.POTION_DEFS.keys()
			var potion_reward_name = str(potion_pool[randi() % potion_pool.size()])
			pending_rewards.append({"kind":"Зелье","name":potion_reward_name,"desc":str(_game.POTION_DEFS[potion_reward_name].get("desc", "")),"grant":func() -> void: _game.potions.append(potion_reward_name)})
	if eff.has("equip_random"):
		var equip_slot = str(eff["equip_random"])
		var equip_pool: Array = []
		for equip_key in _game.EQUIP_DEFS:
			if str(_game.EQUIP_DEFS[equip_key]["slot"]) == equip_slot: equip_pool.append(str(equip_key))
		if not equip_pool.is_empty():
			var equip_reward_name = str(equip_pool[randi() % equip_pool.size()])
			pending_rewards.append({"kind":"Снаряжение","name":equip_reward_name,"desc":str(_game.EQUIP_DEFS[equip_reward_name].get("desc", "")),"grant":func() -> void: _game.put_on(equip_reward_name)})
	if eff.has("upgrade_random_card"):
		var upgradables: Array = []
		for c in _game.deck:
			if not c.ends_with("+") and _game.CARD_UPGRADES.has(c): upgradables.append(c)
		if not upgradables.is_empty():
			var pick: String = upgradables[randi() % upgradables.size()]
			_game._deck_replace(pick, pick + "+")
			_game.quest_counters["upgrades"] = int(_game.quest_counters.get("upgrades", 0)) + 1
			lines.append("Карта улучшена: " + pick)
	if eff.has("remove_random_card"):
		if _game.deck.size() > 1:
			var removed = _game.deck.pop_at(randi() % _game.deck.size())
			lines.append("Удалена карта: " + removed)
	if eff.has("poison_player"):
		var poison_added = maxi(1, int(ceil(float(eff.get("poison_player", 3)) * harm_scale)))
		_game.player_poison += poison_added
		# Событие происходит вне боя: сразу показываем первый тик, остаток яда
		# продолжает действовать в следующем сражении, вместо «невидимого» дебаффа.
		var poison_tick = _game.player_poison
		_game.player_hp = maxi(1, _game.player_hp - poison_tick)
		_game.player_poison = maxi(0, _game.player_poison - 1)
		lines.append("Яд сработал сразу: -%d HP. Остаток яда: %d." % [poison_tick, _game.player_poison])
	if eff.has("random_effect"):
		var r = randf()
		if r < 0.33:
			_game.player_hp = mini(_game.player_hp + 12, _game.player_max_hp); _game.gold += 5
			lines.append("Удача! +12 HP и +5 Я-коинов.")
		elif r < 0.66:
			_game.player_hp = maxi(1, _game.player_hp - 5)
			lines.append("Неудача! -5 HP.")
		else:
			_game.player_strength += 1
			lines.append("+1 сила.")

	if from_dice:
		pass # судьбу уже решил кубик — скрытых бросков нет
	elif event_roll >= 0.62 and event_roll < 0.92:
		var event_bonus = int(round(float(randi_range(10, 18)) * (1.0 + ev_biome * 0.22)))
		_game.gold += event_bonus
		lines.append("Скрытая удача: найдено ещё %d Я-коинов." % event_bonus)
		if randf() < 0.35 and _game.player_hp < _game.player_max_hp:
			var luck_heal: int = 4 + int(ev_biome)
			_game.player_hp = mini(_game.player_hp + luck_heal, _game.player_max_hp)
			lines.append("Скрытая удача: восстановлено %d HP." % luck_heal)
	elif event_roll >= 0.96:
		var event_damage = randi_range(6, 9) if is_bad_event else randi_range(2, 4)
		_game.player_hp = maxi(1, _game.player_hp - event_damage)
		lines.append("Скрытое осложнение: ловушка нанесла %d урона." % event_damage)
	if start_battle and lines.is_empty():
		lines.append("Засада! Противники преградили путь. Приготовься к бою.")
	if lines.is_empty() and pending_rewards.is_empty() and not start_battle:
		lines.append("Вы осмотрели место, не вмешались и продолжили путь без потерь.")
	if not pending_rewards.is_empty():
		_game._show_optional_event_rewards(pending_rewards, 0, lines, start_battle)
		return
	_game.check_quests()
	_game.save_run_file()
	_game._show_event_result(lines, start_battle)
func _show_optional_event_rewards(rewards: Array, reward_index: int, outcome_lines: Array, start_battle: bool) -> void:
	if reward_index >= rewards.size():
		_game.check_quests()
		_game.save_run_file()
		_game._show_event_result(outcome_lines, start_battle)
		return
	var reward: Dictionary = rewards[reward_index]
	if str(reward.get("kind", "")) == "Реликвия":
		var hidden_relic_name = str(reward.get("hidden_name", reward.get("name", "")))
		_game._show_relic_acquired(hidden_relic_name,
			func() -> void:
				outcome_lines.append("Принято: %s." % str(reward.get("name", "Реликвия")))
				_game._show_optional_event_rewards(rewards, reward_index + 1, outcome_lines, start_battle),
			func() -> void:
				outcome_lines.append("Вы отказались от реликвии.")
				_game._show_optional_event_rewards(rewards, reward_index + 1, outcome_lines, start_battle))
		return
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_bind_room_escape_action(overlay, true)
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.68)
	var right_shade = ColorRect.new()
	right_shade.position = Vector2(_game.VW * 0.49, 0)
	right_shade.size = Vector2(_game.VW * 0.51, _game.VH)
	right_shade.color = Color(0.008, 0.009, 0.028, 0.44)
	right_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(right_shade)
	var content_x = _game.VW * 0.53
	var content_w = _game.VW * 0.43
	var rkind = str(reward.get("kind", "Предмет"))
	var rname = str(reward.get("name", "Предмет"))
	var reward_rarity = "common"
	var art_texture: Texture2D = null
	if rkind == "Монеты":
		art_texture = _game.CUSTOM_COIN_ART
	elif rkind == "Лечение":
		art_texture = RuniKit.ICON_HEART
	elif rkind == "Реликвия":
		var hidden_relic = str(reward.get("hidden_name", ""))
		var known_relic: bool = hidden_relic in _game.meta.get("relics_seen", [])
		reward_rarity = str(_game.RELICS.get(hidden_relic, {}).get("rarity", "common"))
		art_texture = _game._relic_art_texture(hidden_relic, reward_rarity) if known_relic else _game.make_game_icon_art("Таинственная реликвия", "relic", Color("8b91ad"), "unknown")
	elif rkind == "Зелье":
		# V84: настоящая бутылочка из набора зелий, а не нарисованная заглушка.
		art_texture = _potion_texture(rname)
		if art_texture == null:
			art_texture = _game._potion_art_texture(_game.POTION_DEFS.get(rname, {}))
	elif rkind == "Снаряжение":
		var reward_equip: Dictionary = _game.EQUIP_DEFS.get(rname, {})
		var reward_slot = str(reward_equip.get("slot", "weapon"))
		reward_rarity = str(reward_equip.get("rarity", "common"))
		art_texture = _game._equipment_art_texture(rname, reward_slot)
	else:
		var reward_card_info: Dictionary = _game.card_info(rname)
		art_texture = _game._card_art_texture(reward_card_info, rname)
		if art_texture == null:
			art_texture = _game.make_game_icon_art(rname, "card", Color("8a81d3"), "card")

	var head = Label.new()
	head.text = "НАХОДКА  ·  %s" % rkind.to_upper()
	head.position = Vector2(content_x, 146)
	head.size = Vector2(content_w, 28)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 12)
	head.add_theme_color_override("font_color", Color("b99ae9"))
	overlay.add_child(head)
	var item_art = TextureRect.new()
	item_art.position = Vector2(content_x + 24.0, 232)
	item_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_art.texture = _game._fit_ui_icon_texture(art_texture, Vector2i(190, 190))
	item_art.size = Vector2(190, 190)
	item_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(item_art)
	var item_name = Label.new()
	item_name.text = rname
	item_name.position = Vector2(content_x + 238.0, 226)
	item_name.size = Vector2(content_w - 260.0, 54)
	item_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_name.clip_text = true
	item_name.add_theme_font_size_override("font_size", 22)
	item_name.add_theme_color_override("font_color", Color("f0d7a4"))
	overlay.add_child(item_name)
	var show_rarity: bool = rkind == "Снаряжение" or (rkind == "Реликвия" and str(reward.get("hidden_name", "")) in _game.meta.get("relics_seen", []))
	if show_rarity:
		var rarity_lbl = Label.new()
		rarity_lbl.text = str(_game.RARITY_NAMES.get(reward_rarity, reward_rarity)).to_upper()
		rarity_lbl.position = Vector2(content_x + 238.0, 284)
		rarity_lbl.size = Vector2(content_w - 260.0, 22)
		rarity_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rarity_lbl.add_theme_font_size_override("font_size", 11)
		rarity_lbl.add_theme_color_override("font_color", _game.RARITY_COLORS.get(reward_rarity, Color("a8a8a8")))
		overlay.add_child(rarity_lbl)
	var item_desc = Label.new()
	item_desc.text = str(reward.get("desc", ""))
	item_desc.position = Vector2(content_x + 238.0, 318)
	item_desc.size = Vector2(content_w - 260.0, 130)
	item_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	item_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_desc.clip_text = true
	item_desc.add_theme_font_size_override("font_size", 15)
	item_desc.add_theme_color_override("font_color", Color("e4e3f0"))
	overlay.add_child(item_desc)
	if rkind == "Снаряжение":
		var reward_slot_compare = str(_game.EQUIP_DEFS.get(rname, {}).get("slot", "weapon"))
		var current_equip_name = str(_game.equipment.get(reward_slot_compare, "—"))
		var current_equip_desc = "Пусто" if current_equip_name == "—" else str(_game.EQUIP_DEFS.get(current_equip_name, {}).get("desc", "—"))
		var compare_panel = Panel.new()
		compare_panel.position = Vector2(content_x + 18.0, 456.0)
		compare_panel.size = Vector2(content_w - 36.0, 112.0)
		_game._style_fantasy_panel(compare_panel, Color(0.025, 0.032, 0.065, 0.94), Color("6786af"), 8)
		compare_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.add_child(compare_panel)
		var compare_header = Label.new()
		compare_header.text = "СРАВНЕНИЕ С ТЕКУЩИМ ПРЕДМЕТОМ · %s" % str(_game.EQUIP_SLOT_NAMES.get(reward_slot_compare, reward_slot_compare)).to_upper()
		compare_header.position = Vector2(12, 8)
		compare_header.size = Vector2(compare_panel.size.x - 24.0, 22)
		compare_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		compare_header.add_theme_font_size_override("font_size", 11)
		compare_header.add_theme_color_override("font_color", Color("c8b3ed"))
		compare_panel.add_child(compare_header)
		var compare_current = Label.new()
		compare_current.text = "СЕЙЧАС: %s\n%s" % [current_equip_name, current_equip_desc]
		compare_current.position = Vector2(14, 34)
		compare_current.size = Vector2((compare_panel.size.x - 38.0) * 0.5, 66)
		compare_current.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		compare_current.add_theme_font_size_override("font_size", 12)
		compare_current.add_theme_color_override("font_color", Color("b8c5dc"))
		compare_panel.add_child(compare_current)
		var compare_new = Label.new()
		compare_new.text = "НАХОДКА: %s\n%s" % [rname, str(reward.get("desc", ""))]
		compare_new.position = Vector2(compare_panel.size.x * 0.5 + 2.0, 34)
		compare_new.size = Vector2((compare_panel.size.x - 38.0) * 0.5, 66)
		compare_new.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		compare_new.add_theme_font_size_override("font_size", 12)
		compare_new.add_theme_color_override("font_color", Color("f0d7a4"))
		compare_panel.add_child(compare_new)
		# Итог изменений по показателям: зелёный — лучше, красный — хуже.
		var delta_text_lines: Array[String] = []
		var delta_box = VBoxContainer.new()
		delta_box.position = Vector2(14, 34)
		delta_box.size = Vector2(compare_panel.size.x - 28.0, 72)
		delta_box.add_theme_constant_override("separation", 0)
		delta_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shown := 0
		for crow in equipment_compare_rows(rname):
			if shown >= 4: break
			var dl = Label.new()
			dl.text = "%s: %s → %s" % [crow["label"], crow["old"], crow["new"]]
			if not is_zero_approx(float(crow["diff"])): dl.text += "  (%s)" % crow["delta"]
			dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			dl.add_theme_font_size_override("font_size", 13)
			dl.add_theme_color_override("font_color", equipment_compare_color(float(crow["diff"])))
			dl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			delta_box.add_child(dl)
			shown += 1
		if shown > 0:
			compare_current.text = "СЕЙЧАС: %s" % current_equip_name
			compare_new.text = "НАХОДКА: %s" % rname
			compare_current.size.y = 20
			compare_new.size.y = 20
			compare_current.position.y = 30
			compare_new.position.y = 30
			delta_box.position.y = 52
			delta_box.size.y = 56
			compare_panel.add_child(delta_box)

	var accept_btn = Button.new()
	accept_btn.text = "ПРИНЯТЬ"
	accept_btn.position = Vector2(content_x + (content_w - 2.0 * 270.0 - 24.0) * 0.5, 650)
	accept_btn.size = Vector2(270, 58)
	accept_btn.add_theme_font_size_override("font_size", 14)
	_game._style_clean_gothic_button(accept_btn, Color("77bd91"))
	accept_btn.pressed.connect(func() -> void:
		overlay.hide()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var grant: Callable = reward.get("grant", Callable())
		if grant.is_valid():
			grant.call()
		outcome_lines.append("Принято: %s." % str(reward.get("name", rkind)))
		overlay.queue_free()
		_game._show_optional_event_rewards(rewards, reward_index + 1, outcome_lines, start_battle))
	overlay.add_child(accept_btn)
	var refuse_btn = Button.new()
	refuse_btn.text = "ОТКАЗАТЬСЯ"
	refuse_btn.position = Vector2(content_x + (content_w - 2.0 * 270.0 - 24.0) * 0.5 + 294.0, 650)
	refuse_btn.size = Vector2(270, 58)
	refuse_btn.add_theme_font_size_override("font_size", 14)
	_game._style_clean_gothic_button(refuse_btn, Color("bd7892"))
	refuse_btn.pressed.connect(func() -> void:
		overlay.hide()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		outcome_lines.append("Вы отказались от находки: %s." % rkind)
		overlay.queue_free()
		_game._show_optional_event_rewards(rewards, reward_index + 1, outcome_lines, start_battle))
	overlay.add_child(refuse_btn)

func _show_event_result(lines: Array, start_battle: bool) -> void:
	var overlay = ColorRect.new()
	overlay.name = "EventResultOverlay"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay:
			_game.settings_panel = null)
	_bind_room_escape_action(overlay)
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.66)
	var panel = Panel.new()
	panel.name = "EventResultPanel"
	panel.position = Vector2(_game.VW * 0.51, 110.0)
	panel.size = Vector2(_game.VW * 0.45, _game.VH - 220.0)
	_game._style_event_dialog_surface(panel, Color(0.025, 0.020, 0.045, 0.93), 18, Color("9874c8"))
	overlay.add_child(panel)
	_game._animate_modal_entrance(panel)
	var title = Label.new()
	title.text = "ИТОГ ВСТРЕЧИ"
	title.position = Vector2(30, 34)
	title.size = Vector2(panel.size.x - 60.0, 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("f0d7a4"))
	panel.add_child(title)
	var result_box = Panel.new()
	result_box.position = Vector2(34, 112)
	result_box.size = Vector2(panel.size.x - 68.0, panel.size.y - 250.0)
	var result_style = StyleBoxFlat.new()
	result_style.bg_color = Color(0.075, 0.052, 0.105, 0.54)
	result_style.border_color = Color(0, 0, 0, 0)
	result_style.set_border_width_all(0)
	result_style.set_corner_radius_all(12)
	result_box.add_theme_stylebox_override("panel", result_style)
	panel.add_child(result_box)
	var result_text = Label.new()
	var result_lines_text = ""
	for result_line in lines:
		if not result_lines_text.is_empty():
			result_lines_text += "\n"
		result_lines_text += str(result_line)
	result_text.text = result_lines_text
	result_text.position = Vector2(24, 20)
	result_text.size = Vector2(result_box.size.x - 48.0, result_box.size.y - 40.0)
	result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	result_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_text.clip_text = true
	result_text.add_theme_font_size_override("font_size", 17)
	result_text.add_theme_color_override("font_color", Color("e9e2f2"))
	result_box.add_child(result_text)
	var btn = Button.new()
	btn.text = "ПРОДОЛЖИТЬ"
	btn.position = Vector2((panel.size.x - 330.0) * 0.5, panel.size.y - 94.0)
	btn.size = Vector2(330, 58)
	btn.add_theme_font_size_override("font_size", 16)
	_game._style_clean_gothic_button(btn, Color("b48de8"))
	btn.pressed.connect(func() -> void:
		overlay.hide()
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if start_battle:
			overlay.queue_free()
			_game._start_event_battle_after_result()
		else:
			_game._finish_encounter_to_map(overlay))
	panel.add_child(btn)

func _show_companion_event(npc: String, overlay: Control) -> void:
	# Полноценный диалог знакомства: имя и портрет видны сразу,
	# реплики листаются отдельно, варианты действий появляются после истории.
	# Escape safely completes the encounter instead of removing the dialog and leaving busy=true.
	_bind_room_escape_action(overlay, true)
	if not _game.NPC_DEFS.has(npc):
		_game._finish_encounter_to_map(overlay)
		return

	var def: Dictionary = _game.NPC_DEFS[npc]
	var dialog_lines: Array = def.get("dialogs", [])
	if dialog_lines.is_empty():
		dialog_lines = ["Путник молча смотрит на тебя."]

	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game._add_scene_backdrop(overlay, _game.EVENT_RUINS_ART, 0.68)
	var portrait_texture = _game._load_pixel_png(str(_game.COMPANION_SPRITES.get(npc, "")))
	if portrait_texture != null:
		var portrait = Sprite2D.new()
		portrait.texture = portrait_texture
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.scale = Vector2(0.20, 0.20)
		portrait.position = Vector2(_game.VW / 2.0, _game.VH * 0.19)
		overlay.add_child(portrait)

	var name_label = Label.new()
	name_label.text = "%s  ·  %s" % [npc, str(def.get("title", "Спутник"))]
	name_label.position = Vector2(_game.VW / 2.0 - 340, _game.VH * 0.37)
	name_label.size = Vector2(680, 38)
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay.add_child(name_label)

	var dialogue_label = Label.new()
	dialogue_label.text = str(dialog_lines[0])
	dialogue_label.position = Vector2(_game.VW / 2.0 - 340, _game.VH * 0.42)
	dialogue_label.size = Vector2(680, _game.VH * 0.12)
	dialogue_label.add_theme_font_size_override("font_size", 16)
	dialogue_label.add_theme_color_override("font_color", Color(0.93, 0.92, 1.0))
	dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.clip_text = false
	overlay.add_child(dialogue_label)

	var q: Dictionary = _game.NPC_QUESTS.get(npc, {"name":"Знакомство", "desc":"Помоги спутнику на пути"})
	var qid = "cq_" + npc
	var skill = Label.new()
	skill.text = "Умение: %s\nЗадание: %s — %s" % [str(def.get("desc", "Помогает в пути")), str(q.get("name", "Знакомство")), str(q.get("desc", ""))]
	skill.position = Vector2(_game.VW / 2.0 - 330, _game.VH * 0.56)
	skill.size = Vector2(660, 62)
	skill.add_theme_font_size_override("font_size", 14)
	skill.add_theme_color_override("font_color", Color(0.7, 1.0, 0.9))
	skill.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	skill.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	overlay.add_child(skill)

	var recruit = Button.new()
	recruit.text = "Взять в отряд · спутник + квест"
	recruit.position = Vector2(_game.VW / 2.0 - 310, _game.VH * 0.70)
	recruit.size = Vector2(300, 58)
	recruit.add_theme_font_size_override("font_size", 15)
	_game.style_button(recruit, Color("5ec27a"))
	recruit.disabled = _game.companions.has(npc) or _game.companions.size() >= 5
	recruit.visible = false
	recruit.pressed.connect(func() -> void:
		if _game.companions.has(npc) or _game.companions.size() >= 5:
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
		if not _game.companion_quests_done.get(npc, false):
			_game.active_quests[qid] = {"progress":0,"done":false}
			_game.available_quests.erase(qid)
			_game._earn_quest_slot()
		_game.player_hp = mini(_game.player_max_hp, _game.player_hp + 5)
		_game.gold += 5
		if _game.potions.size() < _game.MAX_POTIONS:
			_game.potions.append("Эликсир второй жизни")
		_game.check_quests()
		_game.refresh_companions_visual()
		_game._finish_encounter_to_map(overlay))
	overlay.add_child(recruit)

	var gift = Button.new()
	gift.text = "Поблагодарить · +8 монет и зелье"
	gift.position = Vector2(_game.VW / 2.0 + 10, _game.VH * 0.70)
	gift.size = Vector2(300, 58)
	gift.add_theme_font_size_override("font_size", 15)
	_game.style_button(gift, Color("d8a83a"))
	gift.visible = false
	gift.pressed.connect(func() -> void:
		_game.gold += 8
		if _game.potions.size() < _game.MAX_POTIONS:
			_game.potions.append("Ядовитая склянка")
		_game.quest_counters["events_done"] = int(_game.quest_counters.get("events_done", 0)) + 1
		_game.check_quests()
		_game._finish_encounter_to_map(overlay))
	overlay.add_child(gift)

	var finish_btn = Button.new()
	finish_btn.text = "Завершить встречу без награды"
	finish_btn.position = Vector2(_game.VW / 2.0 - 120, _game.VH * 0.84)
	finish_btn.size = Vector2(240, 46)
	finish_btn.add_theme_font_size_override("font_size", 14)
	_game.style_button(finish_btn, Color("68708b"))
	finish_btn.visible = false
	finish_btn.pressed.connect(func() -> void:
		_game.quest_counters["events_done"] = int(_game.quest_counters.get("events_done", 0)) + 1
		_game.check_quests()
		_game._finish_encounter_to_map(overlay))
	overlay.add_child(finish_btn)

	var next_btn = Button.new()
	next_btn.text = "Дальше · 1/%d" % dialog_lines.size()
	next_btn.position = Vector2(_game.VW / 2.0 - 120, _game.VH * 0.84)
	next_btn.size = Vector2(240, 46)
	next_btn.add_theme_font_size_override("font_size", 17)
	_game.style_button(next_btn, Color("6a6a9a"))
	next_btn.set_meta("line_index", 0)
	next_btn.pressed.connect(func() -> void:
		var current_line = int(next_btn.get_meta("line_index", 0)) + 1
		if current_line < dialog_lines.size():
			next_btn.set_meta("line_index", current_line)
			dialogue_label.text = str(dialog_lines[current_line])
			next_btn.text = "Дальше · %d/%d" % [current_line + 1, dialog_lines.size()]
		else:
			next_btn.visible = false
			recruit.visible = true
			gift.visible = true
			finish_btn.visible = true
			skill.visible = true)
	overlay.add_child(next_btn)
	# До окончания реплик игрок не видит кнопки выбора и случайно не пропускает знакомство.
	skill.visible = false

func _roll_chest_equipment(excluded: Array = []) -> String:
	var roll = randf() * 100.0
	var rarity = "common"
	if roll < 54.0:
		rarity = "common"
	elif roll < 82.0:
		rarity = "rare"
	elif roll < 96.0:
		rarity = "epic"
	else:
		rarity = "legendary"
	var candidates: Array[String] = []
	for item_name in _game.EQUIP_DEFS.keys():
		var item_def: Dictionary = _game.EQUIP_DEFS[item_name]
		if bool(item_def.get("cursed", false)): continue
		if str(item_def.get("rarity", "common")) != rarity: continue
		if excluded.has(str(item_name)): continue
		candidates.append(str(item_name))
	# Если в конкретной версии игры для редкости не хватает предметов, спускаемся на ступень ниже.
	if candidates.is_empty():
		var fallback_order = ["epic", "rare", "common", "legendary"]
		for fallback in fallback_order:
			for item_name in _game.EQUIP_DEFS.keys():
				var item_def: Dictionary = _game.EQUIP_DEFS[item_name]
				if bool(item_def.get("cursed", false)): continue
				if str(item_def.get("rarity", "common")) != fallback: continue
				if excluded.has(str(item_name)): continue
				candidates.append(str(item_name))
			if not candidates.is_empty(): break
	if candidates.is_empty(): return "Меч бродяги"
	return candidates[randi() % candidates.size()]

func _build_chest_equipment_card(item_name: String, overlay: Control, card_size: Vector2) -> Button:
	var item_def: Dictionary = _game.EQUIP_DEFS.get(item_name, {})
	var rarity = str(item_def.get("rarity", "common"))
	var slot = str(item_def.get("slot", "weapon"))
	var accent: Color = _game.RARITY_COLORS.get(rarity, Color("b8a7d8"))
	var btn = Button.new()
	btn.name = "ChestEquipment_%s" % item_name
	btn.text = ""
	btn.size = card_size
	btn.custom_minimum_size = card_size
	btn.clip_contents = true
	_game.style_button(btn, accent, false)
	var base = StyleBoxFlat.new()
	base.bg_color = Color("100d1b", 0.97)
	base.border_color = accent.darkened(0.12)
	base.set_border_width_all(1)
	base.set_corner_radius_all(8)
	btn.add_theme_stylebox_override("normal", base)
	var hover = base.duplicate() as StyleBoxFlat
	hover.bg_color = Color("241a32", 0.99)
	hover.border_color = accent.lightened(0.24)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", base)
	var art = TextureRect.new()
	art.name = "ChestRewardArt"
	# Keep reward art inside the transparent aperture of the rarity frame.
	# The old 92x92 image starting at y=10 crossed the top inner ornament;
	# the outer Button clip could not constrain it to the frame's inner opening.
	const REWARD_ART_SIZE := 64.0
	art.position = Vector2((card_size.x - REWARD_ART_SIZE) * 0.5, 32.0)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.texture = _game._fit_ui_icon_texture(_game._equipment_art_texture(item_name, slot), Vector2i(60, 60))
	art.size = Vector2(REWARD_ART_SIZE, REWARD_ART_SIZE)
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(art)
	var name_label = Label.new()
	name_label.text = item_name
	name_label.position = Vector2(8, 106)
	name_label.size = Vector2(card_size.x - 16.0, 42)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.clip_text = true
	name_label.add_theme_font_size_override("font_size", 14 if item_name.length() < 18 else 12)
	name_label.add_theme_color_override("font_color", Color("fff0d7"))
	name_label.add_theme_color_override("font_outline_color", Color("090710"))
	name_label.add_theme_constant_override("outline_size", 3)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(name_label)
	var rarity_label = Label.new()
	rarity_label.text = str(_game.RARITY_NAMES.get(rarity, rarity)).to_upper()
	rarity_label.position = Vector2(8, 150)
	rarity_label.size = Vector2(card_size.x - 16.0, 20)
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_label.add_theme_font_size_override("font_size", 12)
	rarity_label.add_theme_color_override("font_color", accent)
	rarity_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(rarity_label)
	var desc_scroll = ScrollContainer.new()
	desc_scroll.name = "ChestEquipmentDescriptionScroll"
	desc_scroll.position = Vector2(12, 170)
	desc_scroll.size = Vector2(card_size.x - 24.0, card_size.y - 302.0)
	desc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desc_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	desc_scroll.clip_contents = true
	desc_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	desc_scroll.tooltip_text = "Прокрути, чтобы прочитать полный эффект"
	btn.add_child(desc_scroll)
	var desc_label = Label.new()
	desc_label.text = "ДАЁТ: " + str(item_def.get("desc", ""))
	desc_label.custom_minimum_size = Vector2(card_size.x - 38.0, 0)
	desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_label.clip_text = false
	desc_label.add_theme_font_size_override("font_size", 14)
	desc_label.add_theme_color_override("font_color", Color("e4dbe8"))
	desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_scroll.add_child(desc_label)
	var info_divider = ColorRect.new()
	info_divider.position = Vector2(26, card_size.y - 128.0)
	info_divider.size = Vector2(card_size.x - 52.0, 1)
	info_divider.color = Color(accent.r, accent.g, accent.b, 0.36)
	info_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(info_divider)
	var slot_lbl = Label.new()
	slot_lbl.text = "СЛОТ · %s" % str(_game.EQUIP_SLOT_NAMES.get(slot, "Снаряжение"))
	slot_lbl.position = Vector2(8, card_size.y - 26.0)
	slot_lbl.size = Vector2(card_size.x - 16.0, 18)
	slot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot_lbl.add_theme_font_size_override("font_size", 11)
	slot_lbl.add_theme_color_override("font_color", Color("d5c6e8"))
	slot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(slot_lbl)
	var equipped_name = str(_game.equipment.get(slot, ""))
	var chest_compare_clip = Control.new()
	chest_compare_clip.name = "ChestEquipmentCompare"
	chest_compare_clip.position = Vector2(16, card_size.y - 124.0)
	chest_compare_clip.size = Vector2(card_size.x - 32.0, 94)
	chest_compare_clip.clip_contents = true
	chest_compare_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chest_compare_clip.add_child(build_compare_box(item_name, card_size.x - 32.0, 12))
	btn.add_child(chest_compare_clip)
	_game._add_runi_card_frame(btn, accent, rarity)
	btn.tooltip_text = "%s\nРедкость: %s\nСлот: %s\nДАЁТ: %s\nНадето сейчас: %s" % [item_name, _game.RARITY_NAMES.get(rarity, rarity), _game.EQUIP_SLOT_NAMES.get(slot, slot), item_def.get("desc", ""), equipped_name if equipped_name != "" else "пусто"]
	btn.pressed.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		_game.put_on(item_name)
		_game.show_map())
	return btn

func show_chest_room() -> void:
	_game.busy = true
	if _game.end_btn: _game.end_btn.disabled = true
	_game.play_sfx(_game.sfx_chest)
	_game.quest_counters["chests"] = int(_game.quest_counters.get("chests", 0)) + 1
	_game._earn_quest_slot()
	var overlay = ColorRect.new()
	overlay.name = "EquipmentChestRewardModal"
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 180
	overlay.z_as_relative = false
	_game.add_child(overlay)
	_game.settings_panel = overlay
	overlay.tree_exiting.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null)
	_bind_room_escape_action(overlay)
	_game._add_scene_backdrop(overlay, _game.CUSTOM_CHEST_BACKGROUND_ART, 0.25)
	var amb_chest = _game._architecture_modules.get("ambient_fx")
	if amb_chest != null: amb_chest.decorate_chest(overlay)
	var header = Panel.new()
	header.position = Vector2(_game.VW * 0.5 - 300.0, 44.0)
	header.size = Vector2(600.0, 88.0)
	var head_style = StyleBoxFlat.new()
	head_style.bg_color = Color("100b1b", 0.90)
	head_style.border_color = Color("9a75cf", 0.92)
	head_style.set_border_width_all(2)
	head_style.set_corner_radius_all(12)
	header.add_theme_stylebox_override("panel", head_style)
	overlay.add_child(header)
	_game._animate_modal_entrance(header)
	var title = Label.new()
	title.text = "СОКРОВИЩНИЦА ОТКРЫТА"
	title.position = Vector2(16, 8)
	title.size = Vector2(568, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("f2d5a5"))
	title.add_theme_color_override("font_outline_color", Color("100817"))
	title.add_theme_constant_override("outline_size", 3)
	header.add_child(title)
	var hint = Label.new()
	hint.text = "Выбери одно снаряжение. Иногда среди находок скрыта реликвия."
	hint.position = Vector2(18, 46)
	hint.size = Vector2(564, 26)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color("d8c8df"))
	header.add_child(hint)

	# Сундук выдаёт экипировку, а не карты. Вероятности качества указаны в _roll_chest_equipment:
	# обычное 54%, редкое 28%, эпическое 14%, легендарное 4%.
	# Реликвия сохраняет прежний отдельный шанс 20% и занимает один из трёх слотов награды.
	var chest_has_relic = false
	var chest_relic_name = ""
	if randf() < 0.20:
		var relic_pool: Array[String] = []
		for relic_name in _game.RELICS:
			if not relic_name in _game.relics and _game._architecture_modules["hall"].relic_open(str(relic_name)): relic_pool.append(str(relic_name))
		if not relic_pool.is_empty():
			chest_has_relic = true
			chest_relic_name = relic_pool[randi() % relic_pool.size()]
	var reward_count = 2 if chest_has_relic else 3
	var equipment_picks: Array[String] = []
	for pick_index in range(reward_count):
		var rolled = _game._roll_chest_equipment(equipment_picks)
		var retry = 0
		while equipment_picks.has(rolled) and retry < 20:
			rolled = _game._roll_chest_equipment(equipment_picks)
			retry += 1
		equipment_picks.append(rolled)

	var card_width = 238.0
	var card_height = 352.0
	var gap = 20.0
	var total_cards = reward_count + (1 if chest_has_relic else 0)
	var row_width = total_cards * card_width + (total_cards - 1) * gap
	var start_x = (_game.VW - row_width) * 0.5
	var row_y = _game.VH * 0.57 - card_height * 0.5
	var tray = Panel.new()
	tray.name = "ChestGearRewardTray"
	tray.position = Vector2(start_x - 18.0, row_y - 10.0)
	tray.size = Vector2(row_width + 36.0, card_height + 20.0)
	var tray_style = StyleBoxFlat.new()
	tray_style.bg_color = Color("0c0918", 0.72)
	tray_style.border_color = Color("71558f", 0.70)
	tray_style.set_border_width_all(2)
	tray_style.set_corner_radius_all(14)
	tray.add_theme_stylebox_override("panel", tray_style)
	overlay.add_child(tray)
	tray.modulate.a = 0.0
	var vault := TextureRect.new()
	vault.texture = preload("res://assets/ember/closed.png")
	vault.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vault.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vault.size = Vector2(310,230)
	vault.pivot_offset = vault.size * 0.5
	vault.position = overlay.size*0.5 - vault.pivot_offset
	vault.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(vault)
	var opening := vault.create_tween()
	opening.tween_property(vault,"scale",Vector2(1.08,0.92),0.24)
	opening.tween_callback(func(): vault.texture = preload("res://assets/ember/open.png"))
	opening.tween_property(vault,"scale",Vector2.ONE,0.14).set_trans(Tween.TRANS_BACK)
	opening.tween_property(vault,"position:y",float(_game.VH)-220.0,0.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	opening.parallel().tween_property(vault,"scale",Vector2.ONE*0.54,0.48)
	opening.parallel().tween_property(tray,"modulate:a",1.0,0.42)
	var flight := func(btn: Button, slot: int) -> void:
		var end_pos := btn.position
		btn.pivot_offset = btn.size/2
		btn.position = overlay.size * 0.5 - btn.pivot_offset
		btn.scale = Vector2.ONE*0.09
		btn.modulate.a = 0
		btn.rotation = (slot-1)*0.28
		btn.disabled = true
		var fly := btn.create_tween()
		fly.tween_interval(0.35+slot*0.09)
		fly.tween_property(btn,"modulate:a",1.0,0.14)
		fly.parallel().tween_property(btn,"scale",Vector2.ONE,0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(btn,"rotation",0.0,0.42)
		fly.parallel().tween_property(btn,"position",end_pos-Vector2(0,54),0.27).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fly.tween_property(btn,"position",end_pos,0.16)
		fly.tween_callback(func(): btn.disabled = false)
	for i in range(equipment_picks.size()):
		var gear_card = _game._build_chest_equipment_card(equipment_picks[i], overlay, Vector2(card_width, card_height))
		gear_card.position = Vector2(start_x + float(i) * (card_width + gap), row_y)
		overlay.add_child(gear_card)
		flight.call(gear_card,i)

	if chest_has_relic:
		var relic_card = Button.new()
		relic_card.name = "ChestRelicReward"
		relic_card.text = ""
		relic_card.size = Vector2(card_width, card_height)
		relic_card.custom_minimum_size = relic_card.size
		relic_card.clip_contents = true
		var relic_rarity = str(_game.RELICS[chest_relic_name].get("rarity", "rare"))
		var relic_color: Color = _game.RARITY_COLORS.get(relic_rarity, Color("c45adf"))
		_game.style_button(relic_card, relic_color, false)
		var relic_style = StyleBoxFlat.new()
		relic_style.bg_color = Color("100d1b", 0.96)
		relic_style.border_color = relic_color
		relic_style.set_border_width_all(2)
		relic_style.set_corner_radius_all(9)
		relic_card.add_theme_stylebox_override("normal", relic_style)
		var art = TextureRect.new()
		art.name = "ChestRewardArt"
		# Match equipment rewards: the relic illustration must stay within the
		# inner opening and not overlap the rarity frame's upper ornament.
		const RELIC_REWARD_ART_SIZE := 64.0
		art.position = Vector2((card_width - RELIC_REWARD_ART_SIZE) * 0.5, 32.0)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.texture = _game._fit_ui_icon_texture(_game._relic_art_texture(chest_relic_name, relic_rarity), Vector2i(60, 60))
		art.size = Vector2(RELIC_REWARD_ART_SIZE, RELIC_REWARD_ART_SIZE)
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relic_card.add_child(art)
		var seen_relics: Array = _game.meta.get("relics_seen", [])
		var known: bool = seen_relics.has(chest_relic_name)
		var rn = Label.new()
		rn.text = chest_relic_name if known else "Неизвестная реликвия"
		rn.position = Vector2(8, 106)
		rn.size = Vector2(card_width - 16, 42)
		rn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rn.clip_text = true
		rn.add_theme_font_size_override("font_size", 14)
		rn.add_theme_color_override("font_color", Color("fff0d2"))
		rn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relic_card.add_child(rn)
		var rd = Label.new()
		rd.text = str(_game.RELICS[chest_relic_name].get("desc", "Свойства можно изучить в архиве.")) if known else "Свойства скрыты. Прими находку, чтобы изучить её в архиве."
		rd.position = Vector2(14, 176)
		rd.size = Vector2(card_width - 28, 118)
		rd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rd.clip_text = true
		rd.add_theme_font_size_override("font_size", 12)
		rd.add_theme_color_override("font_color", Color("e6deed"))
		rd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		relic_card.add_child(rd)
		_game._add_runi_card_frame(relic_card, relic_color, relic_rarity)
		relic_card.tooltip_text = "Реликвия: %s\n%s" % [chest_relic_name, str(_game.RELICS[chest_relic_name].get("desc", ""))]
		relic_card.position = Vector2(start_x + float(reward_count) * (card_width + gap), row_y)
		relic_card.pressed.connect(func() -> void:
			if _game.settings_panel == overlay: _game.settings_panel = null
			overlay.queue_free()
			_game._show_relic_acquired(chest_relic_name))
		overlay.add_child(relic_card)
		flight.call(relic_card,reward_count)
		var refuse = Button.new()
		refuse.text = "Отказаться от реликвии"
		refuse.position = Vector2(relic_card.position.x, row_y + card_height + 4.0)
		refuse.size = Vector2(card_width, 28)
		refuse.add_theme_font_size_override("font_size", 10)
		_game.style_button(refuse, Color("8d5260"))
		refuse.pressed.connect(func() -> void:
			relic_card.hide()
			refuse.hide())
		overlay.add_child(refuse)

	var heal_btn = Button.new()
	heal_btn.text = "ВОССТАНОВИТЬ 10 HP"
	heal_btn.position = Vector2(_game.VW * 0.5 - 140.0, _game.VH - 78.0)
	heal_btn.size = Vector2(280, 42)
	heal_btn.add_theme_font_size_override("font_size", 14)
	_game.style_button(heal_btn, Color("5ec27a"))
	heal_btn.pressed.connect(func() -> void:
		_game.player_hp = mini(_game.player_hp + 10, _game.player_max_hp)
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		_game.save_run_file()
		_game.show_map())
	overlay.add_child(heal_btn)

func roll_loot_card() -> String:
	var pool: Array = []
	for k in _game.CARDS:
		if _game.CARDS[k].get("curse", false): continue
		if not _game._card_allowed_for_selected_heritage(str(k)): continue
		var r = str(_game.CARDS[k].get("rarity", "common"))
		if r == "common" or (r == "rare" and randf() < 0.5) or (r == "epic" and randf() < 0.15):
			pool.append(k)
	if pool.is_empty(): pool = ["Удар"]
	return str(pool[randi() % pool.size()])
func _show_curse_removal_chooser(return_to_shop: bool = false) -> void:
	var curse_names: Array[String] = []
	# Между боями проклятая карта может находиться в любой стопке.
	for pile in [_game.deck, _game.discard, _game.hand, _game.exhaust_pile]:
		for card_name in pile:
			if _game.CARDS.has(card_name) and bool(_game.CARDS[card_name].get("curse", false)):
				if not curse_names.has(str(card_name)): curse_names.append(str(card_name))
	if curse_names.is_empty():
		_game._show_dialogue("В колоде нет проклятий, которые можно удалить.", 2.5, Color("9bd8aa"))
		if return_to_shop: _game.show_shop_room(true)
		else: _game.show_map()
		return
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0.01, 0.01, 0.03, 0.94)
	_game.add_child(overlay)
	if _game.busy:
		if return_to_shop:
			overlay.set_meta("escape_action", Callable(self, "_escape_curse_removal").bind(overlay, true))
			_game.settings_panel = overlay
			overlay.tree_exiting.connect(func() -> void:
				if _game.settings_panel == overlay: _game.settings_panel = null)
		else:
			_bind_room_escape_action(overlay, true)
	# V85: проклятия показываются НАСТОЯЩИМИ картами (рамка, арт, текст эффекта),
	# чтобы было видно, что именно удаляется. Под картой — число копий в колоде.
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 200
	overlay.z_as_relative = false
	_game._add_scene_backdrop(overlay, _game.CAMPFIRE_REFUGE_ART if not return_to_shop else _game.SHOP_BACKGROUND_ART, 0.80)
	RuniKit.ribbon(overlay, "ОЧИЩЕНИЕ КОЛОДЫ", float(_game.VW) * 0.5, 70.0, 460.0, RuniKit.GOLD_LIGHT, 22)
	overlay.add_child(RuniKit.label("Выбери проклятие — одна копия этой карты навсегда уйдёт из колоды.", Vector2(float(_game.VW) * 0.5 - 600.0, 126.0), Vector2(1200, 30), 18, RuniKit.VIOLET_LIGHT, HORIZONTAL_ALIGNMENT_CENTER, false))
	var copies: Dictionary = {}
	for pile2 in [_game.deck, _game.discard, _game.hand, _game.exhaust_pile]:
		for cn in pile2:
			if curse_names.has(str(cn)):
				copies[str(cn)] = int(copies.get(str(cn), 0)) + 1
	var per_row: int = mini(5, curse_names.size())
	var rows: int = int(ceil(float(curse_names.size()) / float(per_row)))
	var cw: float = 200.0 if rows <= 1 else 170.0
	var ch: float = cw * 1.4
	var gap: float = 34.0
	var row_h: float = ch + 64.0
	var top: float = 190.0 if rows <= 1 else 172.0
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.size = Vector2(_game.VW, row_h * float(rows))
	holder.position = Vector2(0, top)
	if rows > 2:
		var sc := ScrollContainer.new()
		sc.position = Vector2(0, top)
		sc.size = Vector2(_game.VW, float(_game.VH) - top - 150.0)
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		overlay.add_child(sc)
		holder.position = Vector2.ZERO
		holder.custom_minimum_size = holder.size
		sc.add_child(holder)
	else:
		overlay.add_child(holder)
	for i in range(curse_names.size()):
		var curse_name: String = curse_names[i]
		var r: int = int(i / per_row)
		var in_row: int = mini(per_row, curse_names.size() - r * per_row)
		var row_w: float = float(in_row) * cw + float(in_row - 1) * gap
		var cx: float = (float(_game.VW) - row_w) * 0.5 + float(i % per_row) * (cw + gap)
		var cy: float = float(r) * row_h
		var card_btn: Button = _game.make_card_frame(_game.card_info(curse_name), curse_name, false, Vector2(cw, ch))
		card_btn.name = "CurseRemoveCard%d" % i
		card_btn.position = Vector2(cx, cy)
		card_btn.tooltip_text = "%s\n%s\n\nНажми, чтобы удалить одну копию." % [curse_name, str(_game.CARDS[curse_name].get("desc", ""))]
		holder.add_child(card_btn)
		_game._pack_reveal(card_btn, 0.05 + 0.06 * float(i))
		var n_copies: int = int(copies.get(curse_name, 1))
		holder.add_child(RuniKit.label(("В колоде: %d шт." % n_copies) if n_copies > 1 else "В колоде: 1 шт.", Vector2(cx - 10.0, cy + ch + 6.0), Vector2(cw + 20.0, 22), 14, Color("e0a6c8"), HORIZONTAL_ALIGNMENT_CENTER, false))
		var del_btn := Button.new()
		del_btn.text = "УДАЛИТЬ"
		del_btn.position = Vector2(cx + cw * 0.5 - 70.0, cy + ch + 30.0)
		del_btn.size = Vector2(140, 30)
		del_btn.add_theme_font_size_override("font_size", 13)
		_game._style_clean_gothic_button(del_btn, Color("c26a8a"))
		holder.add_child(del_btn)
		var do_remove := func() -> void:
			if overlay.has_meta("curse_removed"):
				return
			# За один визит удаляется ровно одна физическая карта.
			var removed_one = false
			for pile in [_game.deck, _game.discard, _game.hand, _game.exhaust_pile]:
				if not removed_one and pile.has(curse_name):
					pile.erase(curse_name)
					removed_one = true
					break
			if not removed_one:
				_game._show_dialogue("Эта карта уже не находится в колоде.", 2.0, Color("e8bd7d"))
				return
			overlay.set_meta("curse_removed", true)
			_game.quest_counters["curses_removed"] = int(_game.quest_counters.get("curses_removed", 0)) + 1
			_game._show_dialogue("Проклятие «%s» сгорело в пламени." % curse_name, 2.4, Color("9bd8aa"))
			# Карта сгорает: вспышка и растворение, затем возврат.
			card_btn.pivot_offset = card_btn.size * 0.5
			var tw: Tween = card_btn.create_tween()
			tw.set_parallel(true)
			tw.tween_property(card_btn, "modulate", Color(2.2, 1.4, 0.6, 0.0), 0.45)
			tw.tween_property(card_btn, "scale", Vector2(0.75, 0.75), 0.45)
			tw.tween_property(card_btn, "position:y", card_btn.position.y - 40.0, 0.45)
			tw.chain().tween_callback(func() -> void:
				if is_instance_valid(overlay):
					overlay.queue_free()
				_game.save_run_file()
				if return_to_shop: _game.show_shop_room(true)
				else: _game.show_map())
		card_btn.pressed.connect(do_remove)
		del_btn.pressed.connect(do_remove)
	var cancel = Button.new()
	cancel.text = "НЕ УДАЛЯТЬ"
	cancel.position = Vector2(_game.VW * 0.5 - 140, float(_game.VH) - 110.0)
	cancel.size = Vector2(280, 52)
	cancel.add_theme_font_size_override("font_size", 17)
	_game._style_clean_gothic_button(cancel, Color("8d86a6"))
	cancel.pressed.connect(func() -> void:
		overlay.queue_free()
		if return_to_shop: _game.show_shop_room(true)
		else: _game.show_map())
	overlay.add_child(cancel)

func _make_campfire_action_button(parent: Control, pos: Vector2, button_size: Vector2, title_text: String, description: String, icon_texture: Texture2D, accent: Color, disabled: bool = false) -> Button:
	var btn = Button.new()
	btn.position = pos
	btn.size = button_size
	btn.custom_minimum_size = button_size
	btn.text = ""
	btn.clip_contents = true
	btn.disabled = disabled
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	# Оформление как у окон игры: «бархатная» поверхность, золотая кромка, пиксельные уголки.
	btn.clip_contents = false
	var dim: float = 0.45 if disabled else 1.0
	var gold := Color("e0bd79")
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var sb := RuniKit.surface(Color(0.040, 0.030, 0.075, 0.94), gold, 8, 2)
		sb.shadow_size = 6
		sb.shadow_offset = Vector2(0, 3)
		sb.border_color = Color(gold.r, gold.g, gold.b, 0.55 * dim)
		if state == "hover" or state == "focus":
			sb.bg_color = Color(accent.r * 0.16 + 0.06, accent.g * 0.14 + 0.045, accent.b * 0.18 + 0.10, 0.98)
			sb.border_color = Color(1.0, 0.86, 0.52, 1.0)
			sb.set_border_width_all(3)
			sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.45)
			sb.shadow_size = 16
			sb.shadow_offset = Vector2.ZERO
		elif state == "pressed":
			sb.bg_color = Color(accent.r * 0.28, accent.g * 0.24, accent.b * 0.30, 0.98)
		elif state == "disabled":
			sb.bg_color = Color(0.045, 0.040, 0.065, 0.82)
			sb.border_color = Color(0.40, 0.37, 0.48, 0.50)
		btn.add_theme_stylebox_override(state, sb)
	# уголки и цветная метка действия слева
	var corner_tl: Texture2D = RuniKit.CORNER_GOLD_TL
	var corner_tr: Texture2D = RuniKit.CORNER_GOLD_TR
	var cs: float = 34.0
	var corners: Array = []
	corners.append(RuniKit._tex_rect(corner_tl, Vector2(-3, -3), Vector2(cs, cs)))
	corners.append(RuniKit._tex_rect(corner_tr, Vector2(button_size.x - cs + 3.0, -3), Vector2(cs, cs)))
	corners.append(RuniKit._tex_rect(corner_tl, Vector2(-3, button_size.y - cs + 3.0), Vector2(cs, cs), true))
	corners.append(RuniKit._tex_rect(corner_tr, Vector2(button_size.x - cs + 3.0, button_size.y - cs + 3.0), Vector2(cs, cs), true))
	for c in corners:
		(c as Control).modulate = Color(1, 1, 1, 0.55 if disabled else 0.95)
		btn.add_child(c)
	var mark := ColorRect.new()
	mark.position = Vector2(8, 10)
	mark.size = Vector2(3, button_size.y - 20.0)
	mark.color = Color(accent.r, accent.g, accent.b, 0.85 * dim)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(mark)
	if not disabled:
		btn.mouse_entered.connect(func() -> void:
			for c in corners:
				(c as Control).modulate = Color(1.25, 1.15, 0.9, 1.0))
		btn.mouse_exited.connect(func() -> void:
			for c in corners:
				(c as Control).modulate = Color(1, 1, 1, 0.95))
	if icon_texture != null:
		var ring := Panel.new()
		ring.position = Vector2(16, (button_size.y - 56.0) * 0.5)
		ring.size = Vector2(56, 56)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rs := StyleBoxFlat.new()
		rs.bg_color = Color(accent.r * 0.18, accent.g * 0.18, accent.b * 0.18, 0.9)
		rs.border_color = Color(accent.r, accent.g, accent.b, 0.55 * dim)
		rs.set_border_width_all(1)
		rs.set_corner_radius_all(28)
		ring.add_theme_stylebox_override("panel", rs)
		btn.add_child(ring)
		var icon = TextureRect.new()
		icon.position = Vector2(4, 4)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.texture = icon_texture
		icon.size = Vector2(48, 48)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.modulate = Color(0.55, 0.57, 0.66, 1.0) if disabled else Color.WHITE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_child(icon)
	var heading = Label.new()
	heading.text = title_text
	heading.position = Vector2(88, 10)
	heading.size = Vector2(button_size.x - 102.0, 28)
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.clip_text = true
	heading.add_theme_font_override("font", CAMP_LETTERS)
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color("ffe5ab") if not disabled else Color("8d86a6"))
	heading.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.07))
	heading.add_theme_constant_override("outline_size", 3)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(heading)
	var detail = Label.new()
	detail.text = description
	detail.position = Vector2(88, 38)
	detail.size = Vector2(button_size.x - 102.0, button_size.y - 44.0)
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.clip_text = true
	detail.add_theme_font_size_override("font_size", 12)
	detail.add_theme_color_override("font_color", Color("cfc8e2") if not disabled else Color("6f6a85"))
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(detail)
	if parent != null:
		parent.add_child(btn)
	return btn

func show_rest_room() -> void:
	_game.busy = true
	if _game.end_btn: _game.end_btn.disabled = true
	_game.switch_music("calm")
	_game.play_sfx(_game.sfx_heal)
	_game._start_campfire_ambience()
	var overlay = ColorRect.new()
	overlay.size = Vector2(_game.VW, _game.VH)
	overlay.color = Color(0, 0, 0, 0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_game.add_child(overlay)
	_bind_room_escape_action(overlay, true)
	_game._add_scene_backdrop(overlay, _game.CAMPFIRE_REFUGE_ART, 0.68)
	# V85: искры, дым и тёплое мерцание костра (сразу над фоном, под текстом и кнопками).
	var amb_fx = _game._architecture_modules.get("ambient_fx")
	if amb_fx != null: amb_fx.decorate_campfire(overlay)

	# Title and vitals float over the camp artwork; the fire remains the visual centre.
	var title = Label.new()
	title.text = "ПРИВАЛ У КОСТРА"
	title.position = Vector2(54, 54)
	title.size = Vector2(520, 48)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("f2d5a0"))
	title.add_theme_color_override("font_outline_color", Color("080914"))
	title.add_theme_constant_override("outline_size", 5)
	overlay.add_child(title)
	var subtitle = Label.new()
	subtitle.text = "Тишина перед следующим испытанием"
	subtitle.position = Vector2(58, 105)
	subtitle.size = Vector2(480, 28)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("e0d4ed"))
	subtitle.add_theme_color_override("font_outline_color", Color("080914"))
	subtitle.add_theme_constant_override("outline_size", 3)
	overlay.add_child(subtitle)
	var status = Label.new()
	status.text = "ЗДОРОВЬЕ  %d / %d     ЭНЕРГИЯ  %d / %d" % [_game.player_hp, _game.player_max_hp, _game.max_energy, _game.max_energy]
	status.position = Vector2(1370, 34)
	status.size = Vector2(500, 32)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", Color("f0d28b"))
	status.add_theme_color_override("font_outline_color", Color("080914"))
	status.add_theme_constant_override("outline_size", 3)
	overlay.add_child(status)

	var camp_heal = _game._architecture_modules["hall"].rest_mod(maxi(10, int(ceil(float(_game.player_max_hp) * 0.30))))
	var rest_icon: Texture2D = _game.CAMP_ACTION_ICONS["rest"]
	var meditate_icon: Texture2D = _game.CAMP_ACTION_ICONS["meditate"]
	var forge_icon: Texture2D = _game.CAMP_ACTION_ICONS["forge"]
	var cleanse_icon: Texture2D = _game.CAMP_ACTION_ICONS["cleanse"]
	var button_x = 50.0
	var button_w = 400.0
	var button_h = 84.0
	var button_gap = 12.0
	var first_y = 250.0
	var gift_icon: Texture2D = _game.CAMP_ACTION_ICONS.get("gift", rest_icon)
	var revive_icon: Texture2D = _game.CAMP_ACTION_ICONS.get("revive", rest_icon)
	var leave_icon: Texture2D = _game.CAMP_ACTION_ICONS.get("leave", null)

	var hp_btn = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y), Vector2(button_w, button_h), "ОТДОХНУТЬ", "+%d HP · восстановить 30%% здоровья" % camp_heal, rest_icon, Color("64bf82"), _game.player_hp >= _game.player_max_hp)
	hp_btn.pressed.connect(func() -> void:
		_game.player_hp = mini(_game.player_hp + camp_heal, _game.player_max_hp)
		_game.quest_counters["heal_total"] = int(_game.quest_counters.get("heal_total", 0)) + camp_heal
		_game._finish_encounter_to_map(overlay))

	var en_btn = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y + (button_h + button_gap)), Vector2(button_w, button_h), "МЕДИТАЦИЯ", "+1 к максимальной энергии · максимум 10", meditate_icon, Color("d5a74e"), _game.max_energy >= 10)
	en_btn.pressed.connect(func() -> void:
		_game.max_energy = mini(_game.max_energy + 1, 10)
		_game._finish_encounter_to_map(overlay))

	var up_btn = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y + 2.0 * (button_h + button_gap)), Vector2(button_w, button_h), "КОВКА", "Улучши выбранную карту из своей колоды", forge_icon, Color("b47de3"), _game.deck.is_empty())
	up_btn.pressed.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		_game.show_upgrade_chooser()
		if _game.settings_panel != null and is_instance_valid(_game.settings_panel):
			_bind_room_escape_action(_game.settings_panel, true))

	var has_curse = false
	for curse_card in _game.deck:
		if _game.CARDS.has(curse_card) and bool(_game.CARDS[curse_card].get("curse", false)):
			has_curse = true
			break
	var cleanse_btn = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y + 3.0 * (button_h + button_gap)), Vector2(button_w, button_h), "ОЧИЩЕНИЕ", "Удали одно проклятие из колоды", cleanse_icon, Color("c276a5"), not has_curse)
	cleanse_btn.tooltip_text = "В колоде нет проклятий" if not has_curse else "Выбери проклятие для удаления"
	cleanse_btn.pressed.connect(func() -> void:
		if _game.settings_panel == overlay: _game.settings_panel = null
		overlay.queue_free()
		_game._show_curse_removal_chooser())

	# Кооп: павшего напарника можно воскресить за золото, а золотом можно просто поделиться.
	var extra_n := 0
	var coop_cb: Node = NetSession.battle()
	if coop_cb != null and coop_cb.partner_is_fallen():
		var revive_cost: int = coop_cb.revive_cost()
		var revive_btn = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y + float(4 + extra_n) * (button_h + button_gap)), Vector2(button_w, button_h), "ВОСКРЕСИТЬ НАПАРНИКА", "%d Я-коинов · встанет с 10%% здоровья" % revive_cost, revive_icon, Color("7fd6c2"), _game.gold < revive_cost)
		extra_n += 1
		revive_btn.tooltip_text = "Не хватает Я-коинов" if _game.gold < revive_cost else "Напарник вернётся в бой с 10%% здоровья"
		revive_btn.pressed.connect(func() -> void:
			if coop_cb.revive_partner():
				revive_btn.disabled = true
				status.text = "ЗДОРОВЬЕ  %d / %d     ЭНЕРГИЯ  %d / %d" % [_game.player_hp, _game.player_max_hp, _game.max_energy, _game.max_energy])
	var coop_ex: Node = NetSession.extras()
	if coop_ex != null and NetSession.coop_active():
		var gift_cost: int = coop_ex.GIFT_GOLD
		var gift_btn = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y + float(4 + extra_n) * (button_h + button_gap)), Vector2(button_w, button_h), "ПОДЕЛИТЬСЯ ЗОЛОТОМ", "Передать напарнику %d Я-коинов" % gift_cost, gift_icon, Color("f2c53d"), _game.gold < gift_cost)
		extra_n += 1
		gift_btn.tooltip_text = "Не хватает Я-коинов" if _game.gold < gift_cost else "Напарник получит %d Я-коинов" % gift_cost
		gift_btn.pressed.connect(func() -> void:
			if coop_ex.gift_gold() and _game.gold < gift_cost:
				gift_btn.disabled = true)

	var leave = _game._make_campfire_action_button(overlay, Vector2(button_x, first_y + float(4 + extra_n) * (button_h + button_gap) + 6.0), Vector2(button_w, 64.0), "ПОКИНУТЬ ПРИВАЛ", "Вернуться на карту", leave_icon, Color("b48a5c"))
	leave.pressed.connect(func() -> void: _game._finish_encounter_to_map(overlay))
