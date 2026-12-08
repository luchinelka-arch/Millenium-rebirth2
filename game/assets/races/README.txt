ПАКЕТ ПИКСЕЛЬ-АРТА РАС ДЛЯ GODOT

Содержимое:
- 24 PNG-портрета рас/архетипов (128x128, прозрачный фон)
- map/chest.png, map/question.png, map/elite.png, map/battle.png
- race_icons.gd — словарь соответствия всех 100 названий из списка

Установка:
1. Скопируйте папку races в res://assets/ (или измените BASE_PATH в race_icons.gd).
2. Положите race_icons.gd в папку скриптов и добавьте его в проект.
3. Используйте:
   $TextureRect.texture = RaceIcons.get_race_icon(race_name)

Карта:
   load("res://assets/races/map/chest.png")
   load("res://assets/races/map/question.png")
   load("res://assets/races/map/elite.png")
   load("res://assets/races/map/battle.png")

Расы сгруппированы по визуальным архетипам: не каждой записи нужен отдельный рисунок.
