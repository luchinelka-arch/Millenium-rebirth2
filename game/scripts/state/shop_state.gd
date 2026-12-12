extends RefCounted

## Shop state data model. Contains data only; no scene nodes.

var shop_cards: Array = []

var shop_items: Array = []

## V81: полка зелий обычного магазина.
var shop_potions: Array = []

## V81: ассортимент Тёмного Магазинчика на текущее посещение.
var dark_shop_stock: Dictionary = {}

var shop_heal_bought := false

var shop_quest_bought := false

var shop_reroll_count := 0

var shop_joke_for_visit: Dictionary = {}
