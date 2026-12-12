РЕЛИКВИИ И ИКОНКИ КАРТЫ

1) Скопируйте папку relics_game_assets в проект как res://assets/relics/ (или измените пути в relic_icons.gd).
2) Подключите relic_icons.gd как глобальный класс/скрипт.
3) Пример: $TextureRect.texture = RelicIcons.get_relic_icon("Шестерня Фёдора")
4) Для карты: $TextureRect.texture = RelicIcons.get_map_icon("chest")
Допустимые имена карты: chest, question, elite, battle.

Все PNG имеют RGBA прозрачность и одинаковые размеры внутри каждой группы.
V81: у каждой из 41 реликвии своя иконка 160×160 (relic_01…relic_41.png), повторов нет.
Соответствие «название → файл» — в manifest.json и relic_icons.gd (ICON_BY_NAME).
