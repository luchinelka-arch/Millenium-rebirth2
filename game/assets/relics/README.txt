РЕЛИКВИИ И ИКОНКИ КАРТЫ

1) Скопируйте папку relics_game_assets в проект как res://assets/relics/ (или измените пути в relic_icons.gd).
2) Подключите relic_icons.gd как глобальный класс/скрипт.
3) Пример: $TextureRect.texture = RelicIcons.get_relic_icon("Сердце бездны")
4) Для карты: $TextureRect.texture = RelicIcons.get_map_icon("chest")
Допустимые имена карты: chest, question, elite, battle.

Все PNG имеют RGBA прозрачность и одинаковые размеры внутри каждой группы.
Иконки реликвий повторно используются для похожих по смыслу предметов.
