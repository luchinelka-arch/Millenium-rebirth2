# Отчёт архитектурного переноса V55.3

## Источники
- Основа проекта: `Millennium_Rebirth_V55_3_QA_PATCHED.zip`.
- Архитектурный эталон: `Millennium_Rebirth_V51_2_Architecture_FIXED_V3 (1).zip`.
- Проверочный движок: Godot 4.7.2 stable.

## Объём миграции
- Обнаружено методов в монолите V55.3: **437**.
- Реализации V55.3 перенесены в соответствующие модули: **419**.
- V55.3-методов, которых не было в V51.2-архитектурной экстракции и которые поэтому сохранены напрямую на фасаде: **18**.
- Архитектурных файлов V51.2, добавленных в проект: **34**.

Новые методы V55.3:
- `_animate_card_discard_ghost`
- `_animate_card_flight_ghost`
- `_battle_ground_y`
- `_build_battle_floor`
- `_clear_card_click_suppress`
- `_debug_preview_battle`
- `_discard_hand_card`
- `_enemy_text_pos`
- `_handle_card_drop`
- `_make_card_flight_ghost`
- `_on_hand_card_gui_input`
- `_on_hand_card_pressed`
- `_resolve_battle_player_death`
- `_set_enemy_hud_hover`
- `_show_restart_confirmation`
- `_spawn_card_impact_ring`
- `_update_enemy_hover_state`
- `show_companions_panel`

## Что оставлено от V55.3 без замены
- `project.godot` и `node_2d.tscn`.
- Все игровые ресурсы, сцены, данные, баланс, тексты и визуальные материалы.
- Исправления из `QA_PATCH.diff` и `QA_AUDIT_REPORT_RU.md` (обновлённые версии соответствующих методов сохранены в профильных модулях).
- V55.3-версия `scripts/ui/race_chooser_presenter.gd`.
- Все 18 новых методов, добавленных после архитектурного исходника V51.2.

## Архитектурная схема
`node_2d.gd` → `GameRootBase` → `GameBootstrapService` → 18 функциональных модулей; игровые данные вынесены в 10 state-моделей, константы и ресурсы — в единый V55.3 каталог.

## Границы проверки
Статические проверки структуры, путей ресурсов и парсинг/импорт Godot выполняются отдельно после формирования проекта. Сам факт переноса не считается доказательством отсутствия runtime-багов; результаты движкового smoke-теста записываются только после фактического запуска.
