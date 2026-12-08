# Godot 4.7.2 stable — движок проекта

Исполняемые сборки движка сохранены в корне репозитория и остаются под Git LFS:
- `Godot_v4.7.2-stable_win64.exe` — Windows editor/runtime
- `Godot_v4.7.2-stable_win64_console.exe` — Windows console build для логов
- `Godot_v4.7.2-stable_linux.x86_64 (1).zip` — Linux x86_64 editor/runtime

Игровой проект находится в `game/`. Версию движка не обновлять отдельно от проверки совместимости проекта.
При клонировании репозитория с Git LFS дождитесь загрузки LFS-объектов. Для повторной загрузки:
`git lfs pull`.

Windows: откройте `game/project.godot` через Godot 4.7.2 stable.
Удобный запуск из корня: `RUN_GAME_GODOT_4_7_2.bat`.
