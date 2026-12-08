@echo off
setlocal
chcp 65001 >nul
if not defined GODOT_EXE set "GODOT_EXE=godot"
set "PROJECT_DIR=%~dp0"

echo ================================================
echo Millenium Rebirth - проверка ресурсов и запуск
echo ================================================
echo.
"%GODOT_EXE%" --version
if errorlevel 1 goto :godot_error

echo.
echo [1/2] Импорт новых изображений и UI-ресурсов...
"%GODOT_EXE%" --headless --path "%PROJECT_DIR%" --editor --import
if errorlevel 1 goto :import_error

echo.
echo [2/2] Запуск игры...
"%GODOT_EXE%" --path "%PROJECT_DIR%"
if errorlevel 1 goto :run_error
exit /b 0

:godot_error
echo ОШИБКА: Godot не найден. Установите Godot 4.7.2 Standard и задайте GODOT_EXE.
goto :failed
:import_error
echo ОШИБКА: импорт ресурсов не завершился успешно. Проверьте Output движка.
goto :failed
:run_error
echo Игра завершилась с ошибкой. Проверьте Output движка и PLAYTEST_10_RUNS_RU.md.
goto :failed
:failed
echo.
pause
exit /b 1
