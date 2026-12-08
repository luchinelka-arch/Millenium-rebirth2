@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

rem Для сборки требуется Godot 4.7.2 Standard и Windows export templates.
set "GODOT=%GODOT_EXE%"
if not defined GODOT if exist "%~dp0Godot_v4.7.2-stable_win64_console.exe" set "GODOT=%~dp0Godot_v4.7.2-stable_win64_console.exe"
if not defined GODOT if exist "%~dp0Godot_v4.7.2-stable_win64.exe" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not defined GODOT (
  for %%G in (godot.exe godot4.exe) do (
    where %%G >nul 2>nul && set "GODOT=%%G" && goto found_godot
  )
)
:found_godot
if not defined GODOT goto godot_error

set "PROJECT_DIR=%~dp0"
set "OUTPUT_EXE=%PROJECT_DIR%Runi_Last_Guard.exe"
set "IMPORT_LOG=%TEMP%\runi_v37_import.log"
set "EXPORT_LOG=%TEMP%\runi_v37_export.log"

echo ================================================
echo Runi — Последний страж V37 / Windows x86_64
echo ================================================
"%GODOT%" --version
if errorlevel 1 goto godot_error

echo.
echo [1/2] Импорт ресурсов...
"%GODOT%" --headless --path "%PROJECT_DIR%" --editor --import > "%IMPORT_LOG%" 2>&1
if errorlevel 1 goto import_error

echo [2/2] Экспорт Windows Desktop...
"%GODOT%" --headless --path "%PROJECT_DIR%" --export-release "Windows Desktop" "%OUTPUT_EXE%" > "%EXPORT_LOG%" 2>&1
if errorlevel 1 goto export_error
if not exist "%OUTPUT_EXE%" goto missing_output
if not exist "%PROJECT_DIR%Runi_Last_Guard.pck" goto missing_pck

echo.
echo Сборка готова: "%OUTPUT_EXE%"
echo Передавайте EXE вместе с Runi_Last_Guard.pck.
echo Логи импорта и экспорта: "%IMPORT_LOG%" и "%EXPORT_LOG%"
pause
exit /b 0

godot_error
echo ОШИБКА: Godot 4.7.2 Standard не найден. Задайте GODOT_EXE.
goto failed
:import_error
echo ОШИБКА импорта. Лог: "%IMPORT_LOG%"
goto failed
:export_error
echo ОШИБКА экспорта. Проверьте шаблоны экспорта и лог: "%EXPORT_LOG%"
goto failed
:missing_output
echo ОШИБКА: EXE не создан.
goto failed
:missing_pck
echo ОШИБКА: PCK не создан. Не распространяйте EXE отдельно.
goto failed
:failed
echo.
pause
exit /b 1
